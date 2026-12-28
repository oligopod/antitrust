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

test_that("a missing firm cannot erase own profit or pool unrelated brands", {
    fit <- with(beer, calibrate("logit", "bertrand", prices = prices,
        shares = shares, margins = margins, ownerPre = ownerPre,
        labels = product, insideSize = 100))
    # NA used to give the last active product zero own weight, and the
    # two invalid repeated IDs assigned both unrelated brands to one firm.
    for (ids in list(c(1, 1, 2, 2, 3, NA), c(1, 1, 2, 2, Inf, Inf),
                     c("A", "A", "B", "B", "\u00a0", "\u00a0"),
                     factor(c("A", "A", "B", "B", "", "")))) {
        expect_error(simulate(fit, counterfactual(ownership = ids)), "valid firm")
    }
    expect_error(simulate(fit, ownerPost = c(1, 1, 2, 2, 3, NaN)), "valid firm")
    expect_error(simulate(fit, counterfactual(ownership = c(BUD = "  "))), "valid firm")
    expect_error(with(beer, calibrate("logit", "bertrand", prices = prices,
        shares = shares, margins = margins, ownerPre = replace(ownerPre, 6, NA),
        labels = product, insideSize = 100)), "valid firm")

    # Exit belongs in the active set. The inactive product keeps its ID.
    deal <- simulate(fit, counterfactual(ownership = factor(beer$ownerPost), exit = "OTHER-REG"))
    expect_equal(ownerToMatrix(deal, FALSE), 1 * outer(beer$ownerPost, beer$ownerPost, "=="))
    expect_true(is.na(calcPrices(deal, FALSE)[6]))
})

test_that("a post-merger interest cannot assign more than all of a product's profit", {
    fit <- calibrate("logit", "bertrand", prices = c(2, 2.2, 2.5),
        shares = c(.35, .25, .2), margins = c(.4, .35, .3),
        ownerPre = 1:3, insideSize = 100)
    w <- diag(3)
    w[1, 2] <- .5
    expect_error(simulate(fit, counterfactual(ownership = w)), "unique rows")
    expect_error(simulate(fit, ownerPost = w), "unique rows")
    for (bad in c(-.5, NA_real_, Inf)) {
        invalid <- w
        invalid[1, 2] <- bad
        expect_error(simulate(fit, counterfactual(ownership = invalid)), "finite nonnegative")
    }
    w[2, 2] <- .5
    expect_equal(ownerToMatrix(simulate(fit, counterfactual(ownership = w)), FALSE), w)
})

test_that("cost increase warnings identify the submitted shock across steps", {
    fit <- calibrate("logit", "bertrand", prices = c(2, 2.2, 2.5),
        shares = c(.35, .25, .2), margins = c(.4, .35, .3),
        ownerPre = 1:3, insideSize = 100)
    for (sign in c(1, -1)) {
        proposal <- add_step(counterfactual(costs = c(Prod1 = sign * .1)),
                             costs = c(Prod1 = -sign * .05))
        result <- qa_capture(simulate(fit, proposal), "cost changes in opposite directions")
        expect_length(grep("INCREASE", result$warnings), 1L)
    }
})
