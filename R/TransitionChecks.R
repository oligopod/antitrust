#' Check a recorded intervention against the preceding market
#'
#' Compare each selected result with the market immediately before it and
#' the changes recorded for that step. The first step uses the original
#' market. Prices and quantities may respond to the intervention. Use
#' \code{\link{checkEquilibrium}} separately to assess optimality.
#'
#' The check uses stored results without solving again. It covers standard
#' output Logit and CES Bertrand and Cournot histories, linear and log-linear
#' homogeneous Cournot, and compatible core-fringe, tariff and debt histories.
#' An intervention recorded for the wrong product can still pass if applied
#' as recorded. The check covers realized changes, not restart metadata.
#' @param path A \code{\linkS4class{CounterfactualPath}}. For one intervention,
#'   use \code{simulate(fit, proposal, return_path = TRUE)} on supported fits.
#' @param step Positive step number, unique label, or NULL for the entire path.
#' @param details If TRUE, return only discrepancies and incomplete checks.
#' @param tolerance Nonnegative absolute tolerance. For monetary totals it
#'   scales with the larger of one and the absolute expected amount.
#' @return One logical value. TRUE means all selected checks passed. FALSE
#'   means at least one mismatch, even if another check was unavailable.
#'   NA means verification was incomplete with no confirmed mismatch.
#'   With details, a data frame gives the stage, check, entity, expected and
#'   actual values as text, numeric deviation, tolerance, status and message.
#'   A successful check returns zero rows.
#' @examples
#' fit <- specify("logit", "bertrand", prices = c(2, 2.3, 2.6),
#'     ownerPre = LETTERS[1:3], labels = letters[1:3], insideSize = 100,
#'     parameters = list(alpha = -1.5, meanval = c(2.5, 2.3, 2.1)))
#' deal <- counterfactual(ownership = c(b = "A"), label = "merger")
#' path <- simulate(fit, add_step(deal, costs = c(b = -.1), label = "savings"))
#' transition_ok(path)
#' transition_ok(path, "savings")
#' transition_ok(path, 2, details = TRUE)
#' @export
transition_ok <- function(path, step = NULL, details = FALSE, tolerance = 1e-6) {
    if (!isTRUE(details) && !isFALSE(details)) stop("Supply TRUE or FALSE for details")
    issues <- checkTransition(path, step, tolerance, problems_only = TRUE)
    if (details) return(issues)
    if (any(issues$status == "fail")) return(FALSE)
    if (nrow(issues)) return(NA)
    TRUE
}

.transition_issue <- function(stage, status, message) {
    data.frame(stage, check = "evaluation", entity = "market",
        expected = NA_character_, actual = NA_character_, deviation = NA_real_,
        tolerance = NA_real_, status, message, stringsAsFactors = FALSE)
}

# Tests also inspect successful comparisons. For ordinary calls, avoid
# formatting values or constructing a data frame per successful comparison.
checkTransition <- function(path, i = NULL, tolerance = 1e-6, audit = .audit_transition,
                            problems_only = FALSE) {
    if (!is.numeric(tolerance) || length(tolerance) != 1L ||
        !is.finite(tolerance) || tolerance < 0) stop("Invalid tolerance")
    if (!methods::is(path, "CounterfactualPath")) stop("Supply a CounterfactualPath")
    stages <- if (is.null(i)) seq_along(path@steps) else
        .stage_number(i, vapply(path@steps, .step_label, character(1)))
    if (!length(stages) || any(stages == 0L)) stop("Select a recorded intervention")
    unavailable <- tryCatch({ .require_history(path); NULL }, error = conditionMessage)
    if (!is.null(unavailable))
        return(.transition_issue(stages, "unavailable", unavailable))
    rows <- lapply(stages, function(j) .check_transition(path, j, tolerance, audit, problems_only))
    if (all(vapply(rows, is.null, logical(1))))
        return(.transition_issue(NA_integer_, "", "")[0, ])
    do.call(rbind, rows)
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
        outside = model@priceOutside, size = model@mktSize)
}

.transition_values <- function(ids, base, values, scalar = FALSE) {
    if (is.null(values)) return(base)
    keys <- names(values)
    if (is.factor(values)) values <- as.character(values)
    if (is.null(keys)) {
        if (scalar && length(values) == 1L) return(rep(values, length(ids)))
        if (length(values) != length(ids)) stop("Expected one value per row")
        return(values)
    }
    index <- match(keys, ids)
    if (anyNA(index) || anyNA(keys) || any(!nzchar(keys)) || anyDuplicated(index) ||
        anyDuplicated(ids)) stop("Unknown or ambiguous recorded identifier")
    base[index] <- values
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
    add("ownership", identical(dim(actual_weights), dim(weights)) && all(actual_weights == weights), TRUE)
    owner
}

