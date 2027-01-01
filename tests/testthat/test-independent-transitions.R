# A: the simulator and transition audit can agree on the wrong products.
# Work from observed quantities and prices, without translating either proposal
# into a second simulation. The outside good has 30 of 100 buyers and price 0.
.transition_fixture <- function() {
    p <- c(3.2, 3.9, 3.1, 4)
    mu <- p + log(c(16, 22, 14, 18) / 30)
    fit <- specify("logit", "bertrand", prices = p, labels = c("x", "y", "z", "w"),
                   parameters = list(alpha = -1, meanval = mu), priceOutside = 0,
                   ownerPre = c("A", "B", "C", "A"), insideSize = 70, baseline = "observed")
    # At unit price sensitivity every product earns 1 / (1 - firm share).
    list(fit = fit, mu = mu, cost = p - 1 / (1 - c(.34, .22, .14, .34)))
}

test_that("A: reordered exit masks after an earlier exit keep exactly the intended offers", {
    f <- .transition_fixture()
    path <- simulate(f$fit, counterfactual(exit = "z"), return_path = TRUE)
    # TRUE for z must not reinstate it. Reading this mask by position drops x.
    mask <- c(w = FALSE, z = TRUE, x = TRUE, y = TRUE)
    for (exit in list(mask, "w", 4L)) {
        revised <- simulate(path, counterfactual(exit = exit))
        out <- final_result(revised)
        expect_identical(unname(out@labels[out@subset]), c("x", "y"))
        p <- unname(out@pricePost[1:2])
        odds <- exp(f$mu[1:2] - p)
        s <- odds / (1 + sum(odds))
        expect_equal(as.numeric(calcQuantities(out, FALSE)), c(100 * s, 0, 0))
        expect_equal(p - f$cost[1:2], 1 / (1 - s), tolerance = 1e-6)
        expect_true(all(checkTransition(revised)$status == "pass"))

        # Keep the solved prices but record an exit of x in place of w.
        revised@steps[[2]] <- counterfactual(exit = "x")@steps[[1]]
        a <- checkTransition(revised, 2)
        expect_setequal(a$entity[a$check == "active" & a$status == "fail"], c("x", "w"))
    }
})

test_that("A: a combined product inherits distinct current cost and quality sources", {
    f <- .transition_fixture()
    first <- counterfactual(costs = c(x = -.1), quality = c(y = .2))
    proposal <- add_step(first, ownership = c(y = "A"),
                         combine = list(products = c("y", "x"), label = "xy"))
    path <- simulate(f$fit, proposal)
    out <- final_result(path)
    expect_identical(unname(out@labels[out@subset]), c("z", "w", "xy"))
    # x is cheaper and y is more attractive. Retain A's unselected offer w.
    mu <- c(f$mu[3:4], f$mu[2] + log(1.2))
    cost <- c(f$cost[3:4], .9 * f$cost[1])
    expect_equal(unname(out@slopes$meanval[3:5]), mu)
    expect_equal(unname(out@mcPost[3:5]), cost, tolerance = 1e-7)
    p <- unname(out@pricePost[3:5])
    odds <- exp(mu - p)
    s <- odds / (1 + sum(odds))
    expect_equal(as.numeric(calcQuantities(out, FALSE)), c(0, 0, 100 * s))
    # Both w and xy internalize diversion to the other. z remains independent.
    expect_equal(p - cost, 1 / (1 - c(s[1], rep(s[2] + s[3], 2))), tolerance = 1e-6)
    expect_true(all(checkTransition(path)$status == "pass"))

    # Recording the original terms silently discards both earlier changes.
    path@steps[[2]]@changes$combine$cost <- f$cost[1]
    path@steps[[2]]@changes$combine$meanval <- f$mu[2]
    a <- checkTransition(path, 2)
    expect_setequal(a$check[a$entity == "xy" & a$status == "fail" &
                            a$check %in% c("physical_cost", "mean_utility")],
                    c("physical_cost", "mean_utility"))
})
