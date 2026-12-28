test_that("aggregate pricing respects the outside share of a nested Logit monopoly", {
    fit <- specify("logit_nests", "bertrand", rep(3, 3),
        list(alpha = -1, meanval = rep(3, 3), sigma = c(A = 1, B = .5)),
        LETTERS[1:3], nests = c("B", "B", "A"), priceOutside = 0, insideSize = 100)
    deal <- simulate(fit, counterfactual(ownership = rep("X", 3)), solver = "ag")
    p <- deal@pricePost
    # The monopoly markup for alpha = -1 equals the inverse outside share.
    markup <- 1 + sqrt(sum(exp(2 * (3 - p[1:2])))) + exp(3 - p[3])
    expect_equal(unname(p - deal@mcPost), rep(unname(markup), 3), tolerance = 1e-7)
    expect_equal(unname(calcMarginsAG(deal, FALSE, level = TRUE)),
                 rep(unname(markup), 3), tolerance = 1e-7)

    # Removing the singleton nest must also remove it from the outside-share denominator.
    active <- c(TRUE, TRUE, FALSE)
    reduced <- calcPricesAG(deal, FALSE, subset = active)
    reduced_markup <- 1 + sqrt(sum(exp(2 * (3 - reduced[active]))))
    expect_equal(unname(calcMarginsAG(deal, FALSE, level = TRUE, subset = active)),
                 c(reduced_markup, reduced_markup, NA_real_), tolerance = 1e-7)
})

test_that("aggregate pricing respects nested CES substitution across rival portfolios", {
    fit <- specify("ces_nests", "bertrand", c(2, 3, 3),
        list(gamma = 2, meanval = c(1, .9, .8), shareInside = .6,
             normIndex = NA_integer_, sigma = c(B = 4, A = 3)),
        LETTERS[1:3], nests = c("B", "B", "A"))
    deal <- simulate(fit, counterfactual(ownership = c("X", "Y", "X")), solver = "ag")
    p <- deal@pricePost
    profit <- function(price) {
        weights <- c(1, .9, .8) * price ^ c(-3, -3, -2)
        mass <- c(sum(weights[1:2])^(1/3), sqrt(weights[3]))
        revenue <- c(weights[1:2] / sum(weights[1:2]) * mass[1], mass[2]) / (1 + sum(mass))
        product <- revenue * (1 - deal@mcPost / price)
        c(sum(product[c(1, 3)]), product[2])
    }
    gradient <- numDeriv::jacobian(profit, p)
    expect_lt(max(abs(gradient[cbind(c(1, 2, 1), 1:3)])), 1e-7)
    expect_equal(unname(calcMarginsAG(deal, FALSE)), unname(1 - deal@mcPost / p),
                 tolerance = 1e-7)
})
