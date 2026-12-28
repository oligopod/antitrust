#' Pennzoil and Quaker State merger
#'
#' Pennzoil acquired Quaker State in 1998, combining two leading US motor
#' oil brands. The data cover conventional motor oil for passenger cars.
#' The study compares changes in the two brands' retail prices with changes
#' in store-brand prices.
#'
#' Table 1 labels the shares as volume shares, while the text describes
#' them as revenue shares. The example follows the table and multiplies
#' each share by its price before normalizing. To follow the text instead,
#' use the reported shares directly as expenditure shares.
#'
#' The example fits a proportionally calibrated Almost Ideal Demand
#' System (PCAIDS) using one brand's estimated own-price elasticity at a
#' time. Both fits assume a market elasticity of -1 and treat store brands
#' as one competitor. The first column gives the paper's retrospective
#' difference-in-differences estimates. The other two give the example's
#' predictions. All three measure log price changes relative to store
#' brands, multiplied by 100.
#'
#' Using Pennzoil's elasticity (-1.81) predicts a 15.3 log point increase
#' for Quaker State. Using Quaker State's own elasticity (-3.44) lowers
#' that prediction to 8.6, closer to the retrospective estimate of 7.65.
#' Changing this one input changes substitution across all brands.
#'
#' The transaction closed on December 30, 1998. The cited filing gives the
#' closing date. No separate public FTC or DOJ decision was identified.
#' \href{https://www.sec.gov/Archives/edgar/data/1068044/000091205702025114/a2082628zdefm14a.txt}{SEC filing}.
#'
#' @format A data frame with 7 rows. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{prices} are dollars per quart and \code{shares} are Table 1 shares.
#' \code{ownElasticity} is the estimated own-price elasticity.
#' \code{effect} is the estimated log price effect relative to private label
#' (missing for that control). The \code{elasticities} attribute gives the
#' OLS AIDS matrix with quantity brands in rows and price brands in columns.
#' @source \insertCite{weinberg2008;textual}{antitrust}, Tables 1 and 2 and Appendix A, Table 1, supplied the inputs.
#' For the published study see \insertCite{weinberg2013;textual}{antitrust}.
#' \url{https://www.ftc.gov/sites/default/files/documents/public_events/first-annual-microeconomics-conference/mweinberg.pdf}
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{pcaids}}
#' @examples
#' d <- motorOil
#' w <- with(d, prices * shares)
#' relativeChange <- function(brand) {
#'   i <- match(brand, d$product)
#'   fit <- with(d, antitrust::calibrate("pcaids", "bertrand", prices = prices,
#'     shares = w / sum(w), ownerPre = ownerPre, labels = product,
#'     knownElast = ownElasticity[i], knownElastIndex = i, mktElast = -1))
#'   result <- simulate(fit, counterfactual(ownership = d$ownerPost))
#'   change <- log1p(calcPriceDelta(result))
#'   100 * (change - change[d$product == "Private"])
#' }
#' cbind(estimate = 100 * d$effect, usePennzoil = relativeChange("Pennzoil"),
#'       useQuaker = relativeChange("Quaker"))
"motorOil"

