#' @title Equilibrium margins and markdowns
#' @name Margins-Methods
#' @docType methods
#' @aliases calcMargins calcMargins,ANY-method calcMargins,AIDS-method calcMargins,Bertrand-method calcMargins,LogitCournot-method calcMargins,LogitCap-method calcMargins,Auction2ndLogit-method calcMargins,Auction2ndLogitNests-method calcMargins,Cournot-method calcMargins,BargainingLogit-method calcMargins,Bargaining2ndLogit-method calcMargins,Auction2ndBLP-method calcMargins,BargainingBLP-method
#'
#' @description Evaluate the conduct-specific margin or markdown at a
#'   model's baseline or counterfactual state.
#' @param object An \code{AntitrustFit} for the baseline market, or a
#'   model result for the selected pre- or post-merger state.
#' @param pre Use the state immediately before the selected step (TRUE, the default)
#'   or its outcome (FALSE).
#' @param level TRUE returns margins in money per unit; FALSE scales by
#'   price. Defaults to FALSE in ordinary price/quantity games, capacity
#'   auctions, and second-score CES, and TRUE in second-score Logit and
#'   BLP auction methods. Set it explicitly when comparing models.
#' @param exAnte In applicable auction methods, FALSE requests the expected
#'   margin conditional on winning and TRUE requests the method's
#'   probability-weighted result. Defaults to TRUE in \code{Auction2ndCap}
#'   and FALSE in differentiated second-score auctions.
#' @return Margins by product or, for general Cournot, by plant and product.
#'
#' @details For ordinary output markets, a level margin is price less
#'   marginal cost, and the proportional margin divides by price. For input
#'   markets the level markdown has the opposite sign convention
#'   (marginal value less the payment rate). With signed or zero rates,
#'   request level margins. Some methods use effective costs under revenue
#'   retention; see \code{\link{calcMC}}. Calibration can imply margins
#'   different from the observed moments. Compare like units when checking
#'   the fit.
#'   For \code{LogitCap}, binding products use supplied margins in the
#'   calibration baseline. Counterfactual margins use stored prices and
#'   effective costs for all active products, including when a solved outcome
#'   becomes the baseline for the next step. In those states, proportional
#'   margins at a zero price and margins for inactive products are missing.
#' @seealso Compare observed and fitted margins under \dQuote{Calibration fit and diversion} in \code{vignette("Workflow", package = "antitrust")}.
#' \code{\link{calcMC}}, \code{\link{calcDiagnostics}},
#'   \code{\link{calcProducerSurplus}}
#' @details Pass an \code{\linkS4class{AntitrustFit}} to evaluate the
#'   baseline with the underlying model's usual options. For post-merger
#'   outcomes, use the model returned by \code{\link{simulate}}.
#' @include CostMethods.R
#' @keywords methods
NULL

setGeneric(
  name = "calcMargins",
  def = function(object, ...) {
    .check_state_selector(...names())
    standardGeneric("calcMargins")
  }
)

# Solve for revenue times proportional margins, using retention-adjusted
# ownership. CES calibration and price evaluation use the same FOCs.
.bertrand_revenue_margins <- function(elasticity, owner, revenue, outSign) {
  system <- t(elasticity) * owner
  rhs <- revenue * diag(owner)
  weighted <- try(solve(system, rhs), silent = TRUE)
  if (inherits(weighted, "try-error")) {
    weighted <- MASS::ginv(system) %*% rhs
  }
  outSign * as.vector(weighted) / revenue
}

