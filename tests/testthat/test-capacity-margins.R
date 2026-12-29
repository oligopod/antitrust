capacity_margin_fixture <- function() {
    prices <- c(2, 2.2, 2.5, 2.3)
    shares <- c(.25, .20, .15, .10)
    meanval <- prices + log(shares / (1 - sum(shares)))
    retention <- c(.95, .80, 1, .90)
    fit <- suppressWarnings(specify("logit_cap", "bertrand", prices = prices,
        parameters = list(alpha = -1, meanval = meanval, mktSize = 100),
        insideSize = 70, capacities = c(25, 25, 20, 15),
        margins = c(.70, NA, NA, NA), ownerPre = letters[1:4],
        revenueRetentionPre = retention))
    list(fit = fit, prices = prices, shares = shares, meanval = meanval,
         retention = retention, owners = c("a", "a", "c", "d"),
         capacity = c(15, Inf, 22, Inf), shock = c(-.05, -.05, 0, 0))
}

test_that("solved capacity margins include profit on constrained and slack siblings", {
    x <- capacity_margin_fixture()
    # The first baseline product hits capacity and supplies its own margin.
    # The other baseline firms are unconstrained single-product firms.
    baseline_markup <- c(.70 * x$prices[1], 1 / (1 - x$shares[-1]))
    expect_equal(calcMargins(x$fit, level = TRUE), baseline_markup)
    physical_cost <- (x$prices - baseline_markup) * x$retention
    retention <- c(.87, .95, 1.06, .94)
    result <- simulate(x$fit, x$owners, capacitiesPost = x$capacity,
                       mcDelta = x$shock, revenueRetentionPost = retention)

    p <- unname(result@pricePost)
    weight <- exp(x$meanval - p)
    q <- 100 * weight / (1 + sum(weight))
    unit_profit <- retention * p - physical_cost * (1 + x$shock)
    jacobian <- tcrossprod(q) / 100 - diag(q)
    portfolio <- outer(x$owners, x$owners, "==")
    gradient <- retention * q + drop((jacobian * portfolio) %*% unit_profit)

    expect_equal(q[1], x$capacity[1], tolerance = 1e-7)
    expect_lt(q[3], x$capacity[3])
    expect_lt(gradient[1], 0)
    expect_equal(gradient[-1], numeric(3), tolerance = 1e-6)
    expect_equal(calcMargins(result, FALSE, level = TRUE), unit_profit / retention)
    expect_equal(calcMargins(result, FALSE), unit_profit / (retention * p))
    profit <- unname(calcProducerSurplus(result, FALSE))
    expect_equal(profit, q * unit_profit)
    expect_equal(rowsum(profit, x$owners), rowsum(q * unit_profit, x$owners))
})

test_that("a subsequent capacity step reports the previous outcome as its baseline", {
    x <- capacity_margin_fixture()
    limit <- counterfactual(ownership = x$owners, capacity = x$capacity)
    path <- simulate(x$fit, add_step(limit, costs = x$shock, exit = "Prod4"))
    first <- result_at(path, 1)
    second <- final_result(path)
    expect_equal(calcMargins(second, TRUE, level = TRUE),
                 calcMargins(first, FALSE, level = TRUE))
    expect_equal(calcProducerSurplus(second, TRUE), calcProducerSurplus(first, FALSE))

    active <- second@subset
    expect_identical(active, c(TRUE, TRUE, TRUE, FALSE))
    post_markup <- second@pricePost - second@mcPost
    expect_equal(calcMargins(second, FALSE, level = TRUE), unname(post_markup))
    expect_equal(calcProducerSurplus(second, FALSE)[active],
                 (x$retention * post_markup * calcQuantities(second, FALSE))[active])

    resumed <- simulate(path, counterfactual(costs = numeric(4)))
    expect_equal(calcMargins(final_result(resumed), TRUE, level = TRUE), unname(post_markup))
    expect_equal(calcProducerSurplus(final_result(resumed), TRUE),
                 calcProducerSurplus(second, FALSE))
})