#' Log Cabin and Mrs. Butterworth merger
#'
#' In 1997, Aurora Foods, which owned Mrs. Butterworth, bought Log Cabin
#' from Kraft. The deal combined two of the three leading US pancake syrup
#' brands. Shoppers could still choose Aunt Jemima, regional brands or
#' store brands.
#'
#' Table 1 labels the shares as volume shares, while the text describes
#' them as revenue shares. The example follows the table and multiplies
#' each share by its price before normalizing. To follow the text instead,
#' use the reported shares directly as expenditure shares.
#'
#' The example fits a proportionally calibrated Almost Ideal Demand
#' System (PCAIDS) using one brand's estimated own-price elasticity at a
#' time. Both fits assume a market elasticity of -1 and treat store brands
#' as one competitor. The first column gives the paper's retrospective
#' difference-in-differences estimates. The other two give the example's
#' predictions. All three measure log price changes relative to store
#' brands, multiplied by 100.
#'
#' With Log Cabin's elasticity, the model predicts increases of 11.7 log
#' points for Log Cabin and 12.6 for Mrs. Butterworth. The retrospective
#' estimates are 1.4 and -2.1. Switching to Mrs. Butterworth's elasticity
#' reduces both predictions but leaves a large gap. The comparison alone
#' cannot tell us whether the model misstates substitution or misses
#' other changes, such as cost savings.
#'
#' The label \code{MrsButterworth} groups both brands under Aurora
#' Foods after the acquisition.
#'
#' Aurora acquired the business in July 1997. The cited filing gives the
#' acquisition month. No separate public FTC or DOJ decision was identified.
#' \href{https://www.sec.gov/Archives/edgar/data/1060024/0000950131-01-000261.txt}{SEC filing}.
#'
#' @format A data frame with 5 rows. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{prices} are dollars per pint and \code{shares} are Table 1 shares.
#' \code{ownElasticity} is the estimated own-price elasticity.
#' \code{effect} is the estimated log price effect relative to private label
#' (missing for that control). The \code{elasticities} attribute gives the
#' OLS AIDS matrix with quantity brands in rows and price brands in columns.
#' @source \insertCite{weinberg2008;textual}{antitrust}, Tables 1 and 2 and Appendix A, Table 7, supplied the inputs.
#' For the published study see \insertCite{weinberg2013;textual}{antitrust}.
#' \url{https://www.ftc.gov/sites/default/files/documents/public_events/first-annual-microeconomics-conference/mweinberg.pdf}
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{pcaids}}
#' @examples
#' d <- pancakeSyrup
#' w <- with(d, prices * shares)
#' relativeChange <- function(brand) {
#'   i <- match(brand, d$product)
#'   fit <- with(d, antitrust::calibrate("pcaids", "bertrand", prices = prices,
#'     shares = w / sum(w), ownerPre = ownerPre, labels = product,
#'     knownElast = ownElasticity[i], knownElastIndex = i, mktElast = -1))
#'   result <- simulate(fit, counterfactual(ownership = d$ownerPost))
#'   change <- log1p(calcPriceDelta(result))
#'   100 * (change - change[d$product == "Private"])
#' }
#' cbind(estimate = 100 * d$effect, useLogCabin = relativeChange("LogCabin"),
#'       useMrsButterworth = relativeChange("MrsButterworth"))
"pancakeSyrup"

#' T-Mobile, Sprint and DISH entry
#'
#' T-Mobile and Sprint were two of four national US wireless carriers when
#' they merged in 2020. The settlement aimed to help DISH become a fourth
#' network operator. How much the merger affects prices depends on whether
#' DISH would have entered the market anyway.
#'
#' The \code{alm} variant starts with shares among the four carriers.
#' T-Mobile's accounting margin and a market elasticity of -0.3 suffice
#' to infer the Logit price coefficient and the share choosing the
#' outside option. The model uses the same price coefficient for every
#' carrier, so the other three margins provide a check on the fit.
#' For Verizon it implies a 39.2 percent margin, well below the 60.5
#' percent accounting proxy.
#'
#' DISH enters with Sprint's mean utility and marginal cost.
#' Both comparisons use the same postmerger prices. In the first
#' (\code{induced}), DISH enters only if the merger occurs. In the second
#' (\code{present}), DISH enters with or without the merger. The example
#' assumes no cost savings or divestitures and leaves the probability of
#' entry unspecified. In the 2021 paper, T-Mobile and Sprint prices rise
#' 3.1 and 4.4 percent with induced entry and 4.0 and 5.2 percent with
#' DISH already present. The authors' separate analysis of entry
#' incentives rules out induced entry under their calibration.
#'
#' On April 1, 2020, a federal court entered the DOJ settlement requiring
#' divestitures to DISH.
#' \href{https://www.justice.gov/atr/case/us-et-al-v-deutsche-telekom-ag-et-al}{DOJ case}.
#'
#' @format A four-row data frame. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{prices} are monthly revenue per user in dollars in 2016 Q4.
#' \code{connections} are reported market fractions at year-end 2016.
#' \code{shares} normalize these fractions over the four carriers.
#' \code{margins} are EBITDA per subscriber divided by price, an accounting proxy.
#' @source \insertCite{caradonna2021;textual}{antitrust}, Section 4 and Appendix D.2, supplied the FCC-based inputs.
#' The published article is \insertCite{caradonna2025;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{entrant}}
#' @examples
#' d <- mobileWireless
#' j <- match("TMobile", d$product)
#' k <- match("Sprint", d$product)
#' # T-Mobile's margin and the market elasticity identify the price slope and outside share.
#' fit <- with(d, antitrust::calibrate("logit", "bertrand", variant = "alm",
#'   prices = prices, shares = shares, ownerPre = ownerPre, labels = product,
#'   margins = ifelse(product == "TMobile", margins, NA_real_), mktElast = -0.3))
#' # Accounting and implied margins as percentages of price.
#' 100 * cbind(proxy = d$margins, fitted = calcMargins(fit))
#' dish <- entrant("DISH", meanval = coef(fit)$meanval[k], cost = calcMC(fit)[k])
#' entry <- simulate(fit, counterfactual(entry = dish))
#' both <- simulate(fit, counterfactual(ownership = c(Sprint = "TMobile"), entry = dish))
#' # Percentage price increases relative to each no-merger scenario.
#' after <- calcPrices(both, pre = FALSE)[c(j, k)]
#' 100 * cbind(induced = after / d$prices[c(j, k)] - 1,
#'   present = after / calcPrices(entry, pre = FALSE)[c(j, k)] - 1)
"mobileWireless"

