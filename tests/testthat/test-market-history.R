test_that("A: users can inspect and resume markets without exposing test helpers", {
    public <- getNamespaceExports("antitrust")
    expect_true(all(c("market_at", "branch_path", "model_capabilities",
                      "validate_counterfactual", "checkEquilibrium") %in% public))
    expect_false(any(c("checkTransition", "audit_transition", ".audit_transition") %in% public))
})

history_fit <- function() {
    specify("logit", "bertrand", prices = c(2, 2.3, 2.6),
        ownerPre = LETTERS[1:3], labels = letters[1:3], insideSize = 100,
        parameters = list(alpha = -1.5, meanval = c(2.5, 2.3, 2.1)))
}

test_that("A: discarded savings cannot leak into a branch or a standalone market", {
    fit <- history_fit()
    first <- counterfactual(costs = c(b = -.1), label = "first")
    complete <- simulate(fit, add_step(first, costs = c(b = -.2)))
    original <- serialize(complete, NULL)
    prefix <- branch_path(complete, "first")
    alternative <- counterfactual(costs = c(b = -.05))
    revised <- simulate(prefix, alternative)
    expected <- calcMC(fit) * c(1, .9 * .95, 1)
    expect_equal(calcMC(final_result(revised), pre = FALSE), expected)
    standalone <- market_at(complete, "first")
    expect_equal(calcMC(simulate(standalone, alternative), pre = FALSE), expected)
    expect_error(update(standalone), "calibration")
    expect_error(respecify(standalone, conduct = "cournot"), "original")
    expect_identical(serialize(complete, NULL), original)
    expect_equal(calcPrices(simulate(branch_path(complete, 0), first)),
                 calcPrices(simulate(fit, first, return_path = TRUE)))
    expect_equal(calcPrices(market_at(complete, 0)), calcPrices(fit))
    expect_true(all(checkTransition(revised)$status == "pass"))
    # The second equilibrium still solves the original economics when the
    # recorded proposal is corrupted. Only the intervention check can tell.
    revised@steps[[2]] <- counterfactual(costs = c(b = -.2))@steps[[1]]
    audit <- checkTransition(revised, 2)
    expect_true(any(audit$check == "physical_cost" & audit$entity == "b" & audit$status == "fail"))
})

test_that("A: realized demand, exit and firm identities survive later named proposals", {
    fit <- history_fit()
    merge <- counterfactual(ownership = c(b = "A"), exit = "c", label = "change")
    path <- simulate(fit, merge, return_path = TRUE)
    restored <- market_at(path, 1)
    expect_equal(restored@observed$ownerPre, c("A", "A", "C"))
    expect_error(simulate(path, counterfactual(costs = c(c = -.1))), "inactive|exited")
    entry <- counterfactual(entry = entrant("d", meanval = .4, cost = 1),
                            quality = c(a = .2), label = "change")
    expanded <- simulate(path, entry)
    expect_error(branch_path(expanded, "change"), "unique")
    expect_true(all(checkTransition(expanded)$status == "pass"))
    buy <- counterfactual(ownership = c(d = "A"))
    branch <- simulate(expanded, buy)
    direct <- simulate(market_at(expanded, 2), buy)
    expect_equal(calcPrices(final_result(branch), pre = FALSE), calcPrices(direct, pre = FALSE))
    expect_true(is.na(calcPrices(branch)["c", "3"]))
    expect_equal(market_at(branch, 3)@observed$ownerPre, c("A", "A", "C", "A"))
})

test_that("A: endpoint comparison retains original step numbers, labels and unavailable prices", {
    fit <- history_fit()
    change <- counterfactual(ownership = c(b = "A"), label = "deal")
    path <- simulate(fit, add_step(change, exit = "c", label = "exit"))
    endpoints <- compare(list(with_exit = path, deal = branch_path(path, 1)),
                         outcomes = "price", market = FALSE)
    expect_equal(unique(endpoints$step), 2:1)
    expect_equal(unique(endpoints$step_label), c("exit", "deal"))
    expect_identical(endpoints$reference_step, endpoints$step)
    expect_equal(endpoints$status[endpoints$step == 2 & endpoints$entity_id == "c"], "unavailable")
    expect_equal(endpoints$post[1:2], unname(calcPrices(path)[1:2, "exit"]))
})

test_that("A: an incompatible restored tip cannot be used for a new equilibrium", {
    fit <- history_fit()
    change <- counterfactual(costs = c(b = -.1))
    path <- simulate(fit, change, return_path = TRUE)
    path@diagnostics$history$version <- "9999.0.0"
    expect_error(simulate(path, change), "newer compatible build")
    expect_error(market_at(path, 1), "newer compatible build")
    expect_error(branch_path(path, 1), "newer compatible build")
})

