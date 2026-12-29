# At log denominator L (outside utility normalized to zero), write
# z = S/(1-S). The portfolio FOC implies log(S) + z = log(type) - L - 1.
# Newton in log(z) stays positive, including for nearly absent rivals.
.ag_logit_odds <- function(b) {
    y <- b
    pos <- b > 0
    y[pos] <- log1p(b[pos])
    for (i in seq_len(15L)) {
        z <- exp(y)
        delta <- ((y - b) + z - log1p(z)) / (z + 1/(1+z))
        if (max(abs(delta)) < 2e-14) return(z)
        y <- y - delta
    }
    stop("Aggregate Logit share inversion did not converge.")
}

# Each column describes one independent firm's portfolio. Counts give
# the multiplicity of that portfolio, never the number of products it owns.
.ag_logit_market <- function(log_type, counts) {
    if (any(!is.finite(log_type))) stop("Non-finite Logit type.")
    nr <- nrow(counts)
    b <- matrix(log_type - 1, nr, length(log_type), byrow = TRUE)
    b[counts == 0] <- -Inf
    top <- pmax(0, apply(b, 1L, max))
    total <- rowSums(counts * exp(b - top))
    upper <- top + log(exp(-top) + total)
    upper[top == 0] <- log1p(total[top == 0])
    b[counts == 0] <- 0
    lower <- numeric(nr)
    L <- upper
    # Safeguarded Newton on outside share plus inside shares minus one.
    for (step in seq_len(100L)) {
        z <- .ag_logit_odds(b - L)
        z[counts == 0] <- 0
        if (any(1 + z == z))
            stop("Aggregate Logit odds exceed available numerical precision.")
        S <- z / (1 + z)
        excess <- rowSums(counts * S) + expm1(-L)
        slope <- exp(-L) + rowSums(counts * S / (1 + z + z*z))
        tol <- 2e-13 + 2 * .Machine$double.eps * abs(L)
        done <- abs(excess) <= pmin(1e-11, tol * slope)
        if (all(done)) return(list(z = z, share = S, logSum = L))
        lower[excess > 0] <- L[excess > 0]
        upper[excess <= 0] <- L[excess <= 0]
        candidate <- L + excess / slope
        bisect <- !is.finite(candidate) | candidate <= lower | candidate >= upper
        candidate[bisect] <- (lower[bisect] + upper[bisect])/2
        if (any(!done & candidate == L))
            stop("Aggregate Logit market clearing lost precision.")
        L[!done] <- candidate[!done]
    }
    stop("Aggregate Logit market clearing did not converge.")
}

