# Marginal revenue includes the price effect on every controlled plant.
# For leaders differentiate the *joint* follower equations J R = -B.
# Solve the transposed system once for all leaders' profit gradients.
.plant_mr <- function(q, p, dp, d2p, owner, leader, free, binding, dmc) {
    owned <- crossprod(owner, q)
    exposure <- sweep(owned, 2L, dp, "*")
    mr <- sweep(exposure, 2L, p, "+")
    if (is.null(leader)) return(mr)
    L <- which(leader, arr.ind = TRUE)
    F <- which(free & !leader, arr.ind = TRUE)
    if (!nrow(L) || !nrow(F)) return(mr)
    i <- F[, 1L]
    k <- F[, 2L]
    derivative <- function(j) {
        same_market <- outer(k, j[, 2L], "==")
        same_plant <- outer(i, j[, 1L], "==")
        same_market * (dp[k] + d2p[k] * owned[F] +
            dp[k] * t(owner[j[, 1L], i, drop = FALSE])) - same_plant * dmc[i]
    }
    J <- derivative(F)
    B <- derivative(L)
    # A binding plant redistributes output across its goods. Its total
    # output is locally fixed. One multiplier per plant enforces this.
    fixed <- intersect(which(binding), i)
    if (length(fixed)) {
        A <- outer(fixed, i, "==") * 1
        J <- rbind(cbind(J, -t(A)), cbind(A, matrix(0, length(fixed), length(fixed))))
        B <- rbind(B, outer(fixed, L[, 1L], "==") * 1)
    }
    # Own follower decisions satisfy the envelope condition.
    value <- exposure[L[, 1L], k, drop = FALSE]
    value[t(owner[i, L[, 1L], drop = FALSE]) == 1] <- 0
    value <- cbind(value, matrix(0, nrow(L), length(fixed)))
    adjoint <- tryCatch(solve(t(J), t(value)), error = function(e)
        stop("Singular joint follower response. Check ownership and plant costs.", call. = FALSE))
    mr[L] <- mr[L] - colSums(adjoint * B)
    mr
}

# Projection onto nonnegative plant quantities with a shared capacity.
.plant_project <- function(z, cap) {
    q <- pmax(z, 0)
    for (i in which(rowSums(q) > cap)) {
        u <- sort(q[i, ], decreasing = TRUE)
        shift <- max((cumsum(u) - cap[i]) / seq_along(u))
        q[i, ] <- pmax(q[i, ] - shift, 0)
    }
    q
}

# A derivative at one quantity cannot certify a custom cost function globally.
# Recognize the built-in factory's closures, including in previously saved fits.
.stack_affine_cost <- function(mc, vc, dmc) {
    env <- environment(mc)
    if (is.null(env) || !identical(parent.env(env), environment(.plant_costs)) ||
        !identical(env, environment(vc)) || !identical(env, environment(dmc)) ||
        !is.numeric(env$k) || length(env$k) != 1L || !is.finite(env$k) || env$k <= 0 ||
        !is.logical(env$linear) || length(env$linear) != 1L || is.na(env$linear))
        return(NULL)
    ref <- .plant_costs(env$k, env$linear)
    if (!identical(mc, ref$mc, ignore.environment = TRUE) ||
        !identical(vc, ref$vc, ignore.environment = TRUE) ||
        !identical(dmc, ref$dmc, ignore.environment = TRUE)) return(NULL)
    c(mc(0), dmc(0))
}

# One independent leader with independent Cournot followers in a single
# linear market. Reverse both price and marginal value for an input market.
# Unsupported specifications retain the general local solver.
.stack_response <- function(object, pre, q) {
    if (ncol(q) != 1L || object@demand != "linear") return(NULL)
    cap <- if (pre) object@capacitiesPre else object@capacitiesPost
    active <- (if (pre) object@productsPre else object@productsPost) & cap > 0
    players <- which(active)
    leader <- which(active & (if (pre) object@isLeaderPre else object@isLeaderPost))
    if (length(leader) != 1L || length(players) < 2L) return(NULL)
    owner <- if (pre) object@ownerPre else object@ownerPost
    if (any(owner[players, players] != diag(length(players)))) return(NULL)
    mc <- if (pre) object@mcfunPre else object@mcfunPost
    vc <- if (pre) object@vcfunPre else object@vcfunPost
    dmc <- if (pre) object@dmcfunPre else object@dmcfunPost
    coeff <- Map(.stack_affine_cost, mc[players], vc[players], dmc[players])
    if (any(vapply(coeff, is.null, logical(1)))) return(NULL)
    sign <- if (object@output) 1 else -1
    a <- sign * object@intercepts
    b <- -sign * object@slopes
    cost <- matrix(0, nrow(q), 2L)
    cost[players, ] <- sign * do.call(rbind, coeff)
    cost <- cost * .plant_cost_factor(object, pre)
    c0 <- cost[, 1L]
    d <- cost[, 2L]
    if (!is.finite(b) || b <= 0 || any(!is.finite(cost)) || any(d < 0)) return(NULL)

    # At market price p = a - b Q, each follower's KKT solution is
    # clip((p - c0)/(b + d), 0, cap). Thus L(p) = (a-p)/b - sum(q_f(p))
    # decreases strictly. Its only kinks are follower entry and capacity.
    f <- setdiff(players, leader)
    denom <- b + d[f]
    full <- c0[f] + denom * cap[f]
    followers <- function(p) pmin(cap[f], pmax(0, (p - c0[f]) / denom))
    knots <- c(c0[f], full)
    prices <- sort(unique(c(a, knots[knots < a])), decreasing = TRUE)
    left <- (a - prices) / b - vapply(prices, function(p) sum(followers(p)), numeric(1))
    # Just below each price knot, p(L) = intercept - slope * L. The last
    # segment extends to arbitrarily large L with all followers inactive.
    slope <- vapply(prices, function(p) {
        free <- p > c0[f] & p <= full
        b / (1 + sum(b / denom[free]))
    }, numeric(1))
    intercept <- prices + slope * left
    lower <- pmax(0, left)
    upper <- pmin(cap[leader], c(left[-1L], Inf))
    feasible <- lower <= upper
    # Profit is concave quadratic on each segment, so clipping its stationary
    # point also covers optima at kinks, zero output and leader capacity.
    stationary <- (intercept - c0[leader]) / (2 * slope + d[leader])
    candidate <- pmin(upper, pmax(lower, stationary))
    profit <- function(L, j)
        (intercept[j] - slope[j] * L - c0[leader] - d[leader] * L / 2) * L
    j <- which(feasible)
    best <- j[which.max(profit(candidate[j], j))]
    L <- candidate[best]
    current <- min(cap[leader], max(0, q[leader]))
    observed <- profit(current, findInterval(current, left))
    optimum <- profit(L, best)
    q[] <- 0
    q[leader] <- L
    q[f] <- followers(intercept[best] - slope[best] * L)
    list(quantity = q, leader = leader, gain = max(0, optimum - observed),
         scale = max(1, abs(optimum), abs(observed)))
}