#' AT&T and MCI long-distance services
#'
#' \insertCite{Werden1994;textual}{antitrust} studied a hypothetical merger of AT&T and MCI, then the
#' two largest US long-distance carriers. If MCI raised its rates, some
#' customers might switch to AT&T, Sprint or a smaller carrier. Under
#' common ownership, the merged firm would keep the customers who switched
#' to AT&T.
#'
#' Both calibrations use a market elasticity of -0.7 and margin data
#' to estimate the outside share and price sensitivity.
#' Using AT&T's margin alone predicts an MCI margin of 25.73 percent.
#' Fitting both rounded margins brings MCI's predicted price increase
#' from 26.19 to 26.11 percent, close to the published 26.12 percent.
#' The two input margins themselves come from a Logit model, so the
#' comparison checks internal consistency and provides no independent
#' evidence about costs.
#'
#' This hypothetical merger has no agency decision or decision date.
#'
#' @format A six-row data frame. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{prices} are dollars per unit, \code{quantities} are billions of units,
#' \code{shares} are normalized quantities and \code{margins} are proportional
#' margins, missing where unavailable.
#' @source The study is \insertCite{Werden1994;textual}{antitrust}. Market inputs come from Figure 2 of \insertCite{froeb2018;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}
#' @examples
#' d <- longDistance
#' fitCalls <- function(m) {
#'   antitrust::calibrate("logit", "bertrand", variant = "alm", prices = d$prices,
#'     shares = d$shares, ownerPre = d$ownerPre, labels = d$product,
#'     margins = m, mktElast = -0.7)
#' }
#' att <- fitCalls(ifelse(d$product == "ATT", d$margins, NA_real_))
#' both <- fitCalls(d$margins)
#' cbind(reference = d$margins, attOnly = calcMargins(att), both = calcMargins(both))
#'
#' # Percentage price increases for the two parties in the published simulation.
#' deal <- counterfactual(ownership = d$ownerPost)
#' parties <- match(c("ATT", "MCI"), d$product)
#' data.frame(carrier = d$product[parties], published = c(4.86, 26.12),
#'   attOnly = 100 * calcPriceDelta(simulate(att, deal))[parties],
#'   both = 100 * calcPriceDelta(simulate(both, deal))[parties])
"longDistance"

#' Bunge and Viterra canola crushing
#'
#' Bunge and Viterra competed to crush canola seed into oil and meal in
#' Western Canada. The study asks how much the merger would change the
#' crush margin, the amount processors earn per tonne, under two capacity
#' scenarios.
#'
#' The Cournot model treats the crush margin as the price. The baseline
#' margin of 80 dollars per tonne and the linear inverse demand intercept
#' of 300 imply a market elasticity of -80/220. The study compares 2023
#' capacity with planned capacity for 2025 and reports postmerger margins
#' of 83.44 and 88.07 dollars per tonne. Both Viterra and Louis Dreyfus
#' expand in the 2025 scenario. Actual output may differ.
#' The example assumes each firm's marginal cost rises linearly from
#' zero with its own output.
#'
#' Canada approved the acquisition subject to conditions on January 9, 2025
#' (Order in Council P.C. 2025-0002). Transport Canada announced the decision
#' on January 14, 2025.
#' \href{https://orders-in-council.canada.ca/attachment.php?attach=46591&lang=en}{Order in Council},
#' \href{https://www.canada.ca/en/transport-canada/news/2025/01/government-of-canada-announces-approval-of-bunge-global-sas-acquisition-of-viterra-limited.html}{Transport Canada}.
#'
#' @format A twelve-row data frame. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{scenario} identifies the capacity plan. \code{quantities} are 90 percent
#' of annual capacity in millions of tonnes. \code{prices} is the assumed
#' baseline crush margin and \code{demandIntercept} is the assumed choke
#' price, both in Canadian dollars per tonne and constant within a scenario.
#' @source \insertCite{gray2024;textual}{antitrust}, Sections 3.3--3.4 and Tables 7--8.
#' The preliminary assessment acknowledges research support from the
#' Agricultural Producers Association of Saskatchewan, Alberta Grains and
#' the Saskatchewan barley and wheat development commissions.
#' \url{https://apas.ca/pub/2024/Documents/2024/preliminary-assessment-bv-merger---usask---final-report-for-release.pdf}
#' @references \insertAllCited{}
#' @seealso \code{\link{cournot}}
#' @examples
#' sapply(split(canola, canola$scenario), function(d) {
#'   price <- unique(d$prices)
#'   intercept <- unique(d$demandIntercept)
#'   marketElasticity <- -price / (intercept - price)
#'   result <- with(d, cournot(price, matrix(quantities, ncol = 1),
#'     mktElast = marketElasticity, ownerPre = ownerPre, ownerPost = ownerPost))
#'   unname(calcPrices(result, pre = FALSE))
#' })
"canola"

