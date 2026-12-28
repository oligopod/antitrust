test_that("a local leader optimum misses a gain across the follower capacity threshold", {
    # P = 14-Q, MC = 2. With input supply P = Q-2 and value 10,
    # the two buyers face exactly the same quantity incentives.
    for (output in c(TRUE, FALSE)) {
        p <- if (output) 5 else 7
        fit <- calibrate("linear", "stackelberg", prices = p, quantities = matrix(c(6,3)),
            margins = matrix(3/p, 2, 1), output = output, cost = rep("constant", 2),
            ownerPre = LETTERS[1:2], isLeaderPre = matrix(c(TRUE, FALSE)))
        game <- simulate(fit, counterfactual(capacity = c(7, 3.25)))
        profit <- function(L) L * (12 - L - pmin(3.25, (12-L)/2))
        # The two concave branches meet at L = 5.5.
        candidates <- c(0, 4.375, 5.5, 6, 7)
        expect_equal(candidates[which.max(profit(candidates))], 4.375)
        expect_equal(as.numeric(game@quantityPost), c(4.375, 3.25), tolerance = 1e-6)
        expect_true(all(checkEquilibrium(game)$status == "pass"))

        # Reinstate the former stationary solution. Every local check passes.
        game@quantityPost[] <- c(6, 3)
        game@pricePost[] <- p
        post <- subset(checkEquilibrium(game), stage == "post")
        global <- post$check == "leader_deviation"
        expect_equal(post$status[global], "fail")
        expect_equal(post$value[global], 1 - profit(6)/profit(4.375), tolerance = 1e-6)
        expect_true(all(post$status[!global] == "pass"))
    }
})

test_that("a follower exit kink can maximize leader profit while another plant binds", {
    # P = 14-Q. At leader output L in [0,10], follower 1 supplies .5
    # and follower 3 supplies max(0,(6.5-L)/2) after its MC rises to 7.
    # At L = 6.5 marginal profit jumps from 1.75 to -1.5.
    fit <- calibrate("linear", "stackelberg", prices = 4, quantities = matrix(c(2,6,2)),
        margins = matrix(.5, 3, 1), cost = rep("constant", 3), ownerPre = LETTERS[1:3],
        isLeaderPre = matrix(c(FALSE, TRUE, FALSE)))
    game <- suppressWarnings(simulate(fit, counterfactual(capacity = c(.5,10,Inf),
        costs = c(0, 0, 2.5))))
    expect_equal(as.numeric(game@quantityPost), c(.5, 6.5, 0), tolerance = 1e-6)
    expect_equal(as.numeric(game@pricePost), 7, tolerance = 1e-6)
    expect_true(all(checkEquilibrium(game)$status == "pass"))
})

test_that("linear marginal costs change both follower responses and leader profit", {
    # P = 14-Q, both MC = own output. The unconstrained follower supplies
    # (14-L)/3. At the cap the leader maximizes (14-3.4-L)*L - L^2/2.
    fit <- calibrate("linear", "stackelberg", prices = 20/3, quantities = matrix(c(4,10/3)),
        margins = matrix(c(.4,.5)), cost = rep("linear", 2), ownerPre = LETTERS[1:2],
        isLeaderPre = matrix(c(TRUE, FALSE)))
    game <- simulate(fit, counterfactual(capacity = c(Inf, 3.4)))
    expect_equal(as.numeric(game@quantityPost), c(10.6/3, 3.4), tolerance = 1e-6)
    profit <- function(L) (14 - L - pmin(3.4, (14-L)/3))*L - L^2/2
    expect_equal(profit(game@quantityPost[1]) - profit(4), .06, tolerance = 1e-6)
})
