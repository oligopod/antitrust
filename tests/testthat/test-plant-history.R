test_that("A: standalone Cournot preserves the full cost curve under later output changes", {
    for (demand in c("linear", "loglin")) {
        # Each plant has MC(q) = 2q/3, VC(q) = q^2/3 before either saving.
        fit <- calibrate(demand, "cournot", prices = 5, quantities = matrix(3, 4, 1),
            margins = matrix(.6, 4, 1), cost = rep("linear", 4), ownerPre = LETTERS[1:4])
        first <- counterfactual(costs = rep(-.1, 4))
        path <- simulate(fit, add_step(first, costs = rep(-.2, 4)))
        next_step <- counterfactual(costs = rep(-.05, 4))
        revised <- simulate(branch_path(path, 1), next_step)
        direct <- simulate(market_at(path, 1), next_step, return_path = TRUE)
        expected <- final_result(revised)@quantityPost
        result <- final_result(direct)
        expect_equal(result@quantityPost, expected, tolerance = 1e-6)
        q <- as.vector(result@quantityPost)
        expect_equal(unname(calcMC(result, FALSE)), .9 * .95 * 2 * q / 3)
        expect_equal(unname(calcVC(result, FALSE)), .9 * .95 * q^2 / 3)
        expect_true(all(checkTransition(direct)$status == "pass"))
        expect_true(all(checkTransition(revised)$status == "pass"))
        revised@steps[[2]]@changes$costs[1] <- -.2
        audit <- checkTransition(revised, 2)
        expect_true(any(audit$check == "variable_cost" & audit$status == "fail"))
    }
})

test_that("A: a restored plant cannot reenter a closed market or drop a capacity", {
    p <- c(14/3, 4)
    fit <- calibrate("linear", "cournot", prices = p,
        quantities = matrix(rep(c(8/3, 2), each = 2), 2),
        margins = matrix(rep(1 - 2/p, each = 2), 2),
        cost = rep("constant", 2), ownerPre = LETTERS[1:2])
    # At a binding capacity a rounded sum of two products can exceed
    # the limit by a few ulps. Material excess output must still fail.
    both <- simulate(fit, counterfactual(capacity = c(1.1, Inf)), return_path = TRUE)
    binding <- market_at(both, 1)@model
    expect_true(suppressWarnings(methods::validObject(binding)))
    binding@quantityPre[1, 1] <- binding@quantityPre[1, 1] + 1e-5
    expect_error(suppressWarnings(methods::validObject(binding)), "capacity")
    path <- simulate(fit, counterfactual(exit = 2, capacity = c(2, Inf)), return_path = TRUE)
    next_step <- counterfactual(costs = c(O1 = -.1))
    market <- market_at(path, 1)
    # Identical pre/post ownership is expected in a standalone market.
    expect_true(suppressWarnings(methods::validObject(market@model)))
    restored <- simulate(market, next_step, return_path = TRUE)
    # P1 = 10-Q1. The constrained plant sells 2 and its rival chooses (8-2)/2.
    expect_equal(unname(final_result(restored)@quantityPost), matrix(c(2, 3, 0, 0), 2),
        tolerance = 1e-6)
    expect_true(all(checkTransition(restored)$status == "pass"))
    path@steps[[1]]@changes$capacity <- c(Inf, Inf)
    audit <- checkTransition(path)
    expect_true(any(audit$check == "capacity" & audit$status == "fail"))
})