#' United and Imperial refined sugar shipments
#'
#' US Sugar agreed to acquire Imperial Sugar, a rival supplier of refined
#' sugar. Because United Sugars marketed US Sugar's output, the example
#' combines United and Imperial in the bidding model. The choice of
#' geographic market affects how often they compete for the same orders.
#'
#' The example pools imports, rescales the rounded shipment shares to sum
#' to one and treats them as probabilities of winning a contract. A
#' reported zero may represent a small positive share. The shipment shares
#' come from the public trial exhibit. For illustration, the model assigns
#' every supplier a payment of 100 dollars and gives United a conditional
#' dollar markup of 10. The trial simulation also used state shares and
#' confidential margins, which would be needed to reproduce its estimates.
#'
#' Here \code{normIndex} sets United's mean value to zero. Its markup
#' conditional on winning sets the dollar scale. In the narrower market,
#' doubling that markup raises the predicted increase in United's winning
#' payment from 1.83 to 3.67 dollars. Doubling the common starting payment
#' alone leaves the dollar change unchanged.
#'
#' A federal court declined to block the acquisition on September 23, 2022. The
#' Third Circuit affirmed on July 13, 2023.
#' \href{https://www.justice.gov/atr/case/us-v-united-states-sugars-co-et-al}{DOJ case},
#' \href{https://www2.ca3.uscourts.gov/opinarch/222806p.pdf}{Appeals opinion}.
#'
#' @format A twelve-row data frame. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{narrow} gives 2021 shares by hundredweight in Georgia Plus
#' (AL, FL, GA, NC, SC, TN). \code{broad} covers the Southeast, adding
#' DC, DE, KY, MD, MS, VA and WV.
#' @source Dov Rothman (2022), United States v. United States Sugar Corporation,
#' trial exhibit, slide 7 (map) and slide 12 (Rothman Reply Report,
#' Tables 3 and 14). See also the district court's findings of fact,
#' paragraph 91. For the auction model see \insertCite{miller2014;textual}{antitrust}.
#' \url{https://www.justice.gov/atr/media/1259126/dl}
#' @references \insertAllCited{}
#' @seealso \code{\link{procurement}}
#' @examples
#' payment_changes <- function(shipments, markup = 10, payment = 100) {
#'   d <- refinedSugar[shipments > 0, ]
#'   shares <- shipments[shipments > 0]
#'   fit <- with(d, antitrust::calibrate("logit", "auction2nd",
#'     shares = shares / sum(shares), prices = rep(payment, nrow(d)),
#'     margins = ifelse(product == "United", markup, NA_real_),
#'     ownerPre = ownerPre, labels = product, normIndex = match("United", product)))
#'   merger <- simulate(fit, counterfactual(ownership = d$ownerPost))
#'   calcPriceDelta(merger, levels = TRUE)[match(c("United", "Imperial"), d$product)]
#' }
#' # Dollar change in the winning payment under each geographic definition.
#' data.frame(supplier = c("United", "Imperial"),
#'            narrow = payment_changes(refinedSugar$narrow),
#'            broad = payment_changes(refinedSugar$broad), row.names = NULL)
#' # Change one dollar assumption at a time in the narrower market.
#' cbind(base = payment_changes(refinedSugar$narrow),
#'       doubleMarkup = payment_changes(refinedSugar$narrow, markup = 20),
#'       doublePayment = payment_changes(refinedSugar$narrow, payment = 200))
"refinedSugar"

