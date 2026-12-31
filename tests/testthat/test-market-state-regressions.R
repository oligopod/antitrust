# A: counterfactuals need independent economic checks beyond solver convergence.
test_that("plant exit removes a product at every plant and survives a further solve", {
    # P1 = 10 - Q1 and P2 = 8 - Q2, constant MC 2.
    p <- c(14/3, 4)
    for (conduct in c("cournot", "stackelberg")) {
        fit <- calibrate("linear", conduct, prices = p, quantities = matrix(c(8/3, 8/3, 2, 2), 2),
            margins = matrix(rep(1 - 2/p, each = 2), 2),
            cost = rep("constant", 2), ownerPre = 1:2)
        path <- simulate(fit, add_step(counterfactual(exit = 2L)))
        for (g in path@results) {
            expect_equal(as.numeric(g@quantityPost), c(8/3, 8/3, 0, 0), tolerance = 1e-5)
            expect_false(any(g@productsPost[, 2]))
            expect_true(all(checkEquilibrium(g)$status == "pass"))
        }
        # A 10% cost reduction at plant 1 changes the surviving market's
        # equilibrium to q=(2.8,2.6), p=4.6. The next pre-state must agree.
        cut <- stats::setNames(-.1, fit@model@labels[[1]][1])
        g <- final_result(simulate(fit, add_step(counterfactual(exit = 2L, costs = cut))))
        expect_equal(as.numeric(g@quantityPre), c(2.8,2.6,0,0), tolerance = 1e-5)
        expect_equal(as.numeric(calcMC(g, TRUE)), c(1.8,2))
        expect_equal(as.numeric(calcVC(g, TRUE)), c(1.8*2.8,2*2.6), tolerance = 1e-5)
        expect_true(all(checkEquilibrium(g)$status == "pass"))
        named <- simulate(fit, counterfactual(exit = fit@model@labels[[2]][2]))
        expect_equal(named@quantityPost, final_result(path)@quantityPost)
    }
})

test_that("a merger and no further shock preserve AIDS and PCAIDS prices and shares", {
    p <- c(2, 2.2, 2.5)
    w <- c(.40, .35, .25)
    B <- matrix(c(-.40, .23, .17, .23, -.44, .21, .17, .21, -.38), 3)
    eta <- diag(B)/w - 1
    models <- list(
        calibrate("aids", "bertrand", prices = p, shares = w, margins = -1/eta,
            diversions = -t(B)/diag(B), mktElast = -1, ownerPre = LETTERS[1:3], priceStart = numeric(3)),
        calibrate("pcaids", "bertrand", prices = p, shares = w, knownElast = eta[1],
            mktElast = -1, ownerPre = LETTERS[1:3], priceStart = numeric(3)))
    for (fit in models) {
        merger <- counterfactual(ownership = c("A", "A", "C"))
        path <- simulate(fit, add_step(merger))
        x <- result_at(path, 1)
        y <- final_result(path)
        expect_true(all(x@pricePost > p))
        expect_true(all(checkEquilibrium(path)$status == "pass"))
        stale <- y
        stale@pricePost[1] <- p[1]
        bad <- checkEquilibrium(stale)
        expect_true(any(bad$check == "stationarity" & bad$status == "fail"))
        expect_equal(compare(y, outcomes = "price")$delta, 0, tolerance = 1e-5)
        expect_equal(calcPrices(y), calcPrices(x, FALSE), tolerance = 1e-5)
        expect_equal(calcPrices(y, FALSE), calcPrices(x, FALSE), tolerance = 1e-5)
        expect_equal(calcShares(y, FALSE), calcShares(x, FALSE), tolerance = 1e-5)
        saving <- c(-.1, 0, 0)
        resumed <- final_result(simulate(path, counterfactual(costs = saving)))
        direct <- simulate(fit, ownerPost = c("A", "A", "C"), mcDelta = saving)
        expect_equal(calcPrices(resumed, FALSE), calcPrices(direct, FALSE), tolerance = 1e-5)
    }
})

test_that("capacity auction paths retain survivor mass after a merger", {
    fit <- calibrate("auction2nd_cap", "auction2nd", capacities = c(.65, .30, .05),
        margins = c(.228, .209, .197), prices = c(3.89, 3.79, 3.74),
        reserve = NA, shareInside = .67, ownerPre = c("A", "B", "C"))
    merger <- counterfactual(ownership = c("A", "A", "C"))
    path <- simulate(fit, add_step(merger))
    y <- final_result(path)
    for (pre in c(TRUE, FALSE)) {
        expect_equal(as.numeric(calcShares(y, pre, exAnte = FALSE)), c(.95, NA, .05))
    }
    z <- final_result(simulate(path, counterfactual(costs = c(-.2, 0, 0))))
    expect_equal(as.numeric(calcShares(z, FALSE, exAnte = FALSE)), c(.82, NA, .05)/.87)
    expect_true(all(checkEquilibrium(z)$status == "pass"))
    # Expected payments and costs per opportunity use the purchase
    # probability once, even when a bidder survives on two original rows.
    totals <- compare(z, outcomes = c("quantity", "profit"))
    chance <- cdfG(z, pre = FALSE)
    expect_equal(totals$post, as.numeric(c(chance, chance *
        (calcExpectedPrice(z, FALSE) - calcExpectedLowestCost(z, FALSE)))), tolerance = 1e-6)
    z@pricePost[3] <- z@pricePost[3] + .1
    bad <- checkEquilibrium(z)
    expect_true(any(bad$check == "payment_identity" & bad$status == "fail"))
})

