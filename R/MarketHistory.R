# A path stores native results. The owning fit knows how to turn a result
# into a fresh baseline. Only a change of family needs a second fit.
.history_supported <- function(fit) {
    identical(class(fit@model)[[1L]], "Logit") && isTRUE(fit@model@output) &&
        identical(fit@spec$id, "logit::bertrand") &&
        is.null(fit@diagnostics$custom_economics)
}

#' @rdname market_at
#' @export
setGeneric("restore_market", function(object, result = NULL)
    standardGeneric("restore_market"), signature = "object")

#' @rdname market_at
#' @export
setMethod("restore_market", "AntitrustFit", function(object, result = NULL) {
    if (!.history_supported(object))
        stop("Market restoration requires standard output Logit Bertrand")
    if (is.null(result)) return(object)
    model <- advance_market(result)
    ids <- .model_owner_ids(model)
    if (is.null(ids)) ids <- model@ownerPre
    # Only the original fit retains calibration inputs. A new analysis
    # starts with current market levels, including new products.
    # Legacy input slots retain their calibration meaning (including the
    # strictly positive input shares of products that subsequently exited).
    active <- model@subset
    model@priceStart[active] <- model@pricePre[active]
    object@model <- model
    object@observed <- list(prices = model@pricePre, shares = calcShares(model, pre = TRUE),
        margins = calcMargins(model, pre = TRUE), ownerPre = ids, labels = model@labels,
        priceOutside = model@priceOutside, priceStart = model@priceStart,
        output = TRUE, insideSize = sum(calcQuantities(model, pre = TRUE)[active]))
    object@parameters <- model@slopes
    object@diagnostics <- list(route = "market_at", source = "realized",
        status = "completed", solver = object@diagnostics$solver)
    object
})

#' @rdname market_at
#' @export
record_history <- function(path, prefix = NULL) {
    fit <- path@diagnostics$fit
    package <- attr(class(fit), "package", exact = TRUE)
    history <- list(format = 1L, package = package,
                    version = as.character(getNamespaceVersion(package)))
    if (!is.null(prefix)) {
        .require_history(prefix)
        if (!is.null(prefix@diagnostics$history$source))
            stop("A history already promoted to policy cannot be promoted again")
        history$boundary <- length(prefix@steps)
        history$source <- prefix@diagnostics
        path@initial <- prefix@initial
        path@steps <- c(prefix@steps, path@steps)
        path@results <- c(prefix@results, path@results)
    }
    path@diagnostics$history <- history
    path
}

.require_history <- function(path) {
    if (!methods::is(path, "CounterfactualPath") ||
        !identical(path@diagnostics$history$format, 1L) ||
        length(path@steps) != length(path@results))
        stop("Expected a recorded history from a supported model and compatible package version")
    history <- path@diagnostics$history
    for (segment in list(history, history$source$history)) {
        if (is.null(segment)) next
        if (!identical(segment$format, 1L) ||
            !requireNamespace(segment$package, quietly = TRUE) ||
            utils::compareVersion(as.character(getNamespaceVersion(segment$package)),
                                  segment$version) < 0L)
            stop("History requires ", segment$package, " ", segment$version,
                 " or a newer compatible build")
    }
}

.history_index <- function(path, i) {
    .require_history(path)
    if (is.character(i))
        return(.stage_number(i, vapply(path@steps, .step_label, character(1))))
    if (length(i) != 1L || !is.numeric(i) || !is.finite(i) ||
        i != trunc(i) || i < 0L || i > length(path@steps))
        stop("Supply an existing step number or unique label")
    as.integer(i)
}

.history_diagnostics <- function(path, i) {
    d <- path@diagnostics
    if (!is.null(d$history$boundary) && i <= d$history$boundary)
        d <- d$history$source
    d
}

#' Resume or inspect a realized market
#'
#' Use \code{market_at()} to start a standalone analysis at a recorded
#' equilibrium. Step zero is the original fitted baseline. A positive
#' step selects the realized post-change market. Use \code{branch_path()}
#' to retain all interventions through a chosen step and append a new
#' proposal with \code{simulate()}. Neither operation solves a market.
#' Supply unique labels or integer positions. Keep alternatives in an
#' ordinary named list and use \code{saveRDS()} and \code{readRDS()} with
#' compatible package builds. The path retains its original observations.
#' A newly rebased market lacks calibration inputs for update or respecify.
#'
#' Supported for standard output Logit Bertrand and extensions implementing
#' the restoration contract. Extension authors use \code{record_history()}
#' after solving a path and implement \code{restore_market()} on the
#' owning fit. The optional prefix describes a neutral change of mechanism.
#' @param path A recorded counterfactual path.
#' @param i,from A step number or unique step label.
#' @param object The owning fitted model.
#' @param result A solved result, or NULL for the original baseline.
#' @param prefix An earlier path retained across a neutral promotion.
#' @return A standalone market or a counterfactual path.
#' @export
market_at <- function(path, i) {
    i <- .history_index(path, i)
    diagnostics <- .history_diagnostics(path, i)
    market <- restore_market(diagnostics$fit, if (i) path@results[[i]])
    if (i && methods::is(market, "AntitrustFit") && !is.null(diagnostics$solver))
        market@diagnostics$solver <- diagnostics$solver
    market
}

#' @rdname market_at
#' @export
branch_path <- function(path, from) {
    i <- .history_index(path, from)
    d <- .history_diagnostics(path, i)
    # For constant-cost Logit every solved model already holds the vector
    # relative to the original cost anchor. Never carry the discarded tip.
    if (methods::is(d$fit, "AntitrustFit"))
        d$cumulative_costs <- if (i) path@results[[i]]@mcDelta
    path@steps <- path@steps[seq_len(i)]
    path@results <- path@results[seq_len(i)]
    path@diagnostics <- d
    path
}