#' Post and TreeHouse private-label cereal concentration bounds
#'
#' Post proposed to buy TreeHouse Foods' private-label breakfast cereal
#' business. Retailers often choose one manufacturer for each store-brand
#' cereal. The FTC alleged that the deal would combine the two largest US
#' suppliers of private-label cereals.
#'
#' The FTC's public complaint withholds individual firms' shares but gives
#' lower bounds for the postmerger Herfindahl-Hirschman Index (HHI) and the
#' increase in HHI. The example tests two hypothetical sets of shares for
#' TreeHouse, Post, Gilster-Mary Lee and a fourth competitor, in that
#' order. Only the first set satisfies both bounds. The bounds alone cannot
#' identify the actual shares or the merger's price effects.
#'
#' Post and TreeHouse announced on January 13, 2020, that they had
#' abandoned the deal. The FTC dismissed its complaint on January 16, 2020.
#' \href{https://www.ftc.gov/legal-library/browse/cases-proceedings/191-0128-post-holdings-inc-matter}{FTC case}.
#'
#' @format A one-row data frame with strict lower bounds for the postmerger index
#' (\code{postHHI}) and the increase (\code{deltaHHI}), both in HHI points.
#' @source FTC (2019), Post Holdings and TreeHouse Foods, Docket 9388,
#' Administrative Complaint, paragraphs 26--28. See also \insertCite{sweeting2020;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{HHI}}
#' @examples
#' screen <- function(s) {
#'   post <- HHI(s, c(1, 1, 2, 3))
#'   with(cerealBounds, post > postHHI && post - HHI(s) > deltaHHI)
#' }
#' screen(c(.45, .30, .15, .10))
#' screen(c(.32, .28, .23, .17))
"cerealBounds"

#' Anthem and Cigna in national employer auctions
#'
#' Anthem and Cigna competed for contracts to provide health benefits to
#' large national employers. When the insurers rank first and second, the
#' runner-up limits the fee the winner can charge. Their proposed merger
#' would remove that constraint. The example uses bidding outcomes to
#' assess how closely the insurers competed.
#'
#' The nested Logit model groups Anthem and Cigna in one nest and combines
#' all other bidders into a single alternative. The example applies the
#' paper's surplus formula to compare the merged firm's expected profit
#' with the sum of the insurers' separate expected profits. The common
#' scale factor cancels in the percentage change. The predicted gain is
#' about 13 percent under flat Logit and 46 percent under nested Logit.
#' These percentages measure profit gains relative to premerger profit.
#' In this auction model employers lose the same dollar amount that the
#' insurers gain. Measuring a percentage fee increase would require the
#' employers' original fees.
#'
#' The example uses the paper's fitted \code{theta}. Under the runner-up
#' assumption, flat Logit matches the 18 percent figure for Cigna replacing
#' Anthem. Nested Logit matches the 61 percent figure for Anthem replacing
#' Cigna but implies 38 percent in the reverse direction. The
#' \href{https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/anthem.md}{independent check}
#' explains why one nest parameter cannot match both and examines the
#' direction of the conditioning event in footnote 5.
#' The package's \code{auction2nd.logit.nests()} constructor calibrates the
#' parameters from moments and treats \code{parmsStart} as optimizer
#' starting values. With only the Anthem and Cigna nest containing more than
#' one bidder, it still requires two observed margins. The data contain one
#' illustrative margin.
#'
#' A federal court blocked the merger on February 8, 2017. The D.C. Circuit
#' affirmed on April 28, 2017.
#' \href{https://www.justice.gov/atr/case/us-and-plaintiff-states-v-anthem-inc-and-cigna-corp}{DOJ case}.
#'
#' @format A three-row data frame. \code{product} identifies the bidder. \code{shares}
#' are rounded win probabilities. \code{dollarMargin} is the paper's illustrative
#' monthly dollar margin conditional on winning, missing for other bidders.
#' The attributes \code{theta} and \code{winAfterLoss} give the fitted dissimilarity
#' and reported conditional win frequencies. The latter are interpreted as
#' diversions under the paper's runner-up assumption.
#' @source \insertCite{auction2018;textual}{antitrust}, Section 3.3 and footnote 5.
#' @references \insertAllCited{}
#' @seealso \code{\link{auction2nd.logit.nests}}, \code{\link{procurement}}
#' @examples
#' s <- anthemCigna$shares[1:2] / sum(anthemCigna$shares)
#' total <- sum(s)
#' profitGain <- function(theta) {
#'   # Before the merger each insurer earns its own surplus. Afterward one owner earns the joint surplus.
#'   before <- -log1p(-total * (1 - (1 - s / total)^theta))
#'   after <- -log1p(-total)
#'   100 * (after / sum(before) - 1)
#' }
#' theta <- attr(anthemCigna, "theta")
#' c(flat = profitGain(1), nested = profitGain(theta))
#'
#' # Remove each winner in turn. Divide the other insurer's gain by the lost share.
#' replacement <- function(theta) {
#'   remaining <- total * (1 - s / total)^theta
#'   newShare <- remaining / (remaining + 1 - total)
#'   (newShare - rev(s)) / s
#' }
#' 100 * cbind(reported = attr(anthemCigna, "winAfterLoss"),
#'             flat = replacement(1), nested = replacement(theta))
"anthemCigna"

