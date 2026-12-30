#' Beer prices and multiproduct ownership
#'
#' This hypothetical merger combines Budweiser (Bud) and Old Style.
#' The data come from Dominick's supermarkets in the Chicago area.
#' Miller already sells both regular and light beer. The
#' example asks how each brewer sets prices when customers who switch
#' brands may still buy from the same brewer.
#'
#' Use \code{shares} for Logit and \code{revenueShares} for CES. Each set
#' of shares sums to one, leaving no outside share. Rounding can cause
#' small differences between the reported revenue shares and those
#' calculated from prices and unit shares. The model treats each of the two
#' residual categories as a separate firm.
#'
#' Under Logit, about 18 percent of the sales Bud loses from a small price
#' increase divert to Old Style, compared with about 8 percent in the other
#' direction. Common ownership lets Bud retain more of those lost sales.
#' The model predicts price increases of 6.61 percent for Bud and 3.17
#' percent for Old Style. The single price coefficient fits Bud's margin
#' about 5 percentage points below the supplied value and Miller Lite's
#' about 6 points above it.
#'
#' This hypothetical acquisition has no agency decision or decision date.
#' The \href{https://oligopod.github.io/trade/articles/Reference.html}{trade tariff example}
#' uses the same beer data to study a different policy.
#'
#' @format A data frame with 6 rows and 7 columns.
#' \describe{
#'   \item{\code{product}}{Brand or residual category.}
#'   \item{\code{ownerPre}}{Firm before the hypothetical transaction.}
#'   \item{\code{prices}}{Price in dollars per ounce.}
#'   \item{\code{shares}}{Fraction of units sold.}
#'   \item{\code{revenueShares}}{Fraction of sales revenue.}
#'   \item{\code{margins}}{Proportional margin, (price minus marginal cost) divided by price.}
#'   \item{\code{ownerPost}}{Firm after Bud acquires Old Style.}
#' }
#' @source \insertCite{Epstein2004b;textual}{antitrust}, pp. 80--81 (prices, shares and
#' model-derived margins), as transcribed in the
#' \pkg{antitrust} Logit and CES examples. See \code{data-raw/markets.R} for transcription provenance.
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{diversion}}, \code{\link{ces}}
#' @examples
#' fit <- with(beer, antitrust::calibrate("logit", "bertrand", prices = prices,
#'   shares = shares, margins = margins, ownerPre = ownerPre, labels = product))
#' d <- diversion(fit)
#' round(100 * c(budToOldStyle = d["BUD", "OLD STYLE"],
#'               oldStyleToBud = d["OLD STYLE", "BUD"]), 2)
#' result <- simulate(fit, counterfactual(ownership = beer$ownerPost))
#' data.frame(brand = beer$product,
#'            suppliedMarginPct = round(100 * beer$margins, 2),
#'            fittedMarginPct = round(100 * calcMargins(fit), 2),
#'            priceChangePct = round(100 * calcPriceDelta(result), 2),
#'            row.names = NULL)
"beer"

