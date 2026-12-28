test_that("short owner IDs cannot silently merge unrelated beer brands by recycling", {
    fit <- with(beer, calibrate("logit", "bertrand", prices = prices,
        shares = shares, margins = margins, ownerPre = ownerPre,
        labels = product, insideSize = 100))
    ids <- c("A", "B", "C")
    expect_error(simulate(fit, counterfactual(ownership = ids)), "ownership.*6.*3")
    expect_error(simulate(fit, ownerPost = ids), "ownership.*6.*3")
    expect_error(simulate(fit, ownerPost = diag(3)), "ownership.*6")
    deal <- simulate(fit, counterfactual(ownership = c("OLD STYLE" = "BUD")))
    expect_equal(ownerToMatrix(deal, pre = FALSE),
                 outer(beer$ownerPost, beer$ownerPost, "==") * 1)
})

test_that("proportional cost cuts distinguish zero costs from a sign reversal", {
    fit <- calibrate("logit", "bertrand", prices = c(2, 2.2, 2.5),
        shares = c(.35, .25, .2), margins = c(.4, .35, .3),
        ownerPre = c("A", "B", "C"), insideSize = 100)
    expect_no_warning(zero <- simulate(fit, counterfactual(costs = c(Prod1 = -1))))
    expect_equal(unname(calcMC(zero, pre = FALSE)[1]), 0)
    expect_warning(simulate(fit, counterfactual(costs = c(Prod1 = -5))), "100%.*-0.05")
    expect_warning(simulate(fit, ownerPost = c("A", "B", "C"),
                            mcDelta = c(-1.5, 0, 0)), "100%.*-0.05")
    auction <- suppressWarnings(calibrate("logit", "auction2nd", prices = c(2, 2.2, 2.5),
        shares = c(.35, .25, .2), margins = c(.4, .35, .3),
        ownerPre = c("A", "B", "C"), insideSize = 100))
    expect_no_warning(level <- simulate(auction, counterfactual(costs = c(Prod1 = -1.1))))
    expect_equal(unname(calcMC(level, pre = FALSE)[1] - calcMC(level)[1]), -1.1)
})
