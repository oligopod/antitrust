#' Evaluate a final market inside a simultaneous production network
#'
#' Obtain demand, demand derivatives and objective weights at a candidate
#' strategy profile. The network solves for strategies and accounts for
#' profits across markets.
#'
#' @param spec A \code{\link{model_spec}} or a specification from a loaded extension.
#' @param ... Arguments for extension methods. The built-in method takes none.
#' @return A list with character selectors \code{demand} and \code{supply},
#'   and two functions \code{evaluate} and \code{weights} described below.
#' @details
#' The standard specifications supported here are Bertrand with flat or
#' nested Logit or CES, and Cournot or second-score auction with flat Logit.
#' The latter two expose direct demand. The network handles quantity clearing
#' or auction payments, respectively.
#'
#' \code{evaluate(price, delta, alpha, size, outside = TRUE, nest = NULL, sigma = NULL)}
#' takes active products in market order. It returns \code{q} (physical final
#' demand), \code{dq} (entry i,j is the derivative of quantity i with respect
#' to price j) and a scalar \code{surplus}. Supply one nest label and one
#' common within-nest parameter per product for nested demand.
#'
#' Logit uses utility \code{delta - alpha * price} with positive price
#' sensitivity (the negative of standalone alpha), market population
#' \code{size}, optional outside utility zero and nest scales in (0, 1].
#' Surplus is the inclusive value times population divided by sensitivity.
#'
#' CES uses \code{delta = log(meanval)}, \code{alpha = gamma} greater than
#' one, total expenditure \code{size}, optional outside price one and
#' within-nest elasticities at least gamma. Surplus is minus expenditure
#' times the log price index. For a constant budget, compensation required
#' after a price change is \code{size * expm1((before - after) / size)}
#' using the two surplus values.
#'
#' \code{weights(owner, id)} takes owner labels and product IDs in the same
#' order and returns a numeric square matrix. Row i weights each local
#' product's profit in the objective for choice i. The default weights
#' select products with the same owner. For simultaneous coordination,
#' weights must describe a symmetric binary partition preserving common
#' ownership within the market. Choices in a coordinated block maximize
#' combined profits of the represented owners across the network, holding
#' other strategies fixed. Nonmember choices retain their own objectives.
#' Ownership itself stays separate from these conduct weights.
#' @examples
#' market <- network_model(model_spec("ces", "bertrand"))
#' market$evaluate(c(2, 3), log(c(1, 2)), alpha = 3, size = 100)
#' market$weights(c("A", "A", "B"), c("a", "b", "c"))
#' @export
network_model <- function(spec, ...) UseMethod("network_model")

#' @export
network_model.default <- function(spec, ...) {
    stop("Unsupported network model. Supply a specification and load its package.")
}

#' @export
network_model.antitrust_model_spec <- function(spec, ...) {
    if (...length()) stop("Unexpected network model arguments")
    .validate_model_spec(spec, "spec")
    if (!spec$id %in% c("logit::bertrand", "logit_nests::bertrand",
                        "logit::cournot", "logit::auction2nd",
                        "ces::bertrand", "ces_nests::bertrand"))
        stop("Unsupported network model: ", spec$id)
    list(demand = spec$demand, supply = spec$conduct,
         evaluate = .network_evaluator(spec$demand),
         weights = .network_weights)
}

.network_weights <- function(owner, id) {
    if (!is.atomic(owner) || !is.atomic(id) || !is.null(dim(owner)) ||
        !is.null(dim(id)) || length(owner) != length(id) || anyNA(owner) || anyNA(id) ||
        anyDuplicated(id) || any(!nzchar(as.character(id))))
        stop("Supply one owner per unique product ID")
    outer(as.character(owner), as.character(owner), "==") * 1
}

.network_evaluator <- function(demand) {
    nested <- demand %in% c("logit_nests", "ces_nests")
    ces <- demand %in% c("ces", "ces_nests")
    function(price, delta, alpha, size, outside = TRUE, nest = NULL, sigma = NULL) {
        n <- length(price)
        if (!is.numeric(price) || !is.numeric(delta) || length(delta) != n ||
            !is.null(dim(price)) || !is.null(dim(delta)) ||
            !is.numeric(alpha) || length(alpha) != 1L ||
            !is.numeric(size) || length(size) != 1L ||
            any(!is.finite(c(price, delta, alpha, size))) ||
            size <= 0 || alpha <= 0 || !is.logical(outside) ||
            length(outside) != 1L || is.na(outside))
            stop("Supply finite aligned prices and valuations, positive alpha and size, and logical outside")
        if (ces && (alpha <= 1 || any(price <= 0)))
            stop("CES requires positive prices and gamma greater than one")
        if (!n) {
            if (!outside) stop("Empty market without an outside option")
            return(list(q = numeric(), dq = matrix(0, 0, 0), surplus = 0))
        }
        if (nested) {
            if (!is.atomic(nest) || !is.null(dim(nest)) || !is.null(dim(sigma)) ||
                length(nest) != n || anyNA(nest) || !is.numeric(sigma) ||
                length(sigma) != n || any(!is.finite(sigma)) ||
                (if (ces) any(sigma < alpha) else any(sigma <= 0 | sigma > 1)))
                stop("Supply valid nest labels and sigma per product")
            labels <- unique(nest)
            group <- match(nest, labels)
            first <- match(labels, nest)
            if (any(sigma != sigma[first][group]))
                stop("Inconsistent sigma within nest")
        } else if (!is.null(nest) || !is.null(sigma)) {
            stop("Only nested demand accepts nest and sigma")
        }

        # For CES the within-nest log mass is log(meanval) + (1-sigma) log p.
        # Center each nest separately before aggregating inclusive values.
        scale <- if (ces) alpha - 1 else alpha
        if (nested) {
            lambda <- if (ces) scale / (sigma - 1) else sigma
            u <- if (ces) lambda * delta - scale * log(price) else delta - alpha * price
            peak <- vapply(split(u, group), max, numeric(1), USE.NAMES = FALSE)
            weight <- exp((u - peak[group]) / lambda)
            mass <- rowsum(weight, group, reorder = FALSE)[, 1L]
            within <- weight / mass[group]
            inclusive <- peak + lambda[first] * log(mass)
        } else {
            inclusive <- if (ces) delta - scale * log(price) else delta - alpha * price
        }
        if (outside) inclusive <- c(inclusive, 0)
        w <- exp(inclusive - max(inclusive))
        value <- max(inclusive) + log1p(sum(w[-which.max(inclusive)]))
        s <- w / sum(w)
        s <- if (nested) within * s[group] else s[seq_len(n)]
        # Quantity rows, price columns. For CES the share derivative is
        # with respect to log prices. Converting spending into quantities
        # contributes one additional own-price term.
        slopes <- matrix(s, n, n, byrow = TRUE)
        if (nested) {
            correction <- outer(group, group, "==") *
                matrix(within * (1 / lambda - 1), n, n, byrow = TRUE)
            slopes <- slopes + correction
            # Avoid cancellation of large reciprocal terms in singleton nests.
            diag(slopes) <- (s - 1) + (within - 1) * (1 / lambda - 1)
        } else {
            slopes <- slopes - diag(n)
        }
        q <- size * s
        if (ces) {
            q <- q / price
            dq <- sweep(q * (scale * slopes - diag(n)), 2L, price, "/")
        } else {
            dq <- alpha * q * slopes
        }
        # Grouped sums carry nest labels, which can repeat across products.
        names(q) <- names(price)
        list(q = q, dq = dq, surplus = size * value / scale)
    }
}
