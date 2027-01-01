#' Check realized changes against the recorded intervention
#'
#' Tests the accounting identities of each intervention independently of
#' equilibrium convergence. The reference is the preceding solved market,
#' including when entry changes the set of products. Inspect every status.
#' An unavailable check is not a pass. Use \code{\link{checkEquilibrium}}
#' separately for the optimality conditions.
#'
#' Logit and CES audits compare demand, ownership, cost and profit at the
#' product level. A quality change adds log(1 + change) to a Logit index
#' and multiplies a CES weight by 1 + change. Homogeneous Cournot checks
#' plant access and capacity, then evaluates the prior cost schedules at
#' realized quantities with the proposed cost changes. No check re-solves
#' the market. Extensions implement \code{audit_transition()} on their
#' result class to submit model-specific comparisons.
#' @param path A recorded \code{\link{CounterfactualPath}}.
#' @param i A positive step number or unique label. NULL checks all steps.
#' @param tolerance Nonnegative tolerance. Monetary totals scale by the larger of one
#'   and the absolute expected amount. Other numeric checks use absolute tolerance.
#' @return A data frame of stages, checks, entities, absolute deviations,
#'   tolerance, status and message.
#' @export
checkTransition <- function(path, i = NULL, tolerance = 1e-6) {
    if (!is.numeric(tolerance) || length(tolerance) != 1L ||
        !is.finite(tolerance) || tolerance < 0) stop("Invalid tolerance")
    .require_history(path)
    stages <- if (is.null(i)) seq_along(path@steps) else .history_index(path, i)
    if (!length(stages) || any(stages == 0L)) stop("Select a recorded intervention")
    do.call(rbind, lapply(stages, function(j) {
        tryCatch(.check_transition(path, j, tolerance), error = function(e)
            data.frame(stage = j, check = "evaluation", entity = "market",
                deviation = NA_real_, tolerance, status = "error", message = conditionMessage(e)))
    }))
}

.transition_state <- function(x, pre) {
    model <- .path_market(x)
    retention <- getRetention(model, pre)
    effective <- if (pre) model@mcPre else model@mcPost
    owner <- .model_owner_ids(model, pre)
    core <- NULL
    if (.hasSlot(model, "firmOwnerPre"))
        owner <- if (pre) model@firmOwnerPre else model@firmOwnerPost
    if (.hasSlot(model, "corePre")) core <- if (pre) model@corePre else model@corePost
    list(labels = model@labels, active = .path_active(model, pre),
        price = if (pre) model@pricePre else model@pricePost,
        effective = effective, physical = effective * retention, retention = retention,
        owner = owner, weights = if (pre) model@ownerPre else model@ownerPost,
        core = core, alpha = model@slopes$alpha, gamma = model@slopes$gamma,
        meanval = model@slopes$meanval,
        size = model@mktSize)
}

.transition_values <- function(ids, base, values) {
    if (is.null(values)) return(base)
    if (is.null(names(values))) return(rep_len(values, length(ids)))
    base[match(names(values), ids)] <- values
    base
}

.audit_ownership <- function(ids, owner, weights, change, actual, actual_weights, add) {
    if (is.matrix(change)) {
        weights <- .align_market_matrix(change, ids, ids, "ownership")
    } else {
        if (length(owner) != length(ids)) {
            # A matrix-only baseline has no firm IDs. New entrants are
            # independent until a proposal assigns them to a firm.
            original <- seq_len(nrow(weights))
            expanded <- diag(length(ids))
            expanded[original, original] <- weights
            weights <- expanded
            if (!is.null(change)) owner <- ids[max.col(weights, ties.method = "first")]
        }
        if (length(owner) == length(ids)) {
            owner <- .transition_values(ids, owner, change)
            add("firm", actual, as.character(owner), ids)
            weights <- outer(owner, owner, "==")
        }
    }
    add("ownership", all(actual_weights == weights), TRUE)
    owner
}

