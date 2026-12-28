test_that("a closed beer monopoly cannot gain a finite price by changing solvers", {
    fit <- with(beer, calibrate("logit", "bertrand", prices = prices,
        shares = shares, margins = margins, ownerPre = ownerPre,
        labels = product, insideSize = 100))
    # A common price increase preserves every share and raises total profit.
    takeover <- counterfactual(ownership = rep("X", nrow(beer)))
    for (solver in c("nleqslv", "ag", "zeta")) {
        expect_error(simulate(fit, takeover, solver = solver),
                     "no finite Bertrand equilibrium")
    }
})

test_that("exiting rivals cannot leave a finite closed-market monopoly price", {
    for (demand in c("logit", "ces")) {
        params <- if (demand == "logit") list(alpha = -2, meanval = c(0, .1, .2)) else
            list(gamma = 4, meanval = c(1, .9, .8), shareInside = 1)
        fit <- specify(demand, "bertrand", prices = c(2, 2.1, 2.2),
            parameters = params, ownerPre = c("A", "A", "B"),
            insideSize = 100, baseline = "observed")
        for (solver in c("ag", "nleqslv")) {
            expect_error(simulate(fit, counterfactual(exit = 3L), solver = solver),
                         "no finite Bertrand equilibrium")
        }
    }
})

test_that("an outside alternative still disciplines a sole Logit seller", {
    fit <- specify("logit", "bertrand", prices = c(2, 2), ownerPre = c("A", "B"),
        parameters = list(alpha = -1, meanval = c(1, 1)), insideSize = 100,
        baseline = "observed")
    for (solver in c("ag", "nleqslv")) {
        result <- simulate(fit, counterfactual(ownership = c("A", "A")), solver = solver)
        p <- calcPrices(result, FALSE)
        outside <- 1 / (1 + sum(exp(1 - p)))
        expect_equal(unname(p - calcMC(result, FALSE)), rep(1 / outside, 2),
                     tolerance = 1e-6)
    }
})

test_that("nesting or a random price coefficient cannot discipline a closed monopoly", {
    expect_error(sim(prices = c(2, 2.2, 2.5), supply = "bertrand", demand = "LogitNests",
        nests = c("N1", "N1", "N2"),
        demand.param = list(alpha = -2, meanval = c(0, .2, .1), sigma = .7),
        ownerPre = 1:3, ownerPost = rep(1, 3)), "no finite Bertrand equilibrium")
    fit <- specify("blp", "bertrand", prices = c(2, 2.2, 2.5),
        ownerPre = 1:3, s0 = 0, insideSize = 100,
        parameters = list(alpha = -1.5, sigma = .1, meanval = c(.2, .1, -.1),
                          draws = c(-1, 1), drawWeights = c(.5, .5)))
    expect_error(simulate(fit, counterfactual(ownership = rep(1, 3))),
                 "no finite Bertrand equilibrium")
})
