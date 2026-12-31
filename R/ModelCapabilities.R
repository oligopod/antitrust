#' Inspect operations available on a fitted market
#'
#' Use this after fitting a model to distinguish operations available directly
#' from those requiring extra inputs or particular market conditions. Use
#' \code{validate_counterfactual()} to check one complete proposal.
#' @param object A fitted market.
#' @param supported Character vector of operation names.
#' @param conditional,unavailable Named character vectors of requirements or
#'   reasons, indexed by operation. Extensions may add their own operations.
#' @return A data frame with columns \code{operation}, \code{status} and
#'   \code{reason}. Status is supported, conditional or unavailable. Support
#'   for individual operations does not guarantee joint feasibility or convergence.
#' @examples
#' fit <- calibrate("logit", "bertrand", prices = c(2, 2.2, 2.5),
#'   shares = c(.35, .25, .2), margins = c(.4, .35, .3),
#'   ownerPre = c("A", "B", "C"), insideSize = 100)
#' model_capabilities(fit)
#' @export
setGeneric("model_capabilities", function(object) standardGeneric("model_capabilities"))

#' @rdname model_capabilities
#' @export
capability_table <- function(supported = character(), conditional = character(),
                             unavailable = character()) {
    for (x in list(conditional, unavailable)) {
        if (length(x) && (!is.character(x) || is.null(names(x)) ||
                          anyNA(x) || any(!nzchar(trimws(x)))))
            stop("Give a named reason for each conditional or unavailable operation")
    }
    keys <- c(supported, names(conditional), names(unavailable))
    if (length(keys) && (!is.character(keys) || anyNA(keys) ||
                         any(!nzchar(trimws(keys))) || anyDuplicated(keys)))
        stop("Each operation must have one nonblank, unique name")
    ops <- union(c("ownership", "costs", "entry", "exit", "quality", "combine",
                   "capacity", "products", "tariff", "quota", "bargaining",
                   "leader", "core", "path", "welfare"), keys)
    status <- ifelse(ops %in% supported, "supported",
                     ifelse(ops %in% names(conditional), "conditional", "unavailable"))
    reason <- rep("No implementation for this fitted model.", length(ops))
    reason[status == "supported"] <- ""
    reason[match(names(conditional), ops)] <- unname(conditional)
    reason[match(names(unavailable), ops)] <- unname(unavailable)
    data.frame(operation = ops, status = status, reason = reason, stringsAsFactors = FALSE)
}

#' @rdname model_capabilities
#' @export
setMethod("model_capabilities", "AntitrustFit", function(object) {
    m <- object@model
    flags <- .model_counterfactual_capabilities(object@spec)
    row <- supportedModels()[object@spec$id, ]
    flags <- c(flags, path = row$path, welfare = row$welfare)
    conditions <- reasons <- character()
    if (!is.null(object@diagnostics$custom_economics)) {
        flags[c("combine", "entry", "quality")] <- FALSE
        reasons[c("combine", "entry", "quality")] <- "Custom conduct requires a fixed product and demand state."
    }
    if (flags["combine"])
        conditions["combine"] <- "Select products under common post-step ownership."
    if (flags["entry"]) {
        if (methods::is(m, "LogitNests") || methods::is(m, "CESNests"))
            conditions["entry"] <- "Supply nest membership and identified within-nest substitution."
        if (methods::is(m, "LogitCap")) conditions["entry"] <- "Supply entrant capacity."
    }
    if (methods::is(m, "Cournot") && any(m@demand != "linear")) {
        if (all(m@demand != "linear"))
            reasons["exit"] <- "Log-linear inverse demand has no finite choke price."
        else conditions["exit"] <- "Only products with linear inverse demand can exit."
    }
    if (flags["costs"] && .cost_state_mode(m) == "additive")
        conditions["costs"] <- "Use additive cost changes in currency per unit."
    if (methods::is(m, "Auction2ndCap"))
        conditions["costs"] <- "Use proportional capacity changes in original bidder order."
    if (identical(class(m)[1L], "Auction2ndLogit") && is.na(m@normIndex) &&
        !isTRUE(all.equal(as.numeric(m@priceOutside), 0)))
        reasons["path"] <- "The outside cost shock must be zero for a sequential auction."
    if (flags["welfare"] && methods::is(m, "AIDS") && anyNA(m@prices))
        conditions["welfare"] <- "Check the spending scale and price normalization for this market."
    capability_table(setdiff(names(flags)[flags], c(names(conditions), names(reasons))),
                     conditions, reasons)
})