## compute margins
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "Bertrand",
  definition = function(object, pre = TRUE, level = FALSE) {
    output <- ifelse(object@output, -1, 1)

    nprods <- length(object@shares)

    if (pre) {
      subset <- if (methods::is(object, "LogitNests") || methods::is(object, "CES") ||
                    class(object)[1L] %in% .combination_classes)
        attr(object, "antitrust_subset_pre", exact = TRUE)
      if (is.null(subset)) subset <- rep(TRUE, nprods)
      prices <- object@pricePre[subset]
      owner <- object@ownerPre[subset, subset, drop = FALSE]
    } else {
      subset <- object@subset
      prices <- object@pricePost[subset]
      owner <- object@ownerPost[subset, subset, drop = FALSE]
    }


    ## The i-th pricing FOC divides physical profit by its own retention.
    ## Retention belongs on product j's revenue term, not in ownership.
    retention <- getRetention(object, pre)[subset]
    owner <- .retention_owner_bertrand(owner, retention)

    ## Revenue elasticities are singular at a zero rate or zero aggregate
    ## revenue. Physical share FOCs remain regular throughout the input domain.
    ## By inheritance, so subclasses take the same branch as their parent.
    ## CES extends Logit but calls this method for its own (revenue) FOCs.
    if (level && methods::is(object, "Logit") && !methods::is(object, "CES") &&
        !isTRUE(object@output)) {
      shares <- calcShares(object, pre, revenue = FALSE)[subset]
      ## Closed form whenever the shares are plain Logit's (Logit and
      ## subclasses that inherit calcShares,Logit, such as LogitALM).
      logit_shares <- identical(
        methods::selectMethod("calcShares", class(object))@defined[[1L]], "Logit")
      if (logit_shares) {
        derivative <- object@slopes$alpha *
          (diag(shares, length(shares)) - tcrossprod(shares))
      } else if (methods::is(object, "LogitBLP")) {
        derivative <- elast(object, pre, partial = TRUE)[
          subset, subset, drop = FALSE]
      } else {
        derivative <- numDeriv::jacobian(function(active_prices) {
          changed <- object
          if (pre) {
            changed@pricePre[subset] <- active_prices
          } else {
            changed@pricePost[subset] <- active_prices
          }
          as.numeric(calcShares(changed, pre,
                                revenue = FALSE)[subset])
        }, as.numeric(prices))
      }
      margins <- try(as.vector(solve(t(derivative) * owner, shares * diag(owner))),
                     silent = TRUE)
      if (inherits(margins, "try-error")) {
        margins <- as.vector(MASS::ginv(t(derivative) * owner) %*% (shares * diag(owner)))
      }
      result <- rep(NA_real_, nprods)
      result[subset] <- margins
      names(result) <- object@labels
      return(result)
    }

    revenue <- calcShares(object, pre, revenue = TRUE)[subset]
    elast <- elast(object, pre)[subset, subset, drop = FALSE]

    margins <- .bertrand_revenue_margins(elast, owner, revenue, output)


    if (level) {
      margins <- margins * prices
    }

    result <- rep(NA, nprods)
    result[subset] <- as.vector(margins)
    names(result) <- object@labels

    return(result)
  }
)

## compute CES margins
## CES elast() now correctly negates elasticities for input markets,
## so no output override is needed — the parent Bertrand method works as-is.
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "CES",
  definition = function(object, pre = TRUE, level = FALSE) {
    callNextMethod(object, pre = pre, level = level)
  }
)


## compute margins
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "LogitCournot",
  definition = function(object, pre = TRUE, level = FALSE) {
    output <- ifelse(object@output, -1, 1)
    alpha <- object@slopes$alpha
    idx <- object@normIndex
    nprods <- length(object@shares)

    if (pre) {
      subset <- rep(TRUE, nprods)
      prices <- object@pricePre
      owner <- object@ownerPre
    } else {
      subset <- object@subset
      prices <- object@pricePost[subset]
      owner <- object@ownerPost[subset, subset]
    }

    shares <- calcShares(object, pre = pre, revenue = FALSE)

    if (is.na(idx)) {
      idxShare <- 1 - sum(shares, na.rm = TRUE)
    } else {
      idxShare <- shares[idx]
    }

    shares <- shares[subset]

    retention <- getRetention(object, pre)[subset]
    sharesFirm <- as.numeric(.retention_owner_bertrand(owner, retention) %*% shares)


    margins <- output * (1 + sharesFirm / idxShare) / alpha

    if (!level) {
      margins <- margins / prices
    }

    result <- rep(NA, nprods)
    result[subset] <- as.vector(margins)
    names(result) <- object@labels

    return(result)
  }
)