#' H&R Block and TaxACT in digital tax preparation
#'
#' H&R Block proposed to acquire TaxACT in 2010. Both competed with
#' Intuit's TurboTax to sell software to people preparing their own US tax
#' returns. The example compares price predictions based on market shares
#' with predictions based on how taxpayers switched between providers.
#'
#' Grouping the remaining firms into one category overstates the level of
#' the Herfindahl-Hirschman Index (HHI). Their contribution cancels when
#' computing the change in HHI, so the example can recover the increase
#' without separate shares for each firm. The expert simulated both sets of
#' price changes.
#'
#' A federal court blocked the acquisition on October 31, 2011. The court
#' released its public opinion on November 10, 2011.
#' \href{https://www.justice.gov/atr/case/us-v-hr-block-inc-et-al}{DOJ case}.
#'
#' @format A four-row data frame. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{shares} are fractions of digital do-it-yourself returns including the
#' residual. \code{proportional} and \code{switching} give predicted fractional
#' price changes under share-based and IRS switching diversion, respectively.
#' Unreported changes are missing.
#' @source \insertCite{majure2012;textual}{antitrust}. Shares and simulation results from United States v.
#' H&R Block, Inc., 833 F. Supp. 2d 36 (D.D.C. 2011),
#' Memorandum Opinion, background and Warren-Boulton simulation results,
#' pp. 51 and 76--78. \url{https://www.justice.gov/atr/case-document/file/498141/dl}
#' @references \insertAllCited{}
#' @seealso \code{\link{HHI}}
#' @examples
#' with(taxSoftware, HHI(shares, ownerPost) - HHI(shares, ownerPre))
#' with(subset(taxSoftware, !is.na(switching)),
#'      data.frame(product, share_based_pct = 100 * proportional,
#'                 switching_based_pct = 100 * switching,
#'                 gap_pp = 100 * (proportional - switching)))
"taxSoftware"

#' Evanston Northwestern and Highland Park hospitals
#'
#' In 2000, Evanston Northwestern Healthcare acquired Highland Park
#' Hospital on Chicago's North Shore. Before the merger, health insurers
#' could negotiate separately with Highland Park. The retrospective study
#' estimates how negotiated rates changed after the acquisition.
#'
#' The shares cover one proposed geographic market, the hospital system's
#' combined core service area. The \code{Evanston} row includes Evanston
#' and Glenbrook hospitals. Grouping downtown teaching hospitals and
#' other hospitals into categories affects the level of the concentration
#' index.
#'
#' The example reports the change in concentration alongside six named
#' retrospective price estimates for the hospital system. Shares alone
#' cannot identify negotiated prices or insurers' bargaining weights.
#'
#' The FTC found the acquisition unlawful on August 2, 2007. Its final order of
#' April 24, 2008 required separate negotiating teams for the hospitals.
#' \href{https://www.ftc.gov/legal-library/browse/cases-proceedings/0110234-evanston-northwestern-healthcare-corporation-enh-medical-group-inc}{FTC case}.
#'
#' @format An eight-row data frame. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{shares} are the 1999 shares reported by Evanston Northwestern.
#' The \code{priceEffects} attribute contains fractional price effects for all
#' patients relative to Chicago PMSA hospitals under six case-mix adjustments.
#' The table label \code{APDRGSOI} refers to All Patient Refined
#' Diagnosis Related Groups and severity of illness. DRG denotes a
#' diagnosis-related group. LOS adds an adjustment for length of stay.
#' @source FTC (2005), Evanston Northwestern Healthcare, Docket 9315, Initial Decision, finding 325.
#' The estimates come from \insertCite{haas2009;textual}{antitrust}, Table 4, first row. For the published study see \insertCite{haas2011;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{HHI}}
#' @examples
#' before <- with(evanston, HHI(shares, ownerPre))
#' after <- with(evanston, HHI(shares, ownerPost))
#' c(before = before, after = after, change = after - before)
#' 100 * attr(evanston, "priceEffects")
"evanston"