#' Bazaarvoice and PowerReviews procurement
#'
#' Bazaarvoice acquired PowerReviews in 2012. Both offered platforms that
#' retailers used to collect and display customer ratings and reviews. The
#' example asks how much more a retailer might pay for a contract after the
#' two platforms come under common ownership.
#'
#' Bidders 2 and 3 represent Bazaarvoice and PowerReviews. The shares
#' identify bidder 4 with other vendors (3 percent) and bidder 1 with an
#' in-house build. Miller's rounded shares sum to 99 percent. The example
#' uses the residual 29 percent for an in-house build, compared with 28
#' percent in the article. The second-score Logit model uses win frequencies
#' and Bazaarvoice's dollar margin to infer the other bidders' margins.
#' Bazaarvoice's cost is the only available proxy and its utility sets the
#' normalization. The Bertrand example uses proportional margins.
#'
#' In the auction model, common ownership raises payments conditional on
#' winning by about $16,541 for Bazaarvoice and $20,851 for PowerReviews.
#' Win probabilities stay fixed. The increase for Bazaarvoice is 10.74
#' percent of its original payment, well below the illustrative 42 percent
#' in Miller (2014, p. 206).
#'
#' With the rounded Panhans and Taragin inputs, Bertrand prices rise by
#' about $20,587 for Bazaarvoice and $29,314 for PowerReviews. Their setup
#' combines in-house builds and other vendors and uses a 34 percent margin
#' for Bazaarvoice, so the comparison changes both conduct and inputs.
#' In each model a fitted markup exceeds the baseline payment for an
#' alternative, implying a negative marginal cost and triggering a warning.
#' In the Bertrand example, the combined alternative costs about -$9,017
#' and its predicted price rises 24.15 percent. That cost calls the price
#' prediction into question.
#'
#' The Bertrand example solves in thousands of dollars for numerical
#' stability. Its final check compares each predicted dollar markup with
#' the markup implied by its owner's total share under Logit pricing.
#' The largest difference is less than one cent.
#'
#' In the Bazaarvoice case, a federal court found the completed acquisition
#' unlawful on January 8, 2014. Its December 2, 2014 final judgment required
#' divestiture.
#' \href{https://www.justice.gov/atr/case/us-v-bazaarvoice-inc}{DOJ case}.
#'
#' @format A data frame with 4 rows and 6 columns.
#' \describe{
#'   \item{\code{product}}{Bidder label.}
#'   \item{\code{ownerPre}}{Independent supplier identifier.}
#'   \item{\code{ownerPost}}{Supplier identifier under common ownership of Bazaarvoice and PowerReviews.}
#'   \item{\code{prices}}{Average payment in dollars conditional on winning.}
#'   \item{\code{costs}}{Marginal cost in dollars, \code{NA} where unknown.}
#'   \item{\code{shares}}{Fraction of contracts won.}
#' }
#' @source \insertCite{miller2014;textual}{antitrust},
#' \href{https://www.nathanhmiller.org/scoringauction.pdf#page=6}{p. 206},
#' reports the alternatives, rounded shares and Bazaarvoice's payment and
#' cost proxy. Other payments come from the earlier second-score Logit
#' example (\href{https://github.com/oligopod/antitrust/blob/master/data-raw/markets.R}{inputs}). The share-weighted payment for
#' bidders 1 and 4 rounds to the combined 37,183 dollars in the comparison.
#' The comparison is from \insertCite{panhans2022;textual}{antitrust},
#' Section 5, Table 1. For the published study see \insertCite{panhans2023;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{auction2nd.logit}}, \code{\link{calibrate}}
#' @examples
#' bidders <- c("In-house build", "Bazaarvoice", "PowerReviews", "Other vendors")
#' auction_fit <- with(procurement, antitrust::calibrate("logit", "auction2nd",
#'   prices = prices, shares = shares, margins = prices - costs,
#'   ownerPre = ownerPre, labels = bidders, normIndex = 2))
#' result <- simulate(auction_fit, counterfactual(ownership = procurement$ownerPost))
#' data.frame(bidder = bidders, costProxyDollars = procurement$costs,
#'            fittedCostDollars = round(calcMC(auction_fit)),
#'            paymentChangeIfWonDollars = round(calcPriceDelta(result, levels = TRUE)),
#'            changePct = round(100 * calcPriceDelta(result, levels = TRUE) / procurement$prices, 2),
#'            row.names = NULL)
#'
#' # Panhans and Taragin (2022), Table 1. Use the reported rounded values.
#' p <- c(154, 84.08, 37.183)  # Thousands of dollars
#' alternatives <- c("Bazaarvoice", "PowerReviews", "Self/Other")
#' b <- antitrust::calibrate("logit", "bertrand", prices = p, shares = c(.40, .28, .32),
#'   margins = c(.34, NA, NA), ownerPre = 1:3, labels = alternatives)
#' owner <- c(1, 1, 3)
#' merged <- simulate(b, counterfactual(ownership = owner))
#' change <- calcPriceDelta(merged)
#' cost <- calcMC(merged, pre = FALSE)
#' data.frame(alternative = alternatives, fittedCostDollars = round(1000 * cost),
#'            priceChangeDollars = round(1000 * p * change),
#'            priceChangePct = round(100 * change, 2), row.names = NULL)
#'
#' # Dollar discrepancies in the postmerger Bertrand pricing equations.
#' postShare <- calcShares(merged, pre = FALSE)
#' ownerShare <- stats::ave(postShare, owner, FUN = sum)
#' markup <- p * (1 + change) - cost
#' implied <- -1 / (coef(b)$alpha * (1 - ownerShare))
#' c(maxMarkupGapDollars = signif(1000 * max(abs(markup - implied)), 3))
"procurement"

