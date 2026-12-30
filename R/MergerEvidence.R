#' InBev and Anheuser-Busch in Buffalo-Rochester
#'
#' How would beer prices change if InBev retained Labatt USA when it bought
#' Anheuser-Busch? \insertCite{romeo2012;textual}{antitrust} simulated this merger with mixed Logit
#' demand. The example fits a simple Logit model to the reported brands
#' and compares the predicted price changes.
#' The DOJ announced the Labatt USA divestiture on November 14, 2008.
#' The \href{https://www.justice.gov/atr/case-document/file/499376/dl}{final judgment}
#' was filed on August 11, 2009.
#'
#' @details
#' The example keeps Miller and Coors separate, as in Table 5. The 23 published brands account for 29.57 percent of the
#' market in the combined Buffalo-Rochester grocery scanner data. The
#' denominator includes the outside option, so these shares cannot be
#' compared directly with within-beer shares for either city alone.
#' The example treats these shares as quantity shares. It adds the
#' 8.37 percent omitted from the table to the paper's 62.06 percent outside
#' share. This fixes the outside alternative and excludes strategic reactions
#' from unlisted products.
#'
#' Table 5 reports the Bertrand simulation with mixed Logit demand
#' estimated using product-level constraints. Its proportional margins
#' are inputs to the example.
#' Under simple Logit with Bertrand pricing and a price coefficient of -1,
#' a firm with total share S sets a common absolute markup of 1/(1 - S).
#' Dividing by each brand's proportional margin gives its implied price
#' index. This normalization determines the units of the index. The implied
#' relative prices depend on the Logit restriction. No dollar prices are
#' observed here. Changing the common scale leaves percentage effects intact.
#'
#' With marginal costs held fixed, the two Labatt brands have the largest
#' price increases among the merging brands in both simulations. The simple
#' Logit example predicts increases of 5.34 and 4.64 percent for Labatt's and
#' Labatt's Light, compared with 3.48 and 3.46 percent in the paper. The paper
#' uses 163 products and richer substitution patterns, so both substitution
#' and product coverage can contribute to the gap. Only the paper's
#' premerger shares and margins enter the fit.
#'
#' @format A data frame with 23 rows and 7 columns. \code{brand} names the beer.
#' \code{ownerPre} and \code{ownerPost} identify its brewer before and after
#' the proposed combination without divestiture. \code{shares} and
#' \code{margins} are pre-merger fractions. \code{prices} are implied
#' pre-merger price indices. \code{paperChange} is the proportional price change
#' reported in Table 5 of \insertCite{romeo2012;textual}{antitrust}.
#' @source \insertCite{romeo2012;textual}{antitrust}, \href{https://www.econstor.eu/bitstream/10419/202394/1/eag-dp201201.pdf#page=33}{Tables 3 and 5 (especially page 30)}, supplied the inputs and benchmark.
#' For the published article see \insertCite{romeo2016;textual}{antitrust}.
#' \href{https://www.justice.gov/archive/atr/public/press_releases/2008/239430.pdf}{DOJ remedy}.
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{beer}}
#' @examples
#' d <- inBev
#' fit <- with(d, antitrust::calibrate("logit", "bertrand", prices = prices,
#'   shares = shares, margins = margins, ownerPre = ownerPre, labels = brand))
#' result <- simulate(fit, counterfactual(ownership = d$ownerPost))
#' changes <- data.frame(brand = d$brand,
#'                       simpleLogitChangePct = round(100 * calcPriceDelta(result), 2),
#'                       paperChangePct = round(100 * d$paperChange, 2))
#' changes[d$ownerPost == "InBev", ]
"inBev"