.check_transition <- function(path, j, tolerance, audit, problems_only) {
    checked <- FALSE
    rows <- list()
    add <- function(check, actual, expected, entity = "market", monetary = FALSE) {
        limit <- tolerance
        if (is.null(expected)) {
            actual <- expected <- NA_character_
            error <- NA_real_
            entity <- "market"
        } else if (length(actual) != length(expected)) {
            actual <- paste("length", length(actual))
            expected <- paste("length", length(expected))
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
        if (!length(error)) return(invisible(NULL))
        checked <<- TRUE
        pass <- is.finite(error) & error <= limit
        if (problems_only && all(pass)) return(invisible(NULL))
        status <- ifelse(is.na(error), "unavailable", ifelse(pass, "pass", "fail"))
        row <- data.frame(stage = j, check, entity, expected = as.character(expected),
            actual = as.character(actual), deviation = error, tolerance = limit,
            status, message = "", row.names = NULL, stringsAsFactors = FALSE)
        rows[[length(rows) + 1L]] <<- if (problems_only) row[!pass, ] else row
    }
    # Keep confirmed mismatches even when a later comparison cannot run.
    problem <- tryCatch({
        audit(path@results[[j]], path, j, add)
        if (!checked) .transition_issue(j, "unavailable", "No comparisons available")
    }, error = function(e) .transition_issue(j, "error", conditionMessage(e)))
    if (!is.null(problem)) rows[[length(rows) + 1L]] <- problem
    do.call(rbind, rows)
}

.audit_transition <- function(object, path, i, add) UseMethod(".audit_transition")

.audit_transition.default <- function(object, path, i, add) {
    model <- .path_market(object)
    if (!class(model)[1L] %in% c("Logit", "CES", "CESCournot", "LogitCournot",
                                  "CoreFringeLogit", "Cournot"))
        return(add("model", NULL, NULL))
    plant <- methods::is(object, "Cournot")
    fields <- if (plant) c("ownership", "costs", "capacity", "exit") else
        c("ownership", "costs", "entry", "exit", "quality", "combine", "tariff",
          if (.hasSlot(model, "corePre")) "core")
    for (field in setdiff(names(path@steps[[i]]@changes), fields))
        add(field, NULL, NULL)
    if (plant) return(.audit_plant_transition(object, path, i, add))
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
    if (!is.null(a$alpha)) add("demand_slope", b$alpha, a$alpha)
    if (!is.null(a$gamma)) add("elasticity", b$gamma, a$gamma)
    add("market_size", b$size, a$size)
    add("outside_price", b$outside, a$outside)
    q <- .transition_values(ids, numeric(length(ids)), change$quality)
    meanval <- c(a$meanval, vapply(entrants, function(e) e@meanval, numeric(1)))
    expected <- if (is.null(a$gamma)) meanval + log1p(q) else meanval * (1 + q)
    add("mean_utility", b$meanval, expected, ids)
    base <- c(a$physical, vapply(entrants, function(e) e@cost, numeric(1)))
    trade <- methods::is(after, "TariffGameFit")
    cost <- base * (1 + .transition_values(ids, numeric(length(ids)), change$costs, scalar = trade))
    add("physical_cost", b$physical, cost, ids)
    tau <- change$tariff
    duty <- attr(step, "requested_duty", exact = TRUE)
    if (!is.null(duty)) tau <- duty / (1 + duty)
    default <- .history_diagnostics(path, i)$history$entrant_retention
    allowed <- if (!is.null(default)) "tariff" else character()
    for (e in step@changes$entry) {
        if (length(e@extras) && (is.null(names(e@extras)) ||
            anyDuplicated(names(e@extras)) || !all(names(e@extras) %in% allowed)))
            add("entrant_terms", NULL, NULL)
    }
    retention <- c(a$retention, vapply(entrants, function(e) {
        if (is.null(default)) return(1)
        if (is.null(e@extras$tariff)) default else 1 - e@extras$tariff
    }, numeric(1)))
    if (!is.null(tau)) retention <- .transition_values(ids, retention, 1 - tau, scalar = trade)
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
}

.audit_plant_transition <- function(object, path, i, add) {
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
}