## compute CESCournot margins
.ces_cournot_coefficient <- function(gamma, inside) {
  denom <- gamma * (inside + gamma * (1 - inside))
  if (denom == 0) denom <- 1e-10
  (gamma - 1) / denom
}

#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "CESCournot",
  definition = function(object, pre = TRUE, level = FALSE) {
    gamma <- object@slopes$gamma
    nprods <- length(object@shares)

    if (pre) {
      subset <- rep(TRUE, nprods)
      prices <- object@pricePre
      owner <- object@ownerPre
    } else {
      subset <- object@subset
      prices <- object@pricePost[subset]
      owner <- object@ownerPost[subset, subset]
    }

    shares_r <- calcShares(object, pre = pre, revenue = TRUE)
    shares_r <- shares_r[subset]

    # The inverse quantity Jacobian depends on current expenditure
    # shares. The outside-to-inside ratio in slopes is a baseline value.
    inside <- sum(shares_r)

    retention <- getRetention(object, pre)[subset]
    firmShares <- as.numeric(.retention_owner_bertrand(owner, retention) %*% shares_r)

    ## CES Cournot Lerner index (positive for both output and input markets):
    ## For output: margin = (p - mc) / p
    ## For input:  margin = (MRP - w) / w
    outSign <- ifelse(object@output, 1, -1)
    coefficient <- .ces_cournot_coefficient(gamma, inside)
    margins <- outSign * (1 / gamma + coefficient * firmShares)

    if (level) {
      margins <- margins * prices
    }

    result <- rep(NA, nprods)
    result[subset] <- as.vector(margins)
    names(result) <- object@labels

    return(result)
  }
)


## compute margins
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "Bargaining2ndLogit",
  definition = function(object, pre = TRUE, exAnte = FALSE, level = TRUE) {
    if (pre) {
      barg <- object@bargpowerPre
    } else {
      barg <- object@bargpowerPost
    }

    (1 - barg) * callNextMethod()
  }
)

#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "Bargaining2ndCES",
  definition = function(object, pre = TRUE, exAnte = FALSE, level = FALSE) {
    if (pre) {
      barg <- object@bargpowerPre
    } else {
      barg <- object@bargpowerPost
    }

    (1 - barg) * callNextMethod()
  }
)

#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "BargainingCES",
  definition = function(object, pre = TRUE, level = FALSE) {
    if (pre) {
      barg <- object@bargpowerPre
    } else {
      barg <- object@bargpowerPost
    }

    (1 - barg) * callNextMethod(object, pre = pre, level = level)
  }
)

## compute margins
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "BargainingLogit",
  definition = function(object, pre = TRUE, level = FALSE) {
    output <- ifelse(object@output, -1, 1)

    alpha <- object@slopes$alpha

    nprods <- length(object@shares)

    if (pre) {
      subset <- rep(TRUE, nprods)
      prices <- object@pricePre
      owner <- object@ownerPre
      barg <- object@bargpowerPre
    } else {
      subset <- object@subset
      prices <- object@pricePost
      owner <- object@ownerPost
      barg <- object@bargpowerPost
    }


    barg <- barg / (1 - barg) # relative bargaining

    shares <- calcShares(object, pre, revenue = FALSE)

    ## An excluded product's degenerate FOC term is not merely irrelevant --
    ## it is undefined (0 * NaN poisons matrix multiplication even against a
    ## zero coefficient), so exited products must be dropped from every
    ## vector/matrix entering the linear algebra below, exactly as the base
    ## Bertrand calcMargins method does, and only re-expanded to NA
    ## afterward.
    owner <- owner[subset, subset]
    barg <- barg[subset]
    shares <- shares[subset]
    prices <- prices[subset]
    owner <- .retention_owner_bargaining_logit(
      owner, getRetention(object, pre)[subset])

    div <- shares / (1 - shares)


    # diag(owner) <- -1*diag(owner)

    margins <- -owner * shares
    diag(margins) <- diag(owner) + diag(margins)
    margins <- solve(t(margins))

    margins <- as.vector(margins %*% ((log(1 - shares) * diag(owner)) / (-1 * output * alpha * (barg * div -
      log(1 - shares)))))

    if (!level) {
      margins <- margins / prices
    }

    result <- rep(NA_real_, nprods)
    result[subset] <- margins
    names(result) <- object@labels

    return(result)
  }
)


