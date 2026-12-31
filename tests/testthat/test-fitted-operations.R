.identity_market <- function() {
    calibrate("logit", "bertrand", prices = c(2, 2.2, 2.5), labels = LETTERS[1:3],
              shares = c(.35, .25, .2), margins = c(.4, .35, .3),
              ownerPre = c("Firm1", "Firm2", "Firm3"), insideSize = 100)
}

test_that("named masks remove the intended rival even when analyst rows are reversed", {
    f <- .identity_market()
    mask <- c(C = FALSE, A = TRUE, B = TRUE)
    r <- simulate(f, counterfactual(exit = mask))
    expect_identical(unname(r@subset), c(TRUE, TRUE, FALSE))
    expect_equal(calcPrices(r, FALSE), calcPrices(simulate(f, counterfactual(exit = "C")), FALSE))
    expect_equal(simulate(f, counterfactual(exit = unname(mask)))@subset, c(FALSE, TRUE, TRUE))
    for (key in list(c("A", "A", "C"), c("B", "", "C"), c("A", "B", "D"),
                     c("A", NA, "C")))
        expect_error(validate_counterfactual(f, counterfactual(exit = stats::setNames(mask, key))), "labels")
    expect_error(validate_counterfactual(f, counterfactual(exit = c(TRUE, NA, TRUE))), "NA")
    expect_error(validate_counterfactual(f, counterfactual(exit = "unknown")), "product labels")
    expect_error(validate_counterfactual(f, counterfactual(costs = c(B = Inf))), "finite")
    expect_error(validate_counterfactual(f, counterfactual(exit = rep(FALSE, 3))), "TRUE")
    w <- outer(c(1,1,2), c(1,1,2), "==") * 1
    dimnames(w) <- list(LETTERS[1:3], LETTERS[1:3])
    out <- simulate(f, counterfactual(ownership = w[c(3,2,1),c(2,1,3)]))
    expect_equal(unname(ownerToMatrix(out, FALSE)), unname(w))
})

test_that("the fitted roster advances through entry, exit, acquisition and resumed shocks", {
    f <- .identity_market()
    tab <- model_capabilities(f)
    expect_identical(tab$status[match(c("entry","combine","tariff"), tab$operation)],
                     c("supported","conditional","unavailable"))
    first <- counterfactual(entry = entrant("D", meanval = .1, cost = 1.25),
                            exit = c(D = TRUE, C = FALSE, A = TRUE, B = TRUE),
                            costs = c(D = -.2))
    earlier <- add_step(first, quality = c(D = .1))
    last <- counterfactual(ownership = c(D = "Firm1"), costs = c(D = -.1))
    whole <- add_step(earlier, last)
    expect_invisible(validate_counterfactual(f, whole))
    expect_error(validate_counterfactual(f, add_step(whole, costs = c(C = -.2))), "not active")
    expect_error(validate_counterfactual(f, add_step(whole, exit = c(TRUE, TRUE, TRUE))), "length")
    paths <- list(simulate(f, whole), simulate(simulate(f, earlier), last))
    for (path in paths) {
        end <- final_result(path)
        expect_equal(end@mcPost[[4]], .9)
        expect_equal(end@slopes$meanval[[4]], .1 + log1p(.1))
        expect_equal(end@ownerPost[1, 4], 1)
        expect_equal(unname(end@subset), c(TRUE, TRUE, FALSE, TRUE))
        expect_equal(result_at(path, 1)@mcPost[[4]], 1)
        expect_equal(end@pricePre, result_at(path, 2)@pricePost)
    }
    expect_equal(final_result(paths[[1]])@pricePost, final_result(paths[[2]])@pricePost)
    expect_equal(f@model@labels, LETTERS[1:3])
})

test_that("preflight catches contradictory shocks and legacy cost dimensions", {
    f <- .identity_market()
    expect_error(validate_counterfactual(f, counterfactual(quality = c(C = .2), exit = "C")),
                 "survives")
    for (invalid in list(c(Inf, 0, 0), matrix(c(0,0,0), 1)))
        expect_error(simulate(f, ownerPost = 1:3, mcDelta = invalid), "mcDelta")
    expect_error(setRetention(f, retentionPost = matrix(c(.9,.8,1),1)), "positive finite")
})
