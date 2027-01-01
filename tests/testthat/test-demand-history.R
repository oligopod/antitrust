test_that("A: quality and savings compound in demand units after a branch or rebase", {
    for (route in list(c("ces", "bertrand"), c("ces", "cournot"), c("logit", "cournot"))) {
        ces <- route[1] == "ces"
        parms <- if (ces) list(gamma = 5, meanval = c(.9, .8, .6), shareInside = .7) else
            list(alpha = -1.5, meanval = c(3, 2.5, 2))
        fit <- specify(route[1], route[2], prices = c(2, 2.2, 2.4),
            ownerPre = LETTERS[1:3], labels = letters[1:3], insideSize = 100,
            parameters = parms)
        first <- counterfactual(costs = c(b = -.1), quality = c(a = .1), label = "first")
        path <- simulate(fit, add_step(first, costs = c(b = -.2)))
        market <- market_at(path, "first")
        expected <- fit@parameters$meanval[1]
        expected <- if (ces) expected * 1.1 else expected + log(1.1)
        expect_equal(market@parameters$meanval[1], expected)
        if (ces) {
            expenditure <- sum(calcRevenues(result_at(path, 1), pre = FALSE))
            expect_equal(market@observed$insideSize, expenditure)
            expect_equal(market@observed$shares,
                calcShares(result_at(path, 1), pre = FALSE, revenue = TRUE))
        }
        next_step <- counterfactual(costs = c(b = -.05))
        revised <- simulate(branch_path(path, 1), next_step)
        standalone <- simulate(market, next_step, return_path = TRUE)
        expect_equal(final_result(revised)@pricePost, final_result(standalone)@pricePost,
            tolerance = 1e-6)
        expect_equal(calcMC(final_result(revised), FALSE), calcMC(fit) * c(1, .9 * .95, 1))
        expect_true(all(checkTransition(revised)$status == "pass"))
        revised@steps[[1]]@changes$quality <- c(a = .2)
        audit <- checkTransition(revised, 1)
        expect_true(any(audit$check == "mean_utility" & audit$status == "fail"))
    }
})

test_that("A: a single named matrix axis cannot reverse audited control", {
    fit <- specify("ces", "cournot", prices = c(2, 2.5, 4), labels = letters[1:3],
        parameters = list(gamma = 3, meanval = c(.22, .18, .3) / .3 * (c(2, 2.5, 4) / 1.5)^2,
            shareInside = .70, normIndex = NA_integer_), priceOutside = 1.5,
        ownerPre = diag(3), insideSize = 70, baseline = "observed")
    weights <- outer(c("A", "B", "A"), c("A", "B", "A"), "==") * 1
    rownames(weights) <- letters[1:3]
    shuffled <- weights[c(2, 1, 3), ]
    for (matrix in list(shuffled, t(shuffled))) {
        path <- simulate(fit, counterfactual(ownership = matrix), return_path = TRUE)
        expect_equal(unname(final_result(path)@ownerPost), unname(weights))
        expect_true(all(checkTransition(path)$status == "pass"))
    }
    # A named change can still identify a controlling firm from the
    # earlier ownership matrix, including after a new product enters.
    path <- simulate(fit, add_step(counterfactual(entry = entrant("d", meanval = 1, cost = 1)),
        ownership = c(d = "a")))
    expect_equal(unname(final_result(path)@ownerPost[4, 1]), 1)
    expect_true(all(checkTransition(path)$status == "pass"))
})