#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "Auction2ndCap",
  definition = function(object, pre = TRUE, exAnte = TRUE, level = FALSE) {
    result <- calcProducerSurplus(object, pre = pre, exAnte = exAnte)

    if (!level) result <- result / calcPrices(object, pre = pre, exAnte = exAnte)

    return(result)
  }
)

## compute margins
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "Cournot",
  definition = function(object, pre = TRUE, level = FALSE) {
    output <- object@output

    if (pre) {
      prices <- object@pricePre
    } else {
      prices <- object@pricePost
    }

    mc <- calcMC(object, pre = pre)
    prices <- matrix(prices, ncol = length(prices), nrow = length(mc), byrow = TRUE)


    if (output) {
      margin <- prices - mc
    } else {
      margin <- mc - prices
    }
    if (!level) {
      margin <- margin / prices
    }

    dimnames(margin) <- object@labels
    return(margin)
  }
)


#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "AIDS",
  definition = function(object, pre = TRUE, level = FALSE) {
    priceDelta <- object@priceDelta
    ratio <- attr(object, "antitrust_aids_cost_ratio", exact = TRUE)
    if (!is.null(ratio)) {
      shock <- if (pre) .cost_state(object)$preCumulative else object@mcDelta
      ratio <- ratio * (1 + shock)
      if (!pre) ratio <- ratio * getRetention(object, TRUE) /
          (getRetention(object, FALSE) * (1 + priceDelta))
      margin <- 1 - ratio
      if (level) margin <- margin * (if (pre) object@pricePre else object@pricePost)
      return(stats::setNames(margin, object@labels))
    }
    ownerPre <- object@ownerPre
    shares <- calcShares(object, TRUE)

    elastPre <- t(elast(object, TRUE))

    ownerPre <- .retention_owner_bertrand(ownerPre, getRetention(object, TRUE))
    elastInv <- try(solve(elastPre * ownerPre), silent = TRUE)
    if (any(class(elastInv) == "try-error")) {
      elastInv <- MASS::ginv(elastPre * ownerPre)
    }

    marginPre <- -1 * as.vector(elastInv %*% (shares * diag(ownerPre))) / shares

    if (pre) {
      names(marginPre) <- object@labels

      if (level) {
        marginPre <- marginPre * object@pricePre
      }
      return(marginPre)
    } else {
      retention_ratio <- getRetention(object, TRUE) / getRetention(object, FALSE)
      marginPost <- 1 - ((1 + object@mcDelta) * retention_ratio *
                         (1 - marginPre) / (priceDelta + 1))
      names(marginPost) <- object@labels
      if (level) {
        marginPost <- marginPost * object@pricePost
      }
      return(marginPost)
    }
  }
)

