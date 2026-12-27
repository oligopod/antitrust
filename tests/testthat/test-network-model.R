test_that("network demand and objective weights recover standalone multiproduct price FOCs", {
    prices <- c(2.4, 2.1, 3.5)
    nest <- c("B", "A", "B")
    owner <- c("u", "v", "u")
    for (demand in c("logit", "logit_nests", "ces", "ces_nests")) {
        market <- network_model(model_spec(demand, "bertrand"))
        ces <- startsWith(demand, "ces")
        nested <- endsWith(demand, "nests")
        alpha <- if (ces) 3 else 1.5
        delta <- if (ces) log(c(1, 2, 1.3)) else c(2.1, 2.5, 3.2)
        sigma <- if (ces) c(B = 4, A = 3.2) else c(B = .7, A = 1)
        parameters <- if (ces) {
            list(gamma = alpha, meanval = exp(delta), shareInside = .6,
                 normIndex = NA_integer_)
        } else list(alpha = -alpha, meanval = delta)
        if (nested) parameters$sigma <- sigma
        fit <- do.call(specify, c(list(demand = demand, conduct = "bertrand",
            prices = prices, parameters = parameters, ownerPre = owner),
            if (nested) list(nests = nest)))
        eval_market <- function(p) market$evaluate(
            p, delta, alpha, 100, TRUE, if (nested) nest, if (nested) sigma[nest])
        g <- eval_market(prices)
        expected <- 100 * calcShares(fit, revenue = ces)
        if (ces) expected <- expected / prices
        expect_equal(unname(g$q), unname(expected), tolerance = 1e-11)
        weights <- market$weights(owner, letters[1:3])
        foc <- g$q + drop((weights * t(g$dq)) %*% (prices - calcMC(fit)))
        expect_lt(max(abs(foc)), 1e-10)
        # All cross-derivatives including those outside the seller's portfolio.
        expect_equal(unname(g$dq), numDeriv::jacobian(function(p) eval_market(p)$q, prices),
                     tolerance = 1e-7)
        expect_equal(-numDeriv::grad(function(p) eval_market(p)$surplus, prices),
                     unname(g$q), tolerance = 1e-7)
    }
})

test_that("network CES conserves a closed budget and nests collapse at equal elasticities", {
    nested <- network_model(model_spec("ces_nests", "bertrand"))$evaluate
    flat <- network_model(model_spec("ces", "bertrand"))$evaluate
    p <- c(2, 3, 4)
    delta <- c(800, 801, -800)
    g <- nested(p, delta, 2, 100, FALSE, c("a", "a", "b"), rep(2, 3))
    simple <- flat(p, delta, 2, 100, FALSE)
    expect_equal(g$q, simple$q)
    expect_equal(unname(g$dq), unname(simple$dq))
    expect_equal(g$surplus, simple$surplus)
    expect_equal(sum(g$q * p), 100)
    expect_equal(unname(drop(g$dq %*% p)), -unname(g$q))
    expect_error(nested(p, delta, 2, 100, FALSE, c("a", "a", "b"), c(3, 4, 3)),
                 "Inconsistent sigma")
    expect_error(flat(c(1, 0, 1), delta, 2, 100), "positive prices")
})

test_that("unsupported selector and calibration variants cannot silently change the game", {
    expect_error(network_model(model_spec("ces", "cournot")), "Unsupported network model")
    expect_error(network_model(model_spec("logit", "bertrand", "alm")),
                 "Unsupported network model")
    spec <- model_spec("logit", "bertrand")
    spec$conduct <- "cournot"
    expect_error(network_model(spec), "valid antitrust_model_spec")
})

test_that("singleton nests preserve the flat Logit derivative at small sigma", {
    market <- network_model(model_spec("logit_nests", "bertrand"))
    out <- market$evaluate(1, 1, 1, 100, TRUE, "a", 1e-16)
    expect_equal(as.numeric(out$q), 50)
    expect_equal(out$dq[1, 1], -25)
})