#' JetBlue and Spirit on two Boston routes
#'
#' JetBlue proposed to acquire Spirit, an ultra-low-cost carrier. Both
#' airlines flew from Boston to Orlando and Las Vegas. If Spirit raised its
#' fares, some passengers might switch to higher-priced JetBlue tickets.
#' After the merger, the same firm would earn revenue from either ticket.
#'
#' The example uses the gross upward pricing pressure indices (GUPPIs) for
#' Boston to Orlando to infer each airline's margin. It then applies those
#' margins to Boston to Las Vegas and compares the predicted GUPPIs with
#' the reported values. A GUPPI multiplies diversion by the rival's dollar
#' margin and divides by the carrier's own baseline fare. It measures gross
#' pricing pressure before efficiencies or equilibrium repricing.
#'
#' The calculation assumes that all passengers who switch choose another
#' carrier in proportion to passenger shares. The denominator includes
#' passengers on other airlines. Quarterly fares for each airport pair
#' approximate fares in the trial markets and may include connecting
#' flights. Transferring the Orlando margin fractions predicts 35.19 percent
#' for Spirit in Las Vegas, 6.59 percentage points above the reported screen.
#' The \href{https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/jetblue.md}{independent check}
#' varies the share period and the choice of dollar or proportional margins.
#'
#' A federal court blocked the acquisition on January 16, 2024. On March 4,
#' 2024, JetBlue announced that the airlines had called off the deal.
#' \href{https://www.justice.gov/atr/case/us-and-plaintiff-states-v-jetblue-airways-corporation-and-spirit-airlines-inc}{DOJ case}.
#'
#' @format Four carrier-route rows. \code{route} identifies Boston to
#' Orlando (BOS-MCO) or Las Vegas (BOS-LAS). \code{carrier} names the airline.
#' \code{shares} and \code{guppi} are the plaintiffs' passenger fractions
#' (2021 Q3 through 2022 Q2) and proportional GUPPIs from the separate
#' pricing pressure table. \code{fare} is the DOT average fare in dollars
#' for \code{quarter} (2022 Q2 for BOS-MCO and 2022 Q1 for BOS-LAS).
#' These rows report both carriers' fares. \code{fareQuarterShare} is the
#' corresponding DOT quarterly passenger fraction.
#' @source United States and plaintiff states (2023), December 5 closing slides, pp. 11-12,
#' \url{https://www.justice.gov/d9/2024-01/419663.pdf}.
#' US DOT, Consumer Airfare Report, Table 1a, carriers B6 and NK,
#' \url{https://data.transportation.gov/d/tfrh-tu9e}.
#' For airline merger simulation methods see \insertCite{peters2006;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{upp}}
#' @examples
#' # For each carrier, pressure equals diversion times the rival's
#' # dollar margin divided by the carrier's own fare.
#' pressure <- function(d, margins) {
#'   diversion <- rev(d$shares) / (1 - d$shares)
#'   diversion * rev(margins * d$fare) / d$fare
#' }
#' orlando <- subset(jetBlueSpirit, route == "BOS-MCO")
#' vegas <- subset(jetBlueSpirit, route == "BOS-LAS")
#' stopifnot(identical(orlando$carrier, vegas$carrier))
#' # Each carrier's GUPPI identifies its rival's margin. Reverse the pair back to carrier order.
#' margins <- rev(orlando$guppi / pressure(orlando, c(1, 1)))
#' data.frame(carrier = vegas$carrier, margins,
#'            predicted = pressure(vegas, margins), reported = vegas$guppi)
"jetBlueSpirit"

#' Kroger and Albertsons in three Washington grocery markets
#'
#' Kroger proposed to acquire Albertsons and sell some stores to C&S. The
#' two chains competed in local grocery markets across Washington state.
#' The example asks how much the merger would increase concentration if the
#' stores sold to C&S retained all their sales.
#'
#' The example computes the change in the Herfindahl-Hirschman Index (HHI)
#' with and without the proposed divestitures. Other firms retain their
#' shares, so their contributions to the index cancel. Because the shares
#' are rounded to whole percentage points, the results may differ from the
#' expert's calculations.
#'
#' The price estimates are approximate readings from a pricing pressure
#' chart. The expert's remedy table omits Port Townsend, so the remedy
#' fields for that market are missing.
#'
#' On December 10, 2024, a Washington state court permanently blocked the
#' merger and a federal court granted the FTC a preliminary injunction. The FTC
#' dismissed its administrative complaint on December 27, 2024.
#' \href{https://www.ftc.gov/legal-library/browse/cases-proceedings/kroger-companyalbertsons-companies-inc-matter}{FTC case},
#' \href{https://www.atg.wa.gov/antitrust-cases}{Washington Attorney General},
#' \href{https://agportal-s3bucket.s3.us-west-2.amazonaws.com/uploadedfiles/Antitrust/0946_Findings_Fact_Conclusions_Law_compressed.pdf}{Washington court findings}.
#'
#' @format One row per \code{market}. \code{albertsons} and \code{kroger}
#' are premerger sales fractions. \code{postHHI} and \code{deltaHHI}
#' are the unremedied level and increase in HHI points. \code{retained}
#' and \code{divested} are the merged firm's and C&S's shares under the
#' remedy. \code{remedyHHI} and \code{remedyDelta} are the corresponding
#' level and increase. \code{albertsonsEffect} and \code{krogerEffect}
#' are proportional predicted price increases without divestitures.
#' @source Nitin Dua (2024), Washington v. Kroger, direct testimony slides
#' 33, 36 and 47, \url{https://appliedantitrust.com/14_merger_litigation/cases_state/kroger_alberstons2024wash_merits/01_king_county/kroger_albertsons_king_cty_demonstratives_dua_direct2024_09_23.pdf}.
#' See also \insertCite{fox2025;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{HHI}}
#' @examples
#' d <- krogerAlbertsons
#' # Compute only the changing contributions to HHI.
#' change <- function(a, k, retained, divested) {
#'   before <- HHI(c(a, k))
#'   c(merger = HHI(c(a + k)) - before,
#'     remedy = if (is.na(divested)) NA else HHI(c(retained, divested)) - before)
#' }
#' estimates <- with(d, t(mapply(change, albertsons, kroger, retained, divested)))
#' data.frame(d[c("market", "deltaHHI", "remedyDelta")], estimates)
"krogerAlbertsons"