## compute margins
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "LogitCap",
  definition = function(object, pre = TRUE, level = FALSE) {
    previous <- attr(object, "antitrust_subset_pre", exact = TRUE)
    if (!pre || !is.null(previous)) {
      # Capacity constraints change the pricing FOCs, including those of
      # slack products with a constrained sibling. Use the realized markup
      # against effective cost throughout the solved portfolio.
      active <- if (pre) previous else object@subset
      prices <- (if (pre) object@pricePre else object@pricePost)[active]
      costs <- (if (pre) object@mcPre else object@mcPost)[active]
      margin <- if (object@output) prices - costs else costs - prices
      if (!level) margin <- margin / ifelse(prices == 0, NA_real_, prices)
      result <- rep(NA_real_, length(active))
      result[active] <- margin
      return(result)
    }

    # A binding baseline capacity does not identify its product's margin.
    margins <- object@margins
    capacities <- object@capacitiesPre
    prices <- object@pricePre
    owner <- object@ownerPre
    quantities <- calcQuantities(object, pre = pre)
    constrained <- abs(capacities - quantities) < 1e-5
    level_override <- NULL

    if (any(!constrained)) {
      unconstrained <- !constrained
      owner <- owner[unconstrained, unconstrained]
      owner <- .retention_owner_bertrand(owner,
          getRetention(object, pre)[unconstrained])
      if (level && !isTRUE(object@output) &&
          any(prices[unconstrained] == 0)) {
        share <- calcShares(object, pre,
                            revenue = FALSE)[unconstrained]
        derivative <- object@mktSize * object@slopes$alpha *
          (diag(share, length(share)) - tcrossprod(share))
        level_override <- try(as.vector(solve(t(derivative) * owner,
                                               quantities[unconstrained])),
                              silent = TRUE)
        if (inherits(level_override, "try-error")) {
          level_override <- as.vector(MASS::ginv(t(derivative) * owner) %*%
                                        quantities[unconstrained])
        }
      } else {
        revenue <- calcShares(object, pre,
                              revenue = TRUE)[unconstrained]
        elast <- elast(object, pre)
        elast <- elast[unconstrained, unconstrained]
        outSign <- ifelse(object@output, -1, 1)
        margins[unconstrained] <- .bertrand_revenue_margins(elast, owner, revenue, outSign)
      }
    }


    names(margins) <- object@labels

    if (level) {
      margins <- margins * prices
      if (!is.null(level_override)) {
        margins[unconstrained] <- level_override
      }
    }
    return(as.vector(margins))
  }
)


## compute margins
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "Auction2ndLogit",
  definition = function(object, pre = TRUE, exAnte = FALSE, level = TRUE) {
    output <- ifelse(object@output, 1, -1)

    nprods <- length(object@shares)


    margins <- rep(NA, nprods)

    if (pre) {
      owner <- object@ownerPre
      subset <- attr(object, "antitrust_subset_pre", exact = TRUE)
      if (is.null(subset)) subset <- rep(TRUE, nprods)
      prices <- object@pricePre
    } else {
      subset <- object@subset
      owner <- object@ownerPost
      prices <- object@pricePost
    }

    owner <- owner[subset, subset, drop = FALSE]
    alpha <- object@slopes$alpha
    shares <- calcShares(object, pre = pre, revenue = FALSE)
    shares <- shares[subset]
    .require_uniform_auction_retention(object, pre, subset)
    firmShares <- drop(owner %*% shares)
    # Avoid cancellation for tiny bids. Preserve the arithmetic used by
    # numerical calibration gradients elsewhere, including linked auctions.
    logLoss <- log(1 - firmShares)
    small <- is.finite(firmShares) & firmShares < sqrt(.Machine$double.eps)
    logLoss[small] <- log1p(-firmShares[small])
    margins[subset] <- output * logLoss / (alpha * firmShares)

    if (exAnte) {
      margins[subset] <- margins[subset] * shares
    }
    if (!level) {
      margins <- margins / prices
    }
    names(margins) <- object@labels

    return(as.vector(margins))
  }
)