.blp_path_fit <- function(conduct = "auction2nd") {
    p <- c(2, 2.5, 3)
    s <- c(.2, .3, .1)
    suppressWarnings(specify("BLP", conduct, prices = p,
        shares = s, ownerPre = 1:3, insideSize = .6,
        parameters = list(alpha = -1.5, sigma = 0, meanval = log(s/.4) + 1.5*p,
                          integration = "auto"), bargpowerPre = rep(.5, 3)))
}

test_that("BLP auction exit values the score at observed costs and nets winner rents", {
    x <- simulate(.blp_path_fit(), counterfactual(exit = 3L))
    rent <- function(s) sum(-log1p(-s))/1.5
    loss <- -log(.9)/1.5 + rent(c(.2,.3)/.9) - rent(c(.2,.3,.1))
    expect_equal(as.numeric(CV(x))/x@mktSize, loss, tolerance = 1e-8)
    expect_equal(compare(x, outcomes = "consumer_welfare")$delta, -loss*x@mktSize,
                 tolerance = 1e-8)
})

test_that("BLP auction ownership changes conditional payments without changing future scores", {
    fit <- .blp_path_fit()
    path <- simulate(fit, add_step(counterfactual(ownership = c(1,1,3))))
    for (pre in c(TRUE, FALSE)) {
        expect_equal(as.numeric(calcShares(final_result(path), pre)), c(.2,.3,.1), tolerance = 1e-9)
    }
    expect_equal(as.numeric(CV(final_result(path))), 0, tolerance = 1e-8)
})

test_that("BLP bargaining compensation integrates draw-specific money values", {
    prices <- c(1.75, 2.10, 2.45)
    shares <- c(.30, .25, .25)
    nodes <- c(-1.5, -.25, .8, 1.75)
    weights <- c(.10, .20, .30, .40)
    delta <- c(2.4910160907, 2.6755256854, 3.0289102673)
    x <- suppressWarnings(antitrust:::.blp_model("bargaining", prices, shares,
        rep(.2, 3), 1:3, -1.35, .35, delta, nodes, weights, .2,
        bargpowerPre = rep(.3, 3)))
    x@pricePost <- prices + c(.1, -.05, .08)
    x@subset <- c(TRUE, FALSE, TRUE)
    loss <- vapply(-1.35 + .35 * nodes, function(a) {
        pre <- 1 + sum(exp(delta + a*prices))
        post <- 1 + sum(exp((delta + a*x@pricePost)[x@subset]))
        log(post/pre)/a
    }, numeric(1))
    expect_equal(as.numeric(CV(x))/x@mktSize, sum(weights*loss), tolerance = 1e-9)
})

test_that("fixed-roster BLP quality changes shift choice weights without moving the baseline", {
    for (conduct in c("moncom", "cournot", "auction2nd", "bargaining")) {
        fit <- .blp_path_fit(conduct)
        x <- simulate(fit, counterfactual(quality = c(Prod1 = .25)))
        expect_equal(as.numeric(calcShares(x, TRUE)), c(.2,.3,.1), tolerance = 1e-7)
        s <- as.numeric(calcShares(x, FALSE))
        # In auctions a quality change leaves the cost index unchanged.
        movement <- if (conduct == "auction2nd") 0 else x@pricePost[[1]] - 2
        odds <- s[1] / (1 - sum(s))
        expect_equal(as.numeric(odds), .25/.4 * exp(-1.5 * movement), tolerance = 1e-6)
        expect_equal(compare(x, outcomes = "quantity")$delta,
            (sum(s) - .6) * x@mktSize, tolerance = 1e-6)
    }
})

test_that("PCAIDS diagnostics detect stale solutions without observed price levels", {
    x <- pcaids(shares = c(.4, .35, .25), knownElast = -2, mktElast = -1,
        ownerPre = 1:3, ownerPost = c(1,1,3), priceStart = numeric(3))
    expect_true(all(checkEquilibrium(x)$status == "pass"))
    x@priceDelta[] <- 0
    bad <- checkEquilibrium(x)
    expect_true(any(bad$check == "stationarity" & bad$status == "fail"))
})

test_that("resumed mixed auction quality and additive costs keep the original score origin", {
    fit <- .blp_path_fit()
    proposal <- counterfactual(quality = c(Prod1 = .25))
    path <- simulate(fit, add_step(proposal, costs = c(-.06,0,0)))
    path <- simulate(path, counterfactual(costs = c(-.04,0,0)))
    # Independent logit benchmark at each endpoint. Conditional winner
    # rents are deducted once when valuing buyer welfare.
    rent <- function(s) sum(-log1p(-s))/1.5
    gain <- function(cut) {
        weights <- c(.25*exp(1.5*cut),.3,.1)
        total <- .4 + sum(weights)
        log(total)/1.5 - rent(weights / total) + rent(c(.2,.3,.1))
    }
    expected <- vapply(c(0,.06,.10), gain, numeric(1)) * fit@model@mktSize
    expect_equal(compare(path, outcomes = "consumer_welfare")$delta, expected, tolerance = 1e-7)
    expect_equal(compare(path, outcomes = "consumer_welfare", reference = "previous")$delta,
                 diff(c(0,expected)), tolerance = 1e-7)
})

test_that("nested PCAIDS checks the same solved shares after promotion", {
    fit <- calibrate("pcaids_nests", "bertrand", prices = c(2.9,3.4,2.2),
        shares = c(.2,.3,.5), margins = c(.33,.36,.44), ownerPre = LETTERS[1:3],
        knownElast = -3, mktElast = -1, nests = c("H","L","L"),
        priceStart = numeric(3), nestsParmStart = .5)
    path <- simulate(fit, add_step(counterfactual(ownership = c("A","A","C"))))
    expect_equal(calcShares(final_result(path), FALSE),
                 calcShares(result_at(path, 1), FALSE), tolerance = 1e-5)
    expect_true(all(checkEquilibrium(path)$status == "pass"))
})
