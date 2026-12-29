# A (permanent). All three observations must identify the same product
# before the one-product Bertrand first-order conditions can recover alpha.
test_that("calibration matches named prices, shares, and margins to product labels", {
    labels <- c("Lime", "Orange", "Berry")
    prices <- setNames(c(2, 2.2, 2.5), labels)
    shares <- setNames(c(.35, .25, .2), labels)
    alpha <- -1.5
    margins <- -1 / (alpha * prices * (1 - shares))
    owners <- c("A", "B", "C")

    fit <- calibrate("logit", "bertrand", prices = prices[c(2, 3, 1)],
        shares = shares[c(3, 1, 2)], margins = margins[c(2, 1, 3)],
        ownerPre = owners, labels = labels)
    expect_equal(unname(coef(fit)$alpha), alpha, tolerance = 1e-8)
    expect_equal(unname(calcMC(fit)), unname(prices * (1 - margins)), tolerance = 1e-8)
    expect_identical(fit@observed$prices, prices)
    expect_identical(fit@observed$shares, shares)
    expect_identical(fit@observed$margins, margins)

    legacy <- logit(prices[c(2, 3, 1)], shares[c(3, 1, 2)],
        margins[c(2, 1, 3)], ownerPre = owners, ownerPost = c("A", "A", "C"),
        labels = labels)
    expect_equal(unname(legacy@slopes$alpha), alpha, tolerance = 1e-8)
    expect_equal(unname(legacy@mcPre), unname(prices * (1 - margins)),
                 tolerance = 1e-8)
})

# A (permanent). Refits must preserve the original product order even when
# the stored call predates named inputs or only one observation is replaced.
test_that("updates match replacements against the original product order", {
    prices <- c(2, 2.2, 2.5)
    shares <- c(.35, .25, .2)
    fit <- calibrate("logit", "bertrand", prices, shares,
        margins = 1 / (1.5 * prices * (1 - shares)), ownerPre = c("A", "B", "C"))
    replacement <- setNames(1 / (2 * prices * (1 - shares)), paste0("Prod", 1:3))

    updated <- update(fit, margins = replacement[c(3, 1, 2)])
    expect_identical(updated@model@labels, fit@model@labels)
    expect_equal(unname(coef(updated)$alpha), -2, tolerance = 1e-8)
    expect_identical(updated@observed$margins, replacement)
    expect_equal(unname(coef(eval(update(fit, margins = replacement[3:1],
                                        evaluate = FALSE)))$alpha), -2,
                 tolerance = 1e-8)
})

# A (permanent). Product keys can silently misassign an observation before
# the calibration equations are evaluated even when its length is correct.
test_that("ambiguous or inconsistent product names fail before calibration", {
    prices <- c(A = 2, B = 2.2, C = 2.5)
    shares <- c(.35, .25, .2)
    margins <- c(.4, .35, .3)
    fit_with <- function(input_names, labels = names(prices)) {
        calibrate("logit", "bertrand", prices = prices, shares = shares,
            margins = setNames(margins, input_names), ownerPre = c("X", "Y", "Z"),
            labels = labels)
    }
    for (keys in list(c("A", "B", "D"), c("A", "A", "C"),
                     c("A", "", "C"), c("A", NA_character_, "C"))) {
        expect_error(fit_with(keys), "margins.*names")
    }
    expect_error(fit_with(names(prices), labels = c("A", "A", "C")),
                 "labels.*unique")
    expect_error(calibrate("logit", "bertrand", prices = prices,
        shares = setNames(shares, c("A", "B", "D")), margins = margins,
        ownerPre = c("X", "Y", "Z")), "shares.*names")
})

