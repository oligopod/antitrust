#' Check realized changes against the recorded intervention
#'
#' Tests the accounting identities of each intervention independently of
#' equilibrium convergence. The reference is the preceding solved market,
#' including when entry changes the set of products. Inspect every status.
#' An unavailable check is not a pass. Use \code{\link{checkEquilibrium}}
#' separately for the optimality conditions.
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
        core = core, alpha = model@slopes$alpha, meanval = model@slopes$meanval,
        size = model@mktSize)
}

.check_transition <- function(path, j, tolerance) {
    before <- if (j == 1L) path@initial else path@results[[j - 1L]]
    after <- path@results[[j]]
    a <- .transition_state(before, j == 1L)
    b <- .transition_state(after, FALSE)
    step <- path@steps[[j]]
    change <- step@changes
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
            if (monetary) limit <- tolerance * pmax(1, abs(as.numeric(expected)))
        } else {
            limit <- 0
            error <- as.numeric(as.character(actual) != as.character(expected))
        }
        rows[[length(rows) + 1L]] <<- data.frame(stage = j, check, entity,
            deviation = error, tolerance = limit, status = ifelse(is.na(error), "unavailable",
                ifelse(is.finite(error) & error <= limit, "pass", "fail")), message = "", row.names = NULL)
    }
    boundary <- path@diagnostics$history$boundary
    if (!is.null(boundary) && j == boundary + 1L) {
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
        change <- resolve_product_combination(if (j == 1L) path@initial else
            advance_market(.path_market(before)), step, costs = a$physical)@changes
    }
    entrants <- change$entry
    ids <- c(a$labels, vapply(entrants, function(e) e@label, character(1)))
    add("roster", identical(as.character(b$labels), as.character(ids)), TRUE)
    if (!identical(as.character(b$labels), as.character(ids))) return(do.call(rbind, rows))
    active <- c(a$active, rep(TRUE, length(entrants))) &
        .counterfactual_subset(change$exit, length(ids), ids)
    add("active", b$active, active, ids)
    add("demand_slope", b$alpha, a$alpha)
    add("market_size", b$size, a$size)
    replace_values <- function(base, values) {
        if (is.null(values)) return(base)
        if (is.null(names(values))) return(rep_len(values, length(ids)))
        base[match(names(values), ids)] <- values
        base
    }
    q <- replace_values(numeric(length(ids)), change$quality)
    meanval <- c(a$meanval, vapply(entrants, function(e) e@meanval, numeric(1)))
    add("mean_utility", b$meanval, meanval + log1p(q), ids)
    base <- c(a$physical, vapply(entrants, function(e) e@cost, numeric(1)))
    cost <- base * (1 + replace_values(numeric(length(ids)), change$costs))
    add("physical_cost", b$physical, cost, ids)
    tau <- change$tariff
    duty <- attr(step, "requested_duty", exact = TRUE)
    if (!is.null(duty)) tau <- duty / (1 + duty)
    default <- .history_diagnostics(path, j)$history$entrant_retention
    retention <- c(a$retention, vapply(entrants, function(e) {
        if (is.null(default)) return(1)
        if (is.null(e@extras$tariff)) default else 1 - e@extras$tariff
    }, numeric(1)))
    if (!is.null(tau)) retention <- replace_values(retention, 1 - tau)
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
    weights <- change$ownership
    if (is.matrix(weights)) {
        if (!is.null(rownames(weights))) weights <- weights[ids, ids, drop = FALSE]
    } else if (length(owner) == length(ids)) {
        owner <- replace_values(owner, weights)
        add("firm", b$owner, as.character(owner), ids)
        weights <- outer(owner, owner, "==")
    } else if (is.null(weights) && !length(entrants)) weights <- a$weights
    if (is.matrix(weights)) add("ownership", all(b$weights == weights), TRUE)
    else add("ownership", NULL, NULL)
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
    do.call(rbind, rows)
}