## compute Auction2ndCES margins
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "Auction2ndCES",
  definition = function(object, pre = TRUE, exAnte = FALSE, level = FALSE) {
    gamma <- object@slopes$gamma
    nprods <- length(object@shares)
    output <- ifelse(object@output, 1, -1)

    margins <- rep(NA, nprods)

    if (pre) {
      owner <- object@ownerPre
      subset <- rep(TRUE, nprods)
      prices <- object@pricePre
    } else {
      subset <- object@subset
      owner <- object@ownerPost
      prices <- object@pricePost
    }

    owner <- owner[subset, subset]
    shares_r <- calcShares(object, pre = pre, revenue = TRUE)
    shares_r <- shares_r[subset]
    .require_uniform_auction_retention(object, pre, subset)
    firmShares <- drop(owner %*% shares_r)

    ## CES 2nd-score auction margin (proportional):
    ## ln(p/c) = ln(1 - r_F) / (1 - gamma)
    ## => mc/p = exp(-ln(1-r_F) / (1-gamma))
    ## => L = 1 - mc/p = 1 - exp(ln(1-r_F) / (gamma-1))
    ##      = 1 - (1 - r_F)^(1/(gamma-1))
    margins[subset] <- output * (1 - (1 - firmShares)^(1 / (gamma - 1)))

    if (exAnte) {
      margins[subset] <- margins[subset] * shares_r
    }
    if (level) {
      margins <- margins * prices
    }
    names(margins) <- object@labels

    return(as.vector(margins))
  }
)


# A portfolio is the set of competing bids removed when its best offer
# wins. Only a partition of the bids identifies such sets.
.nested_bid_partition <- function(owner) {
  .ownership_matches_ids(owner, max.col(owner, ties.method = "first"))
}

# Expected score gap conditional on the winning nest, in units of
# 1/abs(alpha). Rivals' scores must all lie below the winner by y, while
# the firm's other scores need only lose. Differentiating the joint GEV
# distribution at these two thresholds gives the survival probability
# below. Within a nest all the firm's bids have the same conditional gap.
.nested_bid_gap <- function(mass, rival, sigma) {
  # With no rival in a nest its maximum acts like one flat bid. Simplify
  # before integrating to avoid 0 times infinity in the right tail.
  sigma[rival == 0] <- 1
  other <- max(0, 1 - sum(mass))
  vapply(seq_along(mass), function(i) {
    # y = sigma[i] * t^2 resolves both the winning nest's scale and
    # rapid changes near zero when other nests are much narrower.
    integrand <- function(t) {
      z <- t^2
      h <- exp(-outer(sigma[i] * z, 1 / sigma))
      B <- sweep(sweep(h, 2, 1 - rival, "*"), 2, rival, "+")
      denominator <- other + drop(sweep(B, 2, sigma, "^") %*% mass)
      logNumerator <- if (sigma[i] == 1) -z else -z + (sigma[i] - 1) * log(B[, i])
      2 * t * exp(logNumerator) / denominator
    }
    sigma[i] * stats::integrate(integrand, 0, Inf, rel.tol = 1e-10)$value
  }, numeric(1))
}