# A (permanent). An unlabeled call has to keep the established positional
# product order, including the owner vector, while matching named observations.
test_that("omitting labels preserves the established product order and defaults", {
    prices <- c(pear = 2, apple = 2.2, plum = 2.5)
    shares <- setNames(c(.35, .25, .2), names(prices))
    margins <- 1 / (1.5 * prices * (1 - shares))
    fit <- calibrate("logit", "bertrand", prices = prices, shares = shares[3:1],
                     margins = margins, ownerPre = c("X", "Y", "Z"))
    expect_identical(fit@model@labels, paste0("Prod", 1:3))
    expect_equal(unname(coef(fit)$alpha), -1.5, tolerance = 1e-8)
    expect_identical(fit@observed$shares, shares)
    updated <- update(fit, prices = prices[c(2, 3, 1)])
    expect_identical(updated@observed$prices, prices)
    expect_equal(unname(coef(updated)$alpha), -1.5, tolerance = 1e-8)

    default_shares <- setNames(shares, fit@model@labels)
    default_fit <- calibrate("logit", "bertrand", prices = unname(prices),
        shares = default_shares[3:1], margins = unname(margins), ownerPre = c("X", "Y", "Z"))
    expect_identical(default_fit@observed$shares, default_shares)
    expect_equal(unname(coef(default_fit)$alpha), -1.5, tolerance = 1e-8)
})

# A (permanent). Reordering an unnamed nest vector changes the economic
# market even if the observed prices, margins, and shares are all aligned.
test_that("named observations align while nest assignments stay positional", {
    labels <- c("Lime", "Orange", "Berry", "Pear")
    prices <- setNames(c(2, 2.2, 2.5, 2.4), labels)
    shares <- setNames(c(.25, .11, .21, .17), labels)
    nests <- c("First", "Second", "First", "Second")
    alpha <- -1.5
    sigma <- .65
    within <- shares / ave(shares, nests, FUN = sum)
    margins <- -1 / (alpha * prices * (1 / sigma - (1 / sigma - 1) * within - shares))
    fit <- calibrate("logit_nests", "bertrand", prices = prices[4:1],
        shares = shares[c(3, 1, 2, 4)], margins = margins[c(2, 1, 3, 4)],
        ownerPre = LETTERS[1:4], labels = labels, nests = nests,
        parmsStart = c(-1.4, .6))
    expect_identical(as.character(fit@model@nests), nests)
    expect_equal(unname(coef(fit)$alpha), alpha, tolerance = 1e-3)
    expect_equal(unname(coef(fit)$sigma), rep(sigma, 2), tolerance = 1e-3)
})

# A (permanent). Treating a plant-by-product margin matrix as a flat product
# vector would move plant costs and attach demand slopes to the wrong markets.
test_that("Cournot matches price names to columns and preserves plant matrices", {
    prices <- c(Lime = 4, Pear = 7)
    quantities <- matrix(c(5, 3, NA, NA, NA, NA, 4, 2), ncol = 2,
                         dimnames = list(NULL, names(prices)))
    totals <- colSums(quantities, na.rm = TRUE)
    margins <- sweep(quantities, 2, totals, "/")
    fit <- calibrate("linear", "cournot", prices = prices[2:1],
        quantities = quantities, margins = margins, ownerPre = LETTERS[1:4],
        mktElast = c(-1, -1))
    expect_identical(fit@observed$prices, prices)
    expect_identical(fit@observed$quantities, quantities)
    expect_identical(fit@observed$margins, margins)
    expect_equal(unname(fit@model@slopes), unname(-prices / totals),
                 tolerance = 1e-4)
})

# A (permanent). Synthetic column labels must not replace the price keys
# when recalibrating a plant-by-product matrix without column names.
test_that("refits preserve price keys when the quantity columns are unnamed", {
    prices <- c(Lime = 4, Pear = 7)
    q <- matrix(c(5, 3, NA, NA, NA, NA, 4, 2), ncol = 2)
    totals <- colSums(q, na.rm = TRUE)
    fit <- calibrate("linear", "cournot", prices = prices, quantities = q,
        margins = sweep(q, 2, totals, "/"), ownerPre = LETTERS[1:4],
        mktElast = c(-1, -1))
    changed <- prices + c(.2, .4)
    refit <- update(fit, prices = rev(changed))
    expect_identical(refit@observed$prices, changed)
    expect_identical(refit@observed$quantities, q)
    expect_equal(unname(refit@model@slopes), unname(-changed / totals),
                 tolerance = 1e-4)
})