.check_transition <- function(path, j, tolerance) {
    rows <- list()
    add <- function(check, actual, expected, entity = "market", monetary = FALSE) {
        limit <- tolerance
        if (is.null(expected)) {
            error <- NA_real_
            entity <- "market"
        } else if (length(actual) != length(expected)) {
            error <- Inf
            entity <- "market"
        } else if (is.numeric(expected)) {
            error <- abs(as.numeric(actual) - as.numeric(expected))
            # Equal unbounded plant capacities are an exact match.
            error[which(is.infinite(expected) & actual == expected)] <- 0
            if (monetary) limit <- tolerance * pmax(1, abs(as.numeric(expected)))
        } else {
            limit <- 0
            error <- as.numeric(as.character(actual) != as.character(expected))
        }
        rows[[length(rows) + 1L]] <<- data.frame(stage = j, check, entity,
            deviation = error, tolerance = limit, status = ifelse(is.na(error), "unavailable",
                ifelse(is.finite(error) & error <= limit, "pass", "fail")), message = "", row.names = NULL)
    }
    audit_transition(path@results[[j]], path, j, add)
    if (!length(rows)) stop("No accounting checks supplied for this transition")
    do.call(rbind, rows)
}

#' @rdname checkTransition
#' @param object The solved result at step \code{i}, for method dispatch.
#' @param add A callback \code{add(check, actual, expected, entity = "market",
#'   monetary = FALSE)}. Extension methods submit one comparison per call
#'   and use NULL for an unavailable reference. The return value is ignored.
#' @export
setGeneric("audit_transition", function(object, path, i, add)
    standardGeneric("audit_transition"), signature = "object")

#' @rdname checkTransition
#' @export
setMethod("audit_transition", "ANY", function(object, path, i, add) {
    before <- if (i == 1L) path@initial else path@results[[i - 1L]]
    after <- object
    a <- .transition_state(before, i == 1L)
    b <- .transition_state(after, FALSE)
    step <- path@steps[[i]]
    change <- step@changes
    boundary <- path@diagnostics$history$boundary
    if (!is.null(boundary) && i == boundary + 1L) {
        promoted <- path@diagnostics$fit
        neutral <- .transition_state(promoted, TRUE)
        for (key in c("labels", "active", "effective", "physical", "retention", "owner",
                      "meanval")) add(paste0("promotion_", key), neutral[[key]], a[[key]], a$labels)
        add("promotion_price", neutral$price[a$active], a$price[a$active], a$labels[a$active])
        add("promotion_profit", calcProducerSurplus(promoted, pre = TRUE)[a$active],
            calcProducerSurplus(before, pre = FALSE)[a$active], a$labels[a$active], monetary = TRUE)
        if (!is.null(a$core)) add("promotion_core", setequal(neutral$core, a$core), TRUE)
    }
    if (!is.null(change$combine)) {
        # Product combination is already defined by a public translation.
        change <- resolve_product_combination(if (i == 1L) path@initial else
            advance_market(.path_market(before)), step, costs = a$physical)@changes
    }
    entrants <- change$entry
    ids <- c(a$labels, vapply(entrants, function(e) e@label, character(1)))
    add("roster", identical(as.character(b$labels), as.character(ids)), TRUE)
    if (!identical(as.character(b$labels), as.character(ids))) return(invisible(NULL))
    active <- c(a$active, rep(TRUE, length(entrants))) &
        .counterfactual_subset(change$exit, length(ids), ids)
    add("active", b$active, active, ids)
    add("demand_slope", b$alpha, a$alpha)
    if (!is.null(a$gamma)) add("elasticity", b$gamma, a$gamma)
    add("market_size", b$size, a$size)
    q <- .transition_values(ids, numeric(length(ids)), change$quality)
    meanval <- c(a$meanval, vapply(entrants, function(e) e@meanval, numeric(1)))
    expected <- if (is.null(a$gamma)) meanval + log1p(q) else meanval * (1 + q)
    add("mean_utility", b$meanval, expected, ids)
    base <- c(a$physical, vapply(entrants, function(e) e@cost, numeric(1)))
    cost <- base * (1 + .transition_values(ids, numeric(length(ids)), change$costs))
    add("physical_cost", b$physical, cost, ids)
    tau <- change$tariff
    duty <- attr(step, "requested_duty", exact = TRUE)
    if (!is.null(duty)) tau <- duty / (1 + duty)
    default <- .history_diagnostics(path, i)$history$entrant_retention
    retention <- c(a$retention, vapply(entrants, function(e) {
        if (is.null(default)) return(1)
        if (is.null(e@extras$tariff)) default else 1 - e@extras$tariff
    }, numeric(1)))
    if (!is.null(tau)) retention <- .transition_values(ids, retention, 1 - tau)
    add("retention", b$retention, retention, ids)
    add("effective_cost", b$effective, cost / retention, ids)
    owner <- a$owner
    for (e in entrants) {
        used <- unique(owner)
        firm <- e@label
        if (is.null(default)) firm <- utils::tail(make.unique(c(used, firm)), 1L)
        else while (firm %in% used) firm <- paste0("entrant:", firm)
        owner <- c(owner, firm)
    }
    owner <- .audit_ownership(ids, owner, a$weights, change$ownership, b$owner, b$weights, add)
    if (!is.null(a$core) || !is.null(b$core)) {
        expected <- change$core
        if (is.null(expected)) expected <- owner[active & c(a$owner %in% a$core, rep(FALSE, length(entrants)))]
        else if (is.numeric(expected) || is.logical(expected))
            expected <- owner[if (is.logical(expected) && !is.null(names(expected)))
                expected[ids] else expected]
        else if (!all(expected %in% owner[active])) expected <- owner[match(expected, ids)]
        add("core", setequal(expected, b$core), TRUE)
    }
    quantities <- calcQuantities(after, pre = FALSE)
    profit <- (retention * b$price - cost) * quantities
    if (all(is.finite(quantities[active]))) {
        add("producer_profit", calcProducerSurplus(after, pre = FALSE)[active],
            profit[active], ids[active], monetary = TRUE)
    } else add("producer_profit", NULL, NULL)
    if (methods::is(after, "StructuralFit")) {
        account <- comparison_data(after, list(market = FALSE, outcomes = "government_revenue",
                                                 transition = TRUE))$post
        add("reported_firm", account$firm, b$owner, ids)
        add("reported_active", account$active, active, ids)
        add("reported_retention", account$retention, retention, ids)
        add("reported_effective_cost", account$effective_cost, cost / retention, ids)
        if (!is.null(b$core)) add("reported_core", account$core, b$owner %in% b$core, ids)
        add("government_revenue", account$government_revenue[active],
            ((1 - retention) * b$price * quantities)[active], ids[active], monetary = TRUE)
        add("reported_cost", calcMC(after, pre = FALSE)[active], cost[active], ids[active])
    }
    invisible(NULL)
})