.solve_plants <- function(object, pre, market, ...) {
    if (market) return(sum(if (pre) object@quantityPre else object@quantityPost, na.rm = TRUE))
    owner <- if (pre) object@ownerPre else object@ownerPost
    products <- if (pre) object@productsPre else object@productsPost
    cap <- if (pre) object@capacitiesPre else object@capacitiesPost
    if (anyNA(cap) || any(cap < 0)) stop("Plant capacities must be nonnegative numbers.")
    active <- products & cap > 0
    leader <- NULL
    if (methods::is(object, "Stackelberg")) {
        leader <- active & (if (pre) object@isLeaderPre else object@isLeaderPost)
    }
    q <- matrix(0, nrow(products), ncol(products), dimnames = object@labels)
    if (!any(active) && all(object@demand == "linear")) return(q)
    if (!is.null(leader)) {
        response <- .stack_response(object, pre, q)
        if (!is.null(response)) return(response$quantity)
    }
    linear <- object@demand == "linear"
    if (any(!linear & colSums(active) == 0))
        stop("Log-linear inverse demand requires positive market output.")
    q[active] <- object@quantityStart[active]
    q[!is.finite(q)] <- 0
    q <- .plant_project(q, cap)
    scale <- max(object@quantities, na.rm = TRUE)
    for (j in which(!linear & colSums(q) == 0)) {
        rows <- which(active[, j])
        q[rows, j] <- pmin(scale, cap[rows] / ncol(q))
    }
    q <- .plant_project(q, cap)
    price_scale <- max(object@prices)
    direction <- if (object@output) 1 else -1
    b <- object@slopes
    a <- object@intercepts
    ctrl <- object@control.equ
    tol <- if (is.null(ctrl$tol)) 1e-8 else ctrl$tol
    limit <- if (is.null(ctrl$maxit)) 2000L else ctrl$maxit
    free <- active
    binding <- rep(FALSE, nrow(q))
    project <- function(z) {
        ans <- q
        ans[active] <- z * scale
        .plant_project(ans, cap)
    }
    # Normal map: q = projection(z), z - q = scaled marginal profit.
    # Unlike a penalty, the normal is exactly zero in the interior.
    residual <- function(z) {
        y <- project(z)
        Q <- colSums(y)
        Q[!linear] <- pmax(Q[!linear], scale * 1e-12)
        p <- ifelse(linear, a + b * Q, exp(a) * Q^b)
        dp <- ifelse(linear, b, b * p / Q)
        d2p <- ifelse(linear, 0, (b - 1) * dp / Q)
        if (pre) object@quantityPre <- y else object@quantityPost <- y
        mr <- .plant_mr(y, p, dp, d2p, owner, leader, free, binding, calcdMC(object, pre))
        gradient <- direction * (mr - calcMC(object, pre))
        z - y[active] / scale - gradient[active] / price_scale
    }
    start <- q[active] / scale
    # Recompute the local follower response if a plant hits a constraint.
    for (iteration in seq_len(length(start) + 2L)) {
        candidate <- tryCatch(nleqslv::nleqslv(start, residual, method = "Newton",
            control = list(ftol = min(1e-10, tol), maxit = limit, allowSingular = TRUE))$x,
            error = function(e) start)
        if (max(abs(residual(candidate))) > tol) {
            candidate <- BB::BBsolve(start, residual, quiet = TRUE, control = ctrl, ...)$par
        }
        if (max(abs(residual(candidate))) > tol)
            stop("Plant equilibrium did not converge to the constrained first-order conditions.")
        ans <- project(candidate)
        if (any(!linear & colSums(ans) <= 0))
            stop("Log-linear inverse demand requires positive market output.")
        if (is.null(leader) || !any(leader)) return(ans)
        next_free <- active & (leader | ans > 0)
        next_binding <- is.finite(cap) & rowSums(ans) >= cap - tol * scale &
            rowSums(next_free & !leader) > 0
        if (all(free == next_free) && all(binding == next_binding)) return(ans)
        free <- next_free
        binding <- next_binding
        start <- candidate
    }
    stop("Stackelberg follower constraints did not stabilize.")
}