#' Philadelphia National Bank deposit market
#'
#' What if Philadelphia National Bank (PNB) and Girard Trust Corn Exchange
#' Bank merged and replaced their two deposit accounts with one? The
#' answer depends on the quality of the new account. Quality here means
#' everything depositors value apart from the interest rate, such as
#' convenient branch locations.
#'
#' The model uses 1960 data to compare three merger scenarios with
#' the outcome if the banks remain independent.
#' \itemize{
#'   \item Two accounts. The merged bank keeps both accounts and sets
#'   a rate for each. Depositors lose $2.816 million a year.
#'   \item One account at PNB's quality. Depositors lose the Girard
#'   option. Even though the new rate exceeds both rates in the
#'   two-account scenario, annual losses rise to $11.858 million.
#'   \item One account with improved quality. At any given rate, the
#'   new account attracts as much in deposits as both original accounts
#'   together would at that rate, holding rival rates fixed. Annual
#'   losses fall to $2.404 million.
#' }
#'
#' Both single-account scenarios use the higher of the two banks'
#' estimated marginal values of deposits. The model predicts a rate of
#' 0.377 percent at PNB's quality and 0.258 percent with improved quality.
#' The data cannot tell us which quality assumption is more realistic.
#' The \href{https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/pnb.md}{independent check}
#' also varies the outside share.
#'
#' The extract lists 39 institutions by deposits, each with a distinct
#' top holder (the highest entity in its ownership chain).
#' The Supreme Court opinion describes 42 commercial banks headquartered
#' in the four-county Philadelphia area. The \code{acquirer} and
#' \code{target} attributes identify the merging banks' original top holders.
#' The \code{insideSize} attribute gives the extract's total deposits in dollars.
#'
#' The Bertrand Logit example assumes a 46.362 percent outside share and
#' fits one deposit-rate coefficient to all 39 accounting markdown ratios.
#' A markdown is the marginal value of deposits to the bank less the rate
#' paid to depositors, in rate points. The antitrustBayes guide uses an
#' illustrative 1.5 percent outside share and a supplied rate coefficient.
#'
#' The Supreme Court ruled against the proposed merger on June 17, 1963. The
#' Court applied a structural presumption based on a combined share of at
#' least 30 percent and a significant increase in concentration. The district
#' court entered final judgment on July 16, 1963.
#' \href{https://www.justice.gov/atr/legacy-antitrust-judgment-the-philadelphia-national-bank-et-al}{DOJ case},
#' \href{https://tile.loc.gov/storage-services/service/ll/usrep/usrep374/usrep374321/usrep374321.pdf}{Supreme Court opinion}.
#'
#' @format A data frame with 39 rows and 6 columns.
#' \describe{
#'   \item{\code{bank}}{Bank name.}
#'   \item{\code{ownerPre}}{Premerger top-holder RSSD ID, the Federal Reserve's
#'     unique institution identifier, stored as text.}
#'   \item{\code{ownerPost}}{Postmerger holder ID under the proposed acquisition.}
#'   \item{\code{prices}}{Annual deposit interest divided by total deposits, in percentage points.}
#'   \item{\code{quantities}}{Total deposits in millions of dollars.}
#'   \item{\code{margins}}{Accounting measure of the markdown divided by the
#'     deposit rate. This ratio can exceed one.}
#' }
#' @source \insertCite{conduct;textual}{antitrust}, Philadelphia banking application.
#' For a public application see the
#' \href{https://oligopod.github.io/antitrustBayes/articles/pnb-merger.html}{antitrustBayes PNB guide}.
#' The \href{https://github.com/oligopod/antitrust/blob/master/data-raw/pnb.R}{extraction script} records the data revision.
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{calcMargins}}, \code{\link{calcPriceDelta}}
#' @examples
#' s0 <- .46362
#' banks <- with(pnb, antitrust::calibrate("logit", "bertrand", prices = prices,
#'   shares = (1 - s0) * quantities / sum(quantities), margins = margins,
#'   ownerPre = ownerPre, labels = bank, output = FALSE,
#'   insideSize = attr(pnb, "insideSize")))
#' deal <- simulate(banks, counterfactual(ownership = pnb$ownerPost))
#' parties <- pnb$ownerPre %in% c(attr(pnb, "acquirer"), attr(pnb, "target"))
#' data.frame(bank = pnb$bank[parties], accountingRatio = round(pnb$margins[parties], 2),
#'   fittedRatio = round(calcMargins(banks, level = FALSE)[parties], 2),
#'   rateChangeBp = round(100 * calcPriceDelta(deal, levels = TRUE)[parties], 2),
#'   retainedRatePct = round(calcPrices(deal, pre = FALSE)[parties], 3),
#'   row.names = NULL)
#'
#' # The default uses the higher fitted quality, here PNB's.
#' pnbQuality <- simulate(banks, counterfactual(ownership = pnb$ownerPost, combine = TRUE))
#' # Raise quality enough to preserve combined demand at a common rate.
#' intercepts <- coef(banks)$meanval[parties]
#' combinedQuality <- log(sum(exp(intercepts)))
#' improved <- simulate(banks, counterfactual(ownership = pnb$ownerPost,
#'   combine = list(meanval = combinedQuality)))
#' oneRate <- function(fit) {
#'   rates <- calcPrices(fit, pre = FALSE)
#'   unname(rates[setdiff(names(rates), pnb$bank)])
#' }
#' # Convert rate points to fractions and dollars to millions.
#' data.frame(scenario = c("Two accounts", "One account, PNB quality",
#'                         "One account, improved quality"),
#'   singleRatePct = round(c(NA, oneRate(pnbQuality), oneRate(improved)), 3),
#'   annualLossMillionUSD = round(c(CV(deal), CV(pnbQuality), CV(improved)) / 1e8, 3))
"pnb"
