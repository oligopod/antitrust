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

test_that("capacity entry cannot displace baseline sales or profits before it occurs", {
    x <- capacity_margin_fixture()
    first_entry <- counterfactual(entry = entrant("E1", meanval = .5, cost = 1,
                                                   capacity = 3), exit = "Prod4")
    path <- simulate(x$fit, add_step(first_entry,
        entry = entrant("E2", meanval = .7, cost = 1.1, capacity = 10)))
    first <- result_at(path, 1L)
    second <- result_at(path, 2L)

    # Independently calculate demand and profits in each actual equilibrium.
    baseline_quantity <- 100 * x$shares
    baseline_markup <- c(.70 * x$prices[1], 1 / (1 - x$shares[-1]))
    baseline_profit <- x$retention * baseline_markup * baseline_quantity
    physical_cost <- c(x$retention * (x$prices - baseline_markup), 1, 1.1)
    realized <- function(result, entrant_values) {
        prices <- unname(result@pricePost)
        i <- which(!is.na(prices))
        weights <- exp(c(x$meanval, entrant_values)[i] - prices[i])
        quantity <- numeric(length(prices))
        quantity[i] <- 100 * weights / (1 + sum(weights))
        revenue <- prices * quantity
        unit_profit <- c(x$retention, 1, 1)[seq_along(prices)] * prices -
            physical_cost[seq_along(prices)]
        list(quantity = quantity, revenue = revenue, profit = quantity * unit_profit)
    }
    first_post <- realized(first, .5)
    second_post <- realized(second, c(.5, .7))
    expect_equal(first_post$quantity[5], 3, tolerance = 1e-7)
    expect_gt(second_post$quantity[6], 0)

    prior_results <- list(x$fit@model, first)
    prior_quantities <- list(baseline_quantity, first_post$quantity)
    prior_revenues <- list(x$prices * baseline_quantity, first_post$revenue)
    prior_profits <- list(baseline_profit, first_post$profit)
    for (j in 1:2) {
        result <- result_at(path, j)
        prior <- prior_results[[j]]
        quantity <- prior_quantities[[j]]
        revenue <- prior_revenues[[j]]
        profit <- prior_profits[[j]]

        expect_equal(calcShares(result), setNames(c(quantity / 100, 0), result@labels))
        expect_equal(unname(calcShares(result, revenue = TRUE)),
                     c(revenue / sum(revenue, na.rm = TRUE), 0))
        expect_equal(unname(calcQuantities(result)), c(quantity, 0))
        expect_equal(unname(calcRevenues(result)), c(revenue, 0))
        expect_equal(unname(calcProducerSurplus(result)), c(profit, NA_real_))

        for (read in list(calcShares, calcQuantities, calcRevenues, calcProducerSurplus)) {
            expect_equal(read(result)[prior@labels], read(prior, pre = j == 1L))
        }

        # Use the actual prior basket for price incidence on continuing products.
        old_prices <- if (j == 1L) x$prices else prior@pricePost
        keep <- which(is.finite(old_prices) & is.finite(result@pricePost[seq_along(old_prices)]))
        price_change <- result@pricePost[keep] - old_prices[keep]
        expect_equal(calcPriceDelta(result, levels = TRUE, market = TRUE, index = "laspeyres"),
                     weighted.mean(price_change, quantity[keep]))
    }

    for (j in 1:2) {
        result <- result_at(path, j)
        expected <- list(first_post, second_post)[[j]]
        expect_equal(unname(calcQuantities(result, FALSE)), expected$quantity)
        expect_equal(unname(calcRevenues(result, FALSE)), expected$revenue)
        expect_equal(unname(calcProducerSurplus(result, FALSE)), expected$profit)
    }
    profits <- c(sum(baseline_profit), sum(first_post$profit, na.rm = TRUE),
                 sum(second_post$profit, na.rm = TRUE))
    expect_equal(summary(path)$ps_change, diff(profits))
})