# Use identical conditional moments for parameter recovery and payments.
.nested_bid_markup <- function(shares, nests, owner, sigma) {
  if (!length(shares)) return(numeric())
  if (any(!is.finite(shares) | shares <= 0))
    stop("Cannot condition a nested auction payment on an active bid with zero or nonfinite win probability. Check nest scales and cost shocks.", call. = FALSE)
  g <- as.integer(nests)
  same <- outer(g, g, "==")
  mass <- as.vector(tapply(shares, nests, sum))[g]
  within <- drop((owner * same) %*% (shares / mass))
  logRival <- log1p(-pmin(1, within))
  partition <- .nested_bid_partition(owner)
  if (partition) {
    # Sum surviving shares directly near complete control of a nest.
    rival <- drop(((1 - owner) * same) %*% shares) / mass
    large <- within > .5
    logRival[large] <- log(rival[large])
  }
  # Portfolio average is exact for one nest or flat Logit. Retain the
  # historical weighted approximation for non-partition ownership.
  loss <- -expm1(sigma[g] * logRival)
  lost <- drop(owner %*% (loss * mass / rowSums(owner * same)))
  markup <- -log1p(-lost) / drop(owner %*% shares)
  if (!partition || all(sigma == 1)) return(markup)

  cross <- rowSums(owner * !same) > 0
  for (ii in split(which(cross), max.col(owner, ties.method = "first")[cross])) {
    first <- ii[!duplicated(g[ii])]
    if (all(rival[first] == 0 | sigma[g[first]] == 1)) next
    gap <- .nested_bid_gap(mass[first], rival[first], sigma[g[first]])
    markup[ii] <- gap[match(g[ii], g[first])]
  }
  markup
}

#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "Auction2ndLogitNests",
  definition = function(object, pre = TRUE, exAnte = FALSE, level = TRUE) {
    output <- ifelse(object@output, 1, -1)
    nprods <- length(object@shares)


    if (pre) {
      owner <- object@ownerPre
      subset <- attr(object, "antitrust_subset_pre", exact = TRUE)
      if (is.null(subset)) subset <- rep(TRUE, nprods)
      prices <- object@pricePre
    } else {
      owner <- object@ownerPost
      subset <- object@subset
      prices <- object@pricePost
    }


    nests <- droplevels(object@nests[subset])
    owner <- owner[subset, subset, drop = FALSE]
    sigma <- object@slopes$sigma[levels(nests)]
    shares <- calcShares(object, pre = pre, revenue = FALSE)[subset]
    .require_uniform_auction_retention(object, pre, subset)
    margins <- rep(NA_real_, nprods)
    margins[subset] <- -output * .nested_bid_markup(shares, nests, owner, sigma) /
      object@slopes$alpha

    if (exAnte) {
      margins[subset] <- margins[subset] * shares
    }
    if (!level) {
      margins <- margins / prices
    }
    names(margins) <- object@labels

    return(as.vector(margins))
  }
)
#' @rdname Margins-Methods
#' @export
setMethod(
  f = "calcMargins",
  signature = "CournotBLP",
  definition = function(object, pre = TRUE, level = FALSE) {
    output <- ifelse(object@output, -1, 1)

    if (pre) {
      nprods <- length(object@shares)
      subset <- rep(TRUE, nprods)
      prices <- object@pricePre
      owner <- object@ownerPre
    } else {
      subset <- object@subset
      nprods <- sum(subset)
      prices <- object@pricePost[subset]
      owner <- object@ownerPost[subset, subset]
    }

    shares <- calcShares(object, pre = pre, revenue = FALSE)[subset]


    J <- elast(object, pre = pre, partial = TRUE)[subset, subset]

    # Invert Jacobian to get dP/dq (scaled by N)
    # dP/dq = (1/N) * J^-1
    # We need (dP/dq)' * q = (1/N) * (J^-1)' * (N * s) = (J^-1)' * s

    J_inv <- try(solve(J), silent = TRUE)
    if (inherits(J_inv, "try-error")) {
      J_inv <- MASS::ginv(J)
    }

    # Apply ownership: P - MC = - (Omega .* (dP/dq)') * q
    # Margins = - (Omega * t(J_inv)) %*% s


    # Note: owner matrix is 1s and 0s (or shares). Element-wise multiplication applies the mask.
    retention <- getRetention(object, pre)[subset]
    weighted_owner <- .retention_owner_bertrand(owner, retention)
    margins <- output * as.vector((weighted_owner * t(J_inv)) %*% shares)

    if (!level) {
      margins <- margins / prices
    }


    result <- rep(NA, length(object@shares))
    result[subset] <- as.vector(margins)
    names(result) <- object@labels

    return(result)
  }
)