#' Flat Logit Bertrand equilibrium for multiple market configurations
#'
#' @description Solve a set of markets sharing the same product primitives.
#' Each owner represents one portfolio. Copies of the same portfolio compete
#' independently. The outside option is always available.
#' @param meanval Finite product mean utilities before adding the price term.
#' @param mc Finite marginal costs for output markets or values of funds
#' for input markets, in product order.
#' @param owner Character or numeric portfolio ID for each product.
#' @param alpha Signed nonzero coefficient on price. Positive for inputs
#' such as deposit rates, negative for outputs.
#' @param counts Optional nonnegative integer-valued matrix with one row
#' per state and one column named for each owner. Defaults to one of each.
#' @param marketSize Positive total potential quantity including the outside good.
#' @param priceOutside Fixed price of the outside good with zero mean utility.
#' @details With a common slope and full ownership, each product of a firm
#' has the same absolute spread. Each market clears in a scalar log
#' denominator. Product vectors are positional. If mc or owner is named
#' its names must match those of meanval and are aligned before use.
#' Marginal costs are constant. There are no capacity or price constraints.
#' @return A list of state-by-owner matrices share, profit and spread per
#' independent firm, state-by-product matrices price and productShare per
#' copy, and vectors outside, logSum and surplus. Absent portfolios have
#' zero shares and profits and missing prices and spreads. Profit excludes
#' fixed costs. Surplus is marketSize times logSum divided by the absolute
#' price coefficient, relative to the outside option alone.
#' @references \insertRef{Nocke2018}{antitrust}
#' @examples
#' counts <- rbind(before = c(A = 0, B = 2), after = c(A = 1, B = 2))
#' logitAggregate(c(1, 2, 1), c(.03, .04, .03), c("A", "A", "B"),
#'                alpha = 100, counts = counts, marketSize = 1000)$profit
#' @export
logitAggregate <- function(meanval, mc, owner, alpha, counts = NULL,
                           marketSize = 1, priceOutside = 0) {
    numeric_vector <- function(x, n) is.numeric(x) && is.null(dim(x)) &&
        length(x) == n && all(is.finite(x))
    ids <- function(x) !is.null(x) && !anyNA(x) && all(nzchar(trimws(x))) &&
        !anyDuplicated(x)
    k <- length(meanval)
    if (!k || !numeric_vector(meanval, k) || !numeric_vector(mc, k) ||
        !numeric_vector(alpha, 1L) || alpha == 0 ||
        !numeric_vector(marketSize, 1L) || marketSize <= 0 ||
        !numeric_vector(priceOutside, 1L))
        stop("Check product primitives, alpha, marketSize and priceOutside.")
    if (!(is.character(owner) || numeric_vector(owner, k)) ||
        length(owner) != k || !is.null(dim(owner)) || anyNA(owner) ||
        any(!nzchar(trimws(owner)))) stop("Invalid owner IDs.")
    products <- names(meanval)
    if (!is.null(products) && !ids(products)) stop("Invalid product IDs.")
    align <- function(x) {
        if (is.null(names(x))) return(x)
        if (!ids(names(x)) || !setequal(products, names(x)))
            stop("Named inputs must match the product IDs of meanval.")
        x[products]
    }
    mc <- align(mc)
    n_ids <- length(unique(owner))
    owner <- as.character(align(owner))
    if (length(unique(owner)) != n_ids)
        stop("Numeric owner IDs become ambiguous as labels. Use character IDs.")
    firms <- unique(owner)
    if (is.null(counts))
        counts <- matrix(1, 1, length(firms), dimnames = list(NULL, firms))
    if (!is.matrix(counts) || !is.numeric(counts) || !nrow(counts) ||
        !ids(colnames(counts)) || !setequal(colnames(counts), firms) ||
        (!is.null(rownames(counts)) && !ids(rownames(counts))) ||
        any(!is.finite(counts)) || any(counts < 0 | counts != floor(counts)))
        stop("Supply nonnegative integer counts keyed by owner.")
    counts <- counts[, firms, drop = FALSE]
    group <- match(owner, firms)
    u <- meanval + alpha * (mc - priceOutside)
    if (any(!is.finite(u))) stop("Non-finite Logit utility.")
    log_type <- vapply(split(u, factor(group, levels = seq_along(firms))),
        function(v) max(v) + log(sum(exp(v - max(v)))), numeric(1))
    sol <- .ag_logit_market(log_type, counts)
    spread <- (1 + sol$z)/abs(alpha)
    spread[counts == 0] <- NA_real_
    price <- matrix(mc, nrow(counts), k, byrow = TRUE) -
        sign(alpha) * spread[, group, drop = FALSE]
    product <- sweep(sol$share[, group, drop = FALSE], 2L,
                     exp(u - log_type[group]), "*")
    dimnames(price) <- dimnames(product) <- list(rownames(counts), products)
    profit <- marketSize * sol$z / abs(alpha)
    surplus <- marketSize * sol$logSum / abs(alpha)
    if (any(!is.finite(profit)) || any(!is.finite(surplus)) ||
        any(!is.finite(price[counts[, group, drop = FALSE] > 0])))
        stop("Non-finite aggregate Logit result.")
    dimnames(spread) <- dimnames(profit) <- dimnames(sol$share) <- dimnames(counts)
    names(sol$logSum) <- names(surplus) <- rownames(counts)
    list(price = price, spread = spread, share = sol$share, productShare = product,
         profit = profit, outside = exp(-sol$logSum), logSum = sol$logSum,
         surplus = surplus)
}