#' Altria's exit and minority investment in JUUL
#'
#' Altria stopped selling closed-system e-cigarettes and acquired a 35
#' percent stake in JUUL Labs (JLI). The FTC challenged the arrangement.
#' The example isolates two effects on consumers by simulating the minority
#' investment and Altria's exit separately.
#'
#' The six reported shares sum to 0.959. The concentration calculation
#' reallocates Altria's sales in proportion to the remaining firms' shares
#' and omits the unreported fringe's contribution to the
#' Herfindahl-Hirschman Index (HHI).
#'
#' The reported equity stake is 35 percent. The illustrative Logit model
#' treats the unreported share as a single product and assumes equal prices
#' of one, an outside share of 0.2 and a price coefficient of -4. For the
#' investment scenario it assumes Altria weights JLI's profits by 0.35 and
#' the original JLI owners retain 0.65 of JLI's profits and no interest in
#' Altria's profits.
#'
#' Each row of \code{stake} identifies the firm setting a price. Each
#' column identifies the product whose profit enters that decision.
#' Only Altria puts weight on the other firm's profit.
#'
#' Positive compensating variation means consumers lose. One unit is
#' the common initial product price. Per potential buyer, the stake
#' alone costs about 0.0076 units and exit alone costs about 0.0372.
#' Both scenarios start from the same baseline, so adding the losses
#' would not measure their joint effect. Reproducing the expert's annual
#' dollar loss would also require actual prices and market size.
#'
#' On June 30, 2023, after Altria relinquished its stake, the FTC vacated the
#' administrative law judge's initial decision and dismissed the complaint.
#' \href{https://www.ftc.gov/legal-library/browse/cases-proceedings/191-0075-altria-groupjuul-labs-matter}{FTC case}.
#'
#' @format Six rows with \code{firm}, \code{shares} (unit fractions for
#' cartridges, pods and disposables from October 2017 through September
#' 2018), and \code{afterExit} (the brief's projected fractions after
#' proportional reallocation, missing for Altria).
#' @source FTC (2021), Docket 9393, Complaint Counsel's May 19 Pre-Trial Brief, Figure 1,
#' \url{https://www.ftc.gov/system/files/documents/cases/d09393_cc_pre-trial_briefpublic601467.pdf}.
#' See also \insertCite{levy2021;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{counterfactual}}, \code{\link{CV}}
#' @examples
#' d <- altriaJuul
#' s <- d$shares
#' reallocated <- s[-1] / (1 - s[1])
#' cbind(reallocated, reported = d$afterExit[-1])
#' HHI(reallocated) - HHI(s) # Compare with 652 points in Figure 1
#' firms <- c(d$firm, "Other")
#' inside <- c(s, 1 - sum(s)) * 0.8
#' # Invert Logit shares: mean utility at zero price equals log(inside / outside) minus alpha * price.
#' fit <- antitrust::specify("logit", "bertrand", prices = rep(1, length(firms)),
#'   ownerPre = firms, labels = firms, priceOutside = 0,
#'   parameters = list(alpha = -4, meanval = log(inside / 0.2) + 4))
#' stake <- diag(length(firms))
#' dimnames(stake) <- list(firms, firms)
#' stake["Altria", "JLI"] <- 0.35
#' stake["JLI", "JLI"] <- 0.65
#' minority <- simulate(fit, counterfactual(ownership = stake))
#' withdrawal <- simulate(fit, counterfactual(exit = "Altria"))
#' c(stakeOnly = CV(minority), exitOnly = CV(withdrawal))
"altriaJuul"