#' Arch Coal, North Rochelle and the sale of Buckskin
#'
#' The example simulates Arch's acquisition of Triton's North Rochelle mine
#' alongside the transfer of Buckskin to Kiewit.
#' How does the price response depend on whether utilities can switch into
#' or out of buying Powder River Basin coal?
#'
#' @details
#' The example treats the 11 active Southern Powder River Basin mines as
#' suppliers of one homogeneous product. It excludes idle Coal Creek and
#' uses January 2004 loadout capacities as fixed limits on annual shipments.
#' Each firm chooses production at all its mines together. The model uses
#' linear inverse demand and marginal costs proportional to mine output.
#' It abstracts from differences in heat content, transport and contracts.
#'
#' \insertCite{gerking2000;textual}{antitrust} estimate utility demand for delivered Powder River
#' Basin coal using 1983-98 data. They report an elasticity of -0.33 for
#' purchases by existing customers and -2.23 when including the decision
#' whether to buy from the basin. The attribute name \code{includingEntry}
#' refers to utilities starting to buy basin coal. The mines are the
#' same in both scenarios.
#' Both estimates cover a broader area and an earlier period than the mine
#' data. The reported -2.23 differs from the calculation using the printed
#' semi-elasticities. See the
#' \href{https://github.com/oligopod/antitrust/blob/master/data-raw/merger-evidence.R}{source note}.
#'
#' The model sets the initial delivered price to 100 and includes delivery
#' in marginal cost. With no capacity constraint binding initially, each
#' firm's proportional margin equals its output share divided by the
#' absolute demand elasticity. At -0.33, Peabody's implied margin is
#' 91 percent, leaving less than 9 of the 100 price units for marginal
#' production and delivery costs. At -2.23 its margin is 13.5 percent.
#' The predicted market price increases are 2.73 and 0.23 percent,
#' respectively. The larger increase relies on the demand estimate that
#' leaves Peabody little room for production and delivery costs.
#'
#' The model measures how each firm changes its output independently under
#' Cournot competition. The FTC argued that the transaction would make it
#' easier for competing firms to coordinate production cuts. A federal
#' court denied the FTC's request for a preliminary injunction in August
#' 2004. The parties received the ruling on August 13 and the public opinion
#' was filed on August 16. The FTC
#' \href{https://www.ftc.gov/sites/default/files/documents/cases/2005/06/050613ltrarchcoal.pdf}{closed its investigation}
#' on June 13, 2005.
#'
#' @format A data frame with 11 rows and 5 columns. \code{mine} identifies the mine.
#' \code{ownerPre} and \code{ownerPost} identify its owners before and after
#' both transfers. \code{quantities} gives 2003 production in millions of
#' tons. \code{capacity} is annual loadout capacity in millions of tons.
#' The \code{elasticities} attribute gives the two delivered demand estimates.
#' @source \insertCite{degraba2009;textual}{antitrust}, Table 3-1.
#' \insertCite{gerking2000;textual}{antitrust},
#' \href{https://wyofile.com/wp-content/uploads/2011/04/Gerking.StateReport.pdf#page=231}{section 7.3.b, pages 201-203}.
#' \href{https://appliedantitrust.com/14_merger_litigation/cases_ftc/arch_coal/ddc/arch_coal_ddc_pi_order8_16_2004.pdf}{District court opinion}.
#' @references \insertAllCited{}
#' @seealso \code{\link{cournot}}, \code{\link{canola}}
#' @examples
#' # Compare the same ownership changes under two demand assumptions.
#' coalEffects <- function(e) {
#'   result <- with(archCoal, antitrust::cournot(100, matrix(quantities),
#'     ownerPre = ownerPre, ownerPost = ownerPost, capacitiesPre = capacity,
#'     mktElast = e))
#'   peabody <- archCoal$ownerPre == "Peabody"
#'   # All of Peabody's mines have the same premerger proportional margin.
#'   margin <- as.numeric(calcMargins(result, pre = TRUE))[peabody][1]
#'   c(demandElasticity = e, peabodyMarginPct = 100 * margin,
#'     marketPriceChangePct = 100 * as.numeric(calcPriceDelta(result)))
#' }
#' round(do.call(rbind, lapply(attr(archCoal, "elasticities"), coalEffects)), 2)
"archCoal"