#' Align a scenario vector with fitted labels
#'
#' @param x A positional or named vector.
#' @param labels Fitted product or plant identifiers in model order.
#' @param field Name of the scenario field for error messages.
#' @param partial Allow a named subset of fitted labels.
#' @return Unnamed vectors in their supplied order, or named vectors in fitted
#'   order. Missing, repeated and unknown identifiers are rejected.
#' @export
align_market_vector <- function(x, labels, field, partial = FALSE) {
    if (!is.null(dim(x))) stop("'", field, "' must be a vector")
    key <- names(x)
    if (is.null(key)) {
        if (length(x) != length(labels))
            stop("'", field, "' must supply one value per fitted label")
        return(x)
    }
    bad <- function(z) anyNA(z) || any(!nzchar(trimws(z, whitespace = "[\\h\\v]"))) ||
        anyDuplicated(z) > 0L
    if (bad(labels) || bad(key))
        stop("'", field, "' requires unique, nonblank fitted labels and names")
    unknown <- setdiff(key, labels)
    if (length(unknown))
        stop("'", field, "' contains unknown labels: ", paste(unknown, collapse = ", "))
    if (!partial && length(x) != length(labels))
        stop("'", field, "' must cover all fitted labels")
    x[match(labels[labels %in% key], key)]
}

.align_market_matrix <- function(x, rows, cols, field) {
    order_index <- function(keys, labels) {
        i <- seq_along(labels)
        if (is.null(keys)) return(i)
        unname(align_market_vector(stats::setNames(i, keys), labels, field))
    }
    x[order_index(rownames(x), rows), order_index(colnames(x), cols), drop = FALSE]
}

# Reuse the simulation step up to the solver boundary. Advance only structural
# state on the local copy. A later product combination may depend on shares
# that will only be observed after solving, so defer its nest choice.
.validate_fitted_steps <- function(object, cf) {
    if (!methods::is(cf, "Counterfactual")) stop("Expected a Counterfactual")
    methods::validObject(cf)
    .validate_counterfactual_spec(cf, object@spec)
    state <- object@model
    ids <- object@observed$ownerPre
    if (.ownership_matches_ids(state@ownerPre, ids))
        attr(state, "antitrust_owner_pre") <- as.character(ids)
    if (length(cf@steps) > 1L && identical(class(state)[1L], "Auction2ndLogit") &&
        is.na(state@normIndex) && !isTRUE(all.equal(as.numeric(state@priceOutside), 0)))
        stop("Sequential plain Logit auctions require a zero outside cost shock; nonzero outside cost shocks have no implemented revenue-state promotion.")
    for (i in seq_along(cf@steps)) {
        step <- cf@steps[[i]]
        if (!is.null(object@diagnostics$custom_economics) &&
            any(names(step@changes) %in% c("combine", "quality", "entry")))
            stop("Custom conduct requires a fixed product and demand state.")
        if (i > 1L && methods::is(state, "LogitNests") &&
            !is.null(step@changes$combine) && is.null(step@changes$combine$nest))
            step@changes$combine$nest <- as.character(state@nests[which(state@subset)[1L]])
        # Simulation emits the economic warnings once, using the solved state.
        state <- suppressWarnings(.model_counterfactual_step(
            object, state, step, NULL, FALSE, preflight = TRUE)$result)
        if (i == length(cf@steps)) break
        attr(state, "antitrust_owner_pre") <- .model_owner_ids(state, FALSE)
        state@ownerPre <- state@ownerPost
        if (.hasSlot(state, "subset")) attr(state, "antitrust_subset_pre") <- state@subset
        if (methods::is(state, "Cournot")) state@productsPre <- state@productsPost
    }
    invisible(cf)
}