#' @rdname checkTransition
#' @export
setMethod("audit_transition", "Cournot", function(object, path, i, add) {
    first <- i == 1L
    old <- if (first) path@initial else path@results[[i - 1L]]
    x <- path@steps[[i]]@changes
    plants <- old@labels[[1L]]
    markets <- old@labels[[2L]]
    add("roster", identical(object@labels, old@labels), TRUE)
    add("demand", object@demand, old@demand, markets)
    add("demand_slope", object@slopes, old@slopes, markets)
    add("intercept", object@intercepts, old@intercepts, markets)
    retention <- getRetention(old, first)
    add("retention", getRetention(object, FALSE), retention, markets)
    active <- old@subset
    if (length(active) != length(markets)) active <- rep(TRUE, length(markets))
    active <- active & .counterfactual_subset(x$exit, length(markets), markets)
    add("active", object@subset, active, markets)
    available <- if (first) old@productsPre else old@productsPost
    available[, !active] <- FALSE
    add("production_access", all(object@productsPost == available), TRUE)
    add("withdrawal", all(object@quantityPost[!available] == 0), TRUE)

    weights <- if (first) old@ownerPre else old@ownerPost
    .audit_ownership(plants, .model_owner_ids(old, first), weights, x$ownership,
        .model_owner_ids(object, FALSE), object@ownerPost, add)
    capacity <- if (first) old@capacitiesPre else old@capacitiesPost
    capacity <- .transition_values(plants, capacity, x$capacity)
    add("capacity", object@capacitiesPost, capacity, plants)

    # Evaluate the preceding schedules at the realized output. A change in
    # output alone can change both marginal and variable costs.
    factor <- 1 + .transition_values(plants, numeric(length(plants)), x$costs)
    if (!first) factor <- factor * (1 + old@mcDelta)
    add("cost_multiplier", 1 + object@mcDelta, factor, plants)
    q <- object@quantityPost
    cost <- function(funs) {
        factor * vapply(seq_along(plants), function(k) funs[[k]](q[k, ]), numeric(1))
    }
    mc <- cost(if (first) old@mcfunPre else old@mcfunPost)
    vc <- cost(if (first) old@vcfunPre else old@vcfunPost)
    add("physical_cost", calcMC(object, FALSE), mc, plants)
    add("variable_cost", calcVC(object, FALSE), vc, plants, monetary = TRUE)
    revenue <- rowSums(sweep(q, 2L, retention * object@pricePost, "*"), na.rm = TRUE)
    add("producer_profit", calcProducerSurplus(object, FALSE),
        revenue - vc, plants, monetary = TRUE)
})