test_that("A: market scale alone cannot turn solver rounding into an accounting failure", {
    fit <- specify("logit", "bertrand", prices = c(2, 2.3, 2.6),
        ownerPre = LETTERS[1:3], labels = letters[1:3], insideSize = 1e6,
        parameters = list(alpha = -1.5, meanval = c(2.5, 2.3, 2.1)))
    path <- simulate(fit, counterfactual(costs = c(b = -.1)), return_path = TRUE)
    audit <- checkTransition(path)
    expect_true(all(audit$status == "pass"))
    expect_true(any(audit$check == "producer_profit" & audit$tolerance > 1e-6))
})

test_that("A: alternative histories solve only the suffix and preflight all its steps first", {
    path <- simulate(history_fit(), add_step(counterfactual(ownership = c(b = "A")),
                                            costs = c(b = -.1)))
    calls <- 0L
    solve_prices <- antitrust::calcPrices
    testthat::local_mocked_bindings(calcPrices = function(...) {
        calls <<- calls + 1L
        solve_prices(...)
    }, .package = "antitrust")
    prefix <- branch_path(path, 1)
    standalone <- market_at(path, 1)
    next_step <- counterfactual(costs = c(a = -.05))
    expect_error(simulate(prefix, add_step(next_step, costs = c(unknown = -.1))), "unknown")
    expect_identical(calls, 0L)
    changed <- simulate(prefix, next_step)
    expect_identical(calls, 1L)
    expect_equal(final_result(changed)@pricePost, simulate(standalone, next_step)@pricePost)
    expect_identical(calls, 2L)
})

test_that("A: a stored optimum for the wrong saving fails only the affected step", {
    ids <- c("A", "B", "C")
    fit <- calibrate("logit", "bertrand", prices = rep(10, 3),
        shares = rep(.2, 3), margins = rep(.2, 3), ownerPre = ids,
        labels = ids, insideSize = 600)
    deal <- counterfactual(ownership = c(B = "A"), label = "merger")
    path <- simulate(fit, add_step(deal, costs = c(B = -.1), label = "savings"))
    original <- serialize(path, NULL)
    expect_true(transition_ok(path))
    expect_true(transition_ok(path, "savings"))
    expect_equal(nrow(transition_ok(path, details = TRUE)), 0L)
    expect_identical(serialize(path, NULL), original)

    path@steps[[2]]@changes$costs <- c(B = -.05)
    expect_true(transition_ok(path, 1))
    expect_false(transition_ok(path, "savings"))
    expect_false(transition_ok(path))
    x <- transition_ok(path, details = TRUE)
    expect_true(all(x$status == "fail" & x$stage == 2L))
    cost <- x[x$check == "physical_cost", ]
    expect_identical(cost$entity, "B")
    expect_equal(as.numeric(cost$expected), 7.6)
    expect_equal(as.numeric(cost$actual), 7.2)
    expect_equal(cost$deviation, .4)
    expect_true(all(checkEquilibrium(path, level = "full")$status == "pass"))
})

test_that("A: missing coverage never passes or hides a known mismatch", {
    first <- counterfactual(costs = c(b = -.1), label = "same")
    path <- simulate(history_fit(), add_step(first, costs = c(b = -.2), label = "same"))
    expect_error(transition_ok(path, "same"), "unique")
    expect_error(transition_ok(path, 0), "intervention")
    expect_error(transition_ok(path, 3), "existing")
    expect_error(transition_ok(path, details = NA), "details")
    expect_error(transition_ok(path, tolerance = -1), "tolerance")
    old <- path
    old@diagnostics$history <- NULL
    expect_identical(transition_ok(old), NA)
    expect_identical(transition_ok(old, 2, details = TRUE)$status, "unavailable")
    path@steps[[1]]@changes$future_field <- 1
    expect_identical(transition_ok(path), NA)
    expect_true(transition_ok(path, 2))
    path@steps[[2]]@changes$costs <- c(b = -.3)
    expect_false(transition_ok(path))
    expect_setequal(unique(transition_ok(path, details = TRUE)$status), c("fail", "unavailable"))
})

test_that("A: named ownership factors retain labels and invalid keys cannot pass", {
    owners <- setNames(factor("A"), "b")
    path <- simulate(history_fit(), counterfactual(ownership = owners), return_path = TRUE)
    expect_true(transition_ok(path))
    path@steps[[1]]@changes$quality <- c(unknown = .2)
    expect_identical(transition_ok(path), NA)
    expect_match(transition_ok(path, details = TRUE)$message, "identifier")
    path@steps[[1]]@changes$quality <- c(b = .2, b = 0)
    expect_identical(transition_ok(path), NA)
})
