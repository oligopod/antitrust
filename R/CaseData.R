#' Pennzoil and Quaker State merger
#'
#' How much did Quaker State's price rise relative to store brands after
#' Pennzoil bought it in 1998? The study estimates about 8 percent.
#' The same model of price competition predicts about 9 or 17 percent,
#' depending on how sensitive buyers are to price.
#'
#' Both simulations assume that firms set prices to maximize profit
#' (Bertrand competition). The demand model, a proportionally calibrated
#' Almost Ideal Demand System (PCAIDS), uses one brand's price sensitivity
#' to infer how demand for all brands responds to prices. It cannot
#' match both brands' estimates at once.
#'
#' Using Quaker State's estimate, a 1 percent increase in its price
#' reduces its sales by about 3.4 percent. Using Pennzoil's estimate
#' instead implies that Quaker State loses only 2.1 percent of sales.
#' Pennzoil's implied premerger margin also rises from 36 to 55 percent
#' of its price. The merged firm loses fewer Quaker State sales when it
#' raises that price and earns more on each sale it recaptures through
#' Pennzoil. That helps explain the larger prediction.
#'
#' For Castrol, a rival, both simulations predict almost no change
#' relative to store brands. The study estimates an increase of about
#' 8 percent. Matching Quaker State alone would miss this discrepancy.
#'
#' The study compares changes in log prices for each brand with those
#' for store brands (equation 10). The example converts the estimates
#' to percentages and measures simulated price changes relative to the
#' same benchmark. Both fits use a market elasticity of -1 and treat
#' store brands as one competitor. Following the Table 1 heading, the
#' example converts volume shares to expenditure shares using prices.
#'
#' The transaction closed on December 30, 1998. The cited filing gives the
#' closing date. No separate public FTC or DOJ decision was identified.
#' \href{https://www.sec.gov/Archives/edgar/data/1068044/000091205702025114/a2082628zdefm14a.txt}{SEC filing}.
#'
#' @format A data frame with seven rows for conventional passenger-car motor
#' oils. \code{product} identifies each option. \code{ownerPre} and
#' \code{ownerPost} identify its owners.
#' \code{prices} are dollars per quart and \code{shares} are Table 1 shares.
#' \code{ownElasticity} is the estimated own-price elasticity.
#' \code{effect} is the estimated log price effect relative to private label
#' (missing for that control). The \code{elasticities} attribute gives the
#' Almost Ideal Demand System elasticity matrix estimated by ordinary least
#' squares, with quantity brands in rows and price brands in columns.
#' @source \insertCite{weinberg2008;textual}{antitrust}, Tables 1 and 2 and Appendix A, Table 1, supplied the inputs.
#' For the published study see \insertCite{weinberg2013;textual}{antitrust}.
#' \url{https://www.ftc.gov/sites/default/files/documents/public_events/first-annual-microeconomics-conference/mweinberg.pdf}
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{pcaids}}
#' @examples
#' d <- motorOil
#' w <- with(d, prices * shares)
#' # Fit the same price-setting model using one brand's elasticity at a time.
#' merger <- function(brand) {
#'   i <- match(brand, d$product)
#'   fit <- with(d, antitrust::calibrate("pcaids", "bertrand", prices = prices,
#'     shares = w / sum(w), ownerPre = ownerPre, labels = product,
#'     knownElast = ownElasticity[i], knownElastIndex = i, mktElast = -1))
#'   simulate(fit, counterfactual(ownership = d$ownerPost))
#' }
#' quaker <- merger("Quaker")
#' pennzoil <- merger("Pennzoil")
#'
#' # What changes about the market before the merger?
#' baseline <- function(x) {
#'   c(quakerElasticity = elast(x, pre = TRUE)["Quaker", "Quaker"],
#'     pennzoilMarginPct = 100 * calcMargins(x, pre = TRUE)[["Pennzoil"]])
#' }
#' round(rbind(usingQuaker = baseline(quaker), usingPennzoil = baseline(pennzoil)), 2)
#'
#' # Percentage change in each brand's price relative to store brands.
#' relativePct <- function(x) {
#'   ratio <- 1 + calcPriceDelta(x)
#'   100 * (ratio / ratio[d$product == "Private"] - 1)
#' }
#' data.frame(brand = d$product, studyPct = round(100 * expm1(d$effect), 2),
#'   usingQuakerPct = round(relativePct(quaker), 2),
#'   usingPennzoilPct = round(relativePct(pennzoil), 2), row.names = NULL)
"motorOil"

#' Log Cabin and Mrs. Butterworth merger
#'
#' Did the model even get the direction of the price change right?
#' In 1997 Aurora Foods, which owned Mrs. Butterworth, bought Log Cabin.
#' The model predicts that Mrs. Butterworth's price would rise by 10 to
#' 13 percent relative to store brands. The study estimates a 2 percent
#' decline. For Log Cabin the model predicts a 10 to 12 percent increase
#' against the study's 1.4 percent.
#'
#' Both simulations assume Bertrand price competition. The proportionally
#' calibrated Almost Ideal Demand System (PCAIDS) uses one brand's own-price
#' elasticity to infer demand responses across all brands. Using the estimate
#' for Mrs. Butterworth instead of Log Cabin reduces both predicted increases.
#' Neither fit accounts for the decline. The comparison cannot distinguish
#' errors in predicted substitution from changes in costs.
#'
#' Both fits assume a market elasticity of -1 and treat store brands as one
#' competitor. Table 1 labels the shares as volume shares, so the example
#' weights them by price to get expenditure shares. The example converts the
#' study's log price effects to percentages. Each column compares the change
#' in a brand's price with the change for store brands.
#'
#' The label \code{MrsButterworth} groups both brands under Aurora
#' Foods after the acquisition.
#'
#' Aurora acquired the business in July 1997. The cited filing gives the
#' acquisition month. No separate public FTC or DOJ decision was identified.
#' \href{https://www.sec.gov/Archives/edgar/data/1060024/0000950131-01-000261.txt}{SEC filing}.
#'
#' @format A data frame with five rows. \code{product} identifies each option.
#' \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{prices} are dollars per pint and \code{shares} are Table 1 shares.
#' \code{ownElasticity} is the estimated own-price elasticity.
#' \code{effect} is the estimated log price effect relative to private label
#' (missing for that control). The \code{elasticities} attribute gives the
#' Almost Ideal Demand System elasticity matrix estimated by ordinary least
#' squares, with quantity brands in rows and price brands in columns.
#' @source \insertCite{weinberg2008;textual}{antitrust}, Tables 1 and 2 and Appendix A, Table 7, supplied the inputs.
#' For the published study see \insertCite{weinberg2013;textual}{antitrust}.
#' \url{https://www.ftc.gov/sites/default/files/documents/public_events/first-annual-microeconomics-conference/mweinberg.pdf}
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{pcaids}}
#' @examples
#' d <- pancakeSyrup
#' w <- with(d, prices * shares)
#' merger <- function(brand) {
#'   i <- match(brand, d$product)
#'   fit <- with(d, antitrust::calibrate("pcaids", "bertrand", prices = prices,
#'     shares = w / sum(w), ownerPre = ownerPre, labels = product,
#'     knownElast = ownElasticity[i], knownElastIndex = i, mktElast = -1))
#'   simulate(fit, counterfactual(ownership = d$ownerPost))
#' }
#' logCabin <- merger("LogCabin")
#' butterworth <- merger("MrsButterworth")
#'
#' # Compare baseline price sensitivity and margins before interpreting the merger.
#' baseline <- function(x) {
#'   c(butterworthElasticity = elast(x, pre = TRUE)["MrsButterworth", "MrsButterworth"],
#'     logCabinMarginPct = 100 * calcMargins(x, pre = TRUE)[["LogCabin"]])
#' }
#' round(rbind(usingLogCabin = baseline(logCabin),
#'   usingMrsButterworth = baseline(butterworth)), 2)
#'
#' relativePct <- function(x) {
#'   ratio <- 1 + calcPriceDelta(x)
#'   100 * (ratio / ratio[d$product == "Private"] - 1)
#' }
#' data.frame(brand = d$product, studyPct = round(100 * expm1(d$effect), 2),
#'   usingLogCabinPct = round(relativePct(logCabin), 2),
#'   usingMrsButterworthPct = round(relativePct(butterworth), 2), row.names = NULL)
"pancakeSyrup"

#' T-Mobile, Sprint and DISH entry
#'
#' T-Mobile and Sprint were two of four national US wireless carriers when
#' they merged in 2020. The settlement aimed to help DISH become a fourth
#' network operator. How much the merger affects prices depends on whether
#' DISH would have entered the market anyway.
#'
#' DISH enters with Sprint's mean utility and marginal cost.
#' Both comparisons use the same postmerger prices. In the first
#' (\code{induced}), DISH enters only if the merger occurs. In the second
#' (\code{present}), DISH enters with or without the merger. The example
#' assumes no cost savings or divestitures and leaves the probability of
#' entry unspecified. The example reproduces the 2021 paper's results to
#' one decimal place. T-Mobile and Sprint prices rise 3.1 and 4.4 percent
#' with induced entry and 4.0 and 5.2 percent with DISH already present.
#' Entry in the no-merger scenario lowers the baseline prices and raises
#' the measured merger effects. The authors' separate analysis of entry
#' incentives rules out induced entry under their calibration.
#'
#' The Antitrust Logit Model (\code{alm}) starts with shares among the four carriers.
#' T-Mobile's accounting margin and a market elasticity of -0.3 suffice
#' to infer the Logit price coefficient and the share choosing the
#' outside option. The model uses the same price coefficient for every
#' carrier, so the other three margins provide a check on the fit.
#' For Verizon it implies a 39.2 percent margin against a 60.5 percent
#' accounting proxy. The 21.3 percentage point gap can reflect the shared
#' price coefficient, differences between economic and accounting margins,
#' or both.
#'
#' On April 1, 2020, a federal court entered the DOJ settlement requiring
#' divestitures to DISH.
#' \href{https://www.justice.gov/atr/case/us-et-al-v-deutsche-telekom-ag-et-al}{DOJ case}.
#'
#' @format A four-row data frame. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{prices} are monthly revenue per user in dollars in 2016 Q4.
#' \code{connections} are reported market fractions at year-end 2016.
#' \code{shares} normalize these fractions over the four carriers.
#' \code{margins} are earnings before interest, taxes, depreciation and
#' amortization (EBITDA) per subscriber divided by price, an accounting proxy.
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
#' marginPct <- 100 * cbind(accounting = d$margins, fitted = calcMargins(fit))
#' round(marginPct, 1)
#' dish <- entrant("DISH", meanval = coef(fit)$meanval[k], cost = calcMC(fit)[k])
#' entry <- simulate(fit, counterfactual(entry = dish))
#' both <- simulate(fit, counterfactual(ownership = c(Sprint = "TMobile"), entry = dish))
#' # Percentage price increases relative to each no-merger scenario.
#' after <- calcPrices(both, pre = FALSE)[c(j, k)]
#' priceChangePct <- 100 * cbind(induced = after / d$prices[c(j, k)] - 1,
#'   present = after / calcPrices(entry, pre = FALSE)[c(j, k)] - 1)
#' round(priceChangePct, 1)
"mobileWireless"

#' AT&T and MCI long-distance services
#'
#' Why does the published simulation predict MCI's rates rising about
#' 26 percent, against about 5 percent for AT&T? Under Logit, a carrier
#' with a larger share attracts more of its smaller partner's lost
#' customers than the smaller carrier attracts in return. When MCI raises
#' its price, the merged firm recaptures more of the sales through AT&T.
#'
#' The Antitrust Logit Model (\code{alm}) uses the two reported margins and
#' a market elasticity of -0.7 to recover price sensitivity and the outside
#' share. The margins themselves come from a Logit fit. The example shows
#' the demand substitution and price effects implied by those inputs.
#'
#' This hypothetical merger has no agency decision or decision date.
#'
#' @format A six-row data frame. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{prices} are dollars per service unit. \code{quantities} are billions of
#' service units inferred from shares using a 55.3 billion dollar market.
#' Figure 2 does not specify a physical unit. \code{shares} are normalized quantities and \code{margins} are proportional
#' margins, missing where unavailable.
#' @source The study is \insertCite{Werden1994;textual}{antitrust}. Market inputs come from Figure 2 of \insertCite{froeb2018;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}
#' @examples
#' d <- longDistance
#' fit <- with(d, antitrust::calibrate("logit", "bertrand", variant = "alm",
#'   prices = prices, shares = shares, ownerPre = ownerPre, labels = product,
#'   margins = margins, mktElast = -0.7))
#' parties <- c("ATT", "MCI")
#' toPartner <- diversion(fit, revenue = FALSE)[cbind(parties, rev(parties))]
#' merged <- simulate(fit, counterfactual(ownership = d$ownerPost))
#' data.frame(carrier = parties, diversionToPartnerPct = round(100 * toPartner, 1),
#'   predictedPriceChangePct = round(100 * calcPriceDelta(merged)[match(parties, d$product)], 1),
#'   publishedPriceChangePct = c(4.86, 26.12), row.names = NULL)
"longDistance"

#' Bunge and Viterra canola crushing
#'
#' Bunge and Viterra competed to crush canola seed into oil and meal in
#' Western Canada. From a baseline crush margin of CAD 80 per tonne, the
#' model gives CAD 83.44 with 2023 capacity and CAD 88.07 with planned
#' 2025 capacity, matching the study to the cent. The crush margin is
#' the value of oil and meal per tonne of seed less the cost of the seed.
#'
#' The Cournot model treats the crush margin as the price. The baseline
#' margin of CAD 80 per tonne and the linear inverse demand intercept
#' of CAD 300 imply a market elasticity of about -0.36. The example assumes
#' each firm's marginal cost rises linearly from zero with its own output.
#' Viterra's planned capacity is almost four times its 2023 capacity.
#' The merged firm then accounts for more of the output on which it earns
#' a higher margin when it cuts production. Louis Dreyfus also expands,
#' so the difference between scenarios reflects both capacity plans.
#' If the higher crush margin falls entirely on farm prices, as assumed by
#' the study, farmers receive CAD 3.44 or CAD 8.07 less per tonne, respectively.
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
#' crushMargins <- function(d) {
#'   price <- unique(d$prices)
#'   intercept <- unique(d$demandIntercept)
#'   marketElasticity <- -price / (intercept - price)
#'   result <- with(d, cournot(price, matrix(quantities, ncol = 1),
#'     mktElast = marketElasticity, ownerPre = ownerPre, ownerPost = ownerPost))
#'   after <- unname(calcPrices(result, pre = FALSE))
#'   c(beforeCADPerTonne = price, afterCADPerTonne = after,
#'     increaseCADPerTonne = after - price)
#' }
#' round(t(vapply(split(canola, canola$scenario), crushMargins, numeric(3))), 2)
"canola"

#' United and Imperial refined sugar shipments
#'
#' With the narrower Georgia Plus shipment shares, the model predicts
#' United's winning payment to rise by 18.3 percent of its premerger
#' markup. With the broader Southeast shares, it rises by 13.6 percent
#' of that markup. United marketed US Sugar's output, so the simulation
#' assigns United and Imperial to the same owner after the deal.
#'
#' The example treats rounded shipment shares as win probabilities and
#' pools imports into one alternative. It omits reported zero shares,
#' which may include small suppliers. A unit markup for United sets the
#' scale for the payment change, and the common starting payment enters
#' neither the dollar change nor its ratio to that markup. The trial
#' simulation also used state shares and confidential margins. Those
#' inputs are needed to reproduce its dollar estimates.
#'
#' A federal court declined to block the acquisition on September 23, 2022.
#' The district court rejected both proposed markets as too narrow because
#' customers also sourced refined sugar from outside those areas (finding 94).
#' The Third Circuit affirmed on July 13, 2023.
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
#' paragraphs 91 and 94. For the auction model see \insertCite{miller2014;textual}{antitrust}.
#' \url{https://www.justice.gov/atr/media/1259126/dl}
#' @references \insertAllCited{}
#' @seealso \code{\link{procurement}}
#' @examples
#' paymentChangePctOfMarkup <- function(shipments) {
#'   keep <- shipments > 0
#'   d <- refinedSugar[keep, ]
#'   shares <- shipments[keep] / sum(shipments[keep])
#'   # Choose one unit of premerger markup for United and a common reference payment.
#'   fit <- with(d, antitrust::calibrate("logit", "auction2nd",
#'     shares = shares, prices = rep(10, nrow(d)),
#'     margins = ifelse(product == "United", 1, NA_real_),
#'     ownerPre = ownerPre, labels = product, normIndex = match("United", product)))
#'   merger <- simulate(fit, counterfactual(ownership = d$ownerPost))
#'   100 * calcPriceDelta(merger, levels = TRUE)[["United"]]
#' }
#' round(c(georgiaPlusPctOfMarkup = paymentChangePctOfMarkup(refinedSugar$narrow),
#'   southeastPctOfMarkup = paymentChangePctOfMarkup(refinedSugar$broad)), 1)
"refinedSugar"

#' Post and TreeHouse private-label cereal concentration bounds
#'
#' Post proposed to buy TreeHouse Foods' private-label breakfast cereal
#' business. Retailers often choose one manufacturer for each store-brand
#' cereal. The FTC alleged that the deal would combine the two largest US
#' suppliers of private-label cereals.
#'
#' What do the public numbers reveal about the merging suppliers? The
#' complaint withholds their individual shares but reports a postmerger
#' Herfindahl-Hirschman Index (HHI) above 5,000 and an increase above
#' 2,000 points. When two firms merge at fixed sales shares, the increase
#' is 20,000 times the product of their shares as fractions. At any given
#' combined share, that product is largest if the firms are equally sized.
#' The reported increase therefore implies that the two firms together
#' had more than 63 percent of sales. It leaves their individual shares and
#' the price effect undetermined.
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
#' # Equal shares give the minimum combined share consistent with the HHI increase.
#' combinedShareLowerBoundPct <- with(cerealBounds, 100 * sqrt(2 * deltaHHI / 10000))
#' round(combinedShareLowerBoundPct, 1)
"cerealBounds"

#' Anthem and Cigna in national employer auctions
#'
#' How much does closer substitution raise the profit gain from the
#' merger? In the study's second-score auction model, the combined
#' insurers' expected profit rises about 13 percent under flat Logit
#' and 46 percent under nested Logit. When Anthem and Cigna finish
#' first and second, the runner-up limits the fee the winner can
#' charge. Grouping them in one nest makes those close finishes more
#' likely, increasing the value of removing the runner-up.
#'
#' The example evaluates the paper's expected-profit formula with the
#' reported win shares and fitted dissimilarity parameter. The common
#' markup scale cancels. Employers lose the same amount that the firms
#' gain in this model. Baseline fees are needed to express the loss as
#' a percentage fee increase.
#'
#' The nested auction constructor \code{auction2nd.logit.nests()} calibrates
#' the model using two observed margins. The public inputs here give only
#' one illustrative margin. See the
#' \href{https://oligopod.github.io/ioverse/experiments/case-replication/anthem.html}{replication notes}
#' for the interpretation of the reported runner-up frequencies.
#'
#' A federal court blocked the merger on February 8, 2017. The D.C. Circuit
#' affirmed on April 28, 2017.
#' \href{https://www.justice.gov/atr/case/us-and-plaintiff-states-v-anthem-inc-and-cigna-corp}{DOJ case}.
#'
#' @format A three-row data frame. \code{product} identifies the bidder. \code{shares}
#' are rounded win probabilities. \code{dollarMargin} records the study's
#' illustrative 24.50 dollars per month for Anthem. The example uses only
#' shares and dissimilarity, so it needs no dollar margin or fee assumption.
#' The attributes \code{theta} and \code{winAfterLoss} give the fitted
#' within-nest dissimilarity parameter (one for flat Logit) and reported
#' conditional win frequencies. The latter are interpreted as diversion
#' probabilities under the paper's runner-up assumption.
#' @source \insertCite{auction2018;textual}{antitrust}, Section 3.3 and footnote 5.
#' @references \insertAllCited{}
#' @seealso \code{\link{auction2nd.logit.nests}}, \code{\link{procurement}}
#' @examples
#' d <- anthemCigna
#' shares <- d$shares[d$product %in% c("Anthem", "Cigna")] / sum(d$shares)
#' jointShare <- sum(shares)
#' profitGainPct <- function(theta) {
#'   # Expected profits from the study, in a common normalization.
#'   separate <- -log1p(-jointShare * (1 - (1 - shares / jointShare)^theta))
#'   combined <- -log1p(-jointShare)
#'   100 * (combined / sum(separate) - 1)
#' }
#' round(c(flatLogitProfitGainPct = profitGainPct(1),
#'   nestedLogitProfitGainPct = profitGainPct(attr(d, "theta"))), 1)
"anthemCigna"

#' H&R Block and TaxACT in digital tax preparation
#'
#' Does using actual switching change which tax-preparation customers
#' face the largest predicted price increase? Both of the government's
#' simulations put TaxACT first. Its price rises 12.2 percent when
#' diversion is proportional to market shares and 10.5 percent when
#' diversion comes from observed switching. Both predictions for H&R
#' Block are closer to 2 percent.
#'
#' For share-based diversion, H&R Block accounts for about 18 percent
#' of the alternatives to TaxACT, while TaxACT accounts for about 15
#' percent of the alternatives to H&R Block. The switching input uses
#' changes in provider or filing method observed in Internal Revenue
#' Service records. These changes can also reflect different filing
#' needs from year to year. The public data store the two sets of price
#' predictions. Reestimating the simulations requires the underlying
#' switching estimates and calibration inputs.
#'
#' The reported shares imply a 399-point increase in the
#' Herfindahl-Hirschman Index (HHI). That change depends only on
#' the two merging shares. Index levels require separate shares
#' for the firms grouped in \code{Other}.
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
#' pp. 35--36, 51 and 75--78. \url{https://www.justice.gov/atr/case-document/file/498141/dl}
#' @references \insertAllCited{}
#' @seealso \code{\link{HHI}}
#' @examples
#' d <- subset(taxSoftware, product %in% c("HRBlock", "TaxACT"))
#' data.frame(product = d$product,
#'   shareBasedDiversionToPartnerPct = round(100 * rev(d$shares) / (1 - d$shares), 1),
#'   shareBasedPriceIncreasePct = 100 * d$proportional,
#'   switchingBasedPriceIncreasePct = 100 * d$switching)
#' c(increaseHHIPoints = round(20000 * prod(d$shares)))
"taxSoftware"

#' Evanston Northwestern and Highland Park hospitals
#'
#' In 2000, Evanston Northwestern Healthcare acquired Highland Park
#' Hospital on Chicago's North Shore. Before the merger, health insurers
#' could negotiate separately with Highland Park. The retrospective study
#' estimates price increases of 14.2 to 16.8 percent for the merged system
#' relative to other Chicago-area hospitals, depending on how it adjusts
#' for differences in the patients treated.
#'
#' The shares cover one proposed geographic market, the hospital system's
#' combined core service area. The \code{Evanston} row includes Evanston
#' and Glenbrook hospitals. The merger increases the
#' Herfindahl-Hirschman Index (HHI) by 968 points in this area. Grouping
#' downtown teaching hospitals and other hospitals into categories
#' overstates the level of the index. The study estimates price effects
#' separately using hospital data.
#'
#' The FTC found the acquisition unlawful on August 2, 2007. Its final order of
#' April 24, 2008 required separate negotiating teams for the hospitals.
#' \href{https://www.ftc.gov/legal-library/browse/cases-proceedings/0110234-evanston-northwestern-healthcare-corporation-enh-medical-group-inc}{FTC case}.
#'
#' @format An eight-row data frame. \code{product} identifies each option. \code{ownerPre} and \code{ownerPost} identify its owners.
#' \code{shares} are the 1999 shares reported by Evanston Northwestern.
#' The \code{priceEffects} attribute contains fractional price effects for all
#' patients relative to the study's Chicago Primary Metropolitan Statistical
#' Area (PMSA) control group under six case-mix adjustments.
#' The label \code{APDRGSOI} (\code{APRDRGSOI} in the paper) refers to All Patient Refined Diagnosis
#' Related Groups and severity of illness. \code{DRG} uses diagnosis-related
#' group indicators. \code{Weights} uses Medicare's estimates of treatment
#' costs for each diagnosis-related group relative to the average case.
#' The suffix \code{LOS} adds an adjustment for length of stay.
#' @source FTC (2005), Evanston Northwestern Healthcare, Docket 9315, Initial Decision, finding 325.
#' The estimates come from \insertCite{haas2009;textual}{antitrust}, Table 4, first row. For the published study see \insertCite{haas2011;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{HHI}}
#' @examples
#' # Grouped rivals contribute equally to each HHI and cancel in the difference.
#' changeHHI <- with(evanston, HHI(shares, ownerPost) - HHI(shares, ownerPre))
#' c(increaseHHIPoints = round(changeHHI))
#' effects <- attr(evanston, "priceEffects")
#' adjustments <- c("Refined diagnosis and severity", "Diagnosis groups", "Treatment cost weights")
#' data.frame(adjustment = adjustments,
#'   priceIncreasePct = 100 * effects[c("APDRGSOI", "DRG", "Weights")],
#'   withLengthOfStayPct = 100 * effects[c("APDRGSOI_LOS", "DRG_LOS", "Weights_LOS")],
#'   row.names = NULL)
"evanston"

#' JetBlue and Spirit on two Boston routes
#'
#' Why would the proposed merger put more upward pressure on Spirit's
#' fares than on JetBlue's? JetBlue carried more passengers on both
#' Boston routes. If travelers switched in proportion to passenger shares,
#' JetBlue would pick up about half the passengers Spirit lost after a
#' fare increase. Only about a quarter would switch in the other direction.
#' The merged airline would keep the profit on those sales. Each dollar
#' of that profit also represents a larger fraction of Spirit's lower fare.
#'
#' On Boston to Orlando, the plaintiffs reported a gross upward pricing
#' pressure index (GUPPI) of 26.3 percent for Spirit and 3.1 percent for
#' JetBlue. On Boston to Las Vegas, they reported 28.6 percent for Spirit
#' and 2.4 percent for JetBlue. The index measures the incentive to raise
#' fares before cost savings or competitive responses. It does not predict
#' how much fares would rise.
#'
#' Diversion is the fraction of passengers lost by one airline who switch
#' to its merger partner. On Boston to Orlando, Spirit carried 15 percent
#' of passengers and JetBlue carried 42 percent. Excluding Spirit leaves
#' 85 percent of passengers. JetBlue's share of that group was 42 divided
#' by 85, or 49 percent. The same calculation in reverse gives 15 divided by
#' 58, or 26 percent. The example estimates diversion this way for each
#' airline on each route.
#'
#' The GUPPI equals diversion times the partner's dollar margin per
#' passenger, divided by the fare of the airline raising its price.
#' Given these diversion estimates and fares, the reported indices imply
#' a higher dollar margin for JetBlue on each route. The quarterly fares
#' approximate the trial markets and may include connecting flights.
#'
#' A federal court blocked the acquisition on January 16, 2024. On March 4,
#' 2024, JetBlue announced that the airlines had called off the deal.
#' \href{https://www.justice.gov/atr/case/us-and-plaintiff-states-v-jetblue-airways-corporation-and-spirit-airlines-inc}{DOJ case}.
#'
#' @format Four rows, one per airline and route. \code{route} identifies
#' Boston to Orlando (BOS-MCO) or Boston to Las Vegas (BOS-LAS).
#' \code{carrier} names the airline. \code{shares} and \code{guppi} are
#' the plaintiffs' passenger shares (2021 Q3 through 2022 Q2) and gross
#' upward pricing pressure indices, both in fractions (0.05 means 5 percent).
#' \code{fare} is the US Department of Transportation (DOT) average fare in
#' dollars for \code{quarter} (2022 Q2 for BOS-MCO and 2022 Q1 for BOS-LAS).
#' \code{fareQuarterShare} is the DOT passenger share for that quarter.
#' @source United States and plaintiff states (2023), December 5 closing slides, pp. 11-12,
#' \url{https://www.justice.gov/d9/2024-01/419663.pdf}.
#' US DOT, Consumer Airfare Report, Table 1a, carriers B6 and NK,
#' \url{https://data.transportation.gov/d/tfrh-tu9e}.
#' For airline merger simulation methods see \insertCite{peters2006;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{upp}}
#' @examples
#' d <- jetBlueSpirit
#' # Within each route, the other row gives the merger partner's share.
#' partnerShare <- ave(d$shares, d$route, FUN = rev)
#' # All other airlines remain available when passengers switch.
#' diversion <- partnerShare / (1 - d$shares)
#' data.frame(route = d$route, carrier = d$carrier,
#'   sharePct = 100 * d$shares, fareUSD = round(d$fare, 2),
#'   diversionPct = round(100 * diversion, 1),
#'   reportedGuppiPct = round(100 * d$guppi, 1))
"jetBlueSpirit"

#' Kroger and Albertsons in three Washington grocery markets
#'
#' How much concentration would remain if Kroger and Albertsons sold
#' some stores to C&S? The expert's postmerger Herfindahl-Hirschman Index
#' (HHI) falls from 9,585 to 5,881 in northeast Seattle and from 6,866
#' to 4,015 in west Tacoma. With the sales, the index still rises by
#' 1,033 and 360 points from the respective premerger levels.
#' The expert's remedy table omits Port Townsend.
#'
#' Without divestitures, the expert's pricing pressure chart shows
#' larger implied price increases for Kroger than for Albertsons in
#' all three markets. Both chains' largest increases are in Port
#' Townsend, where the unremedied HHI reaches 10,000. These estimates
#' are approximate readings of the chart. The concentration estimates
#' with divestitures do not supply corresponding price effects.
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
#' level and increase in HHI points. All four remedy columns are missing
#' for Port Townsend. \code{albertsonsEffect} and \code{krogerEffect}
#' are proportional predicted price increases without divestitures.
#' @source Nitin Dua (2024), Washington v. Kroger, direct testimony slides
#' 33, 36 and 47, \url{https://appliedantitrust.com/14_merger_litigation/cases_state/kroger_alberstons2024wash_merits/01_king_county/kroger_albertsons_king_cty_demonstratives_dua_direct2024_09_23.pdf}.
#' See also \insertCite{fox2025;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{HHI}}
#' @examples
#' d <- krogerAlbertsons
#' # Concentration outcomes use the expert's reported HHI levels and changes.
#' with(d, data.frame(market, beforeHHI = postHHI - deltaHHI,
#'   mergerHHI = postHHI, withDivestituresHHI = remedyHHI,
#'   increaseWithDivestituresHHI = remedyDelta))
#' # The published chart covers the merger without divestitures.
#' with(d, data.frame(market, albertsonsPriceIncreasePct = 100 * albertsonsEffect,
#'   krogerPriceIncreasePct = 100 * krogerEffect))
"krogerAlbertsons"

#' Altria's exit and minority investment in JUUL
#'
#' What happens to concentration when Altria stops selling closed-system
#' e-cigarettes? If its customers switch in proportion to remaining firms'
#' sales, JUUL Labs (JLI) goes from 51 percent of unit sales to about
#' 57 percent. The reported firms' contribution to the
#' Herfindahl-Hirschman Index (HHI) rises by about 652 points.
#'
#' The FTC challenged Altria's withdrawal and its 35 percent equity
#' investment in JLI. The share calculation illustrates withdrawal alone.
#' The six reported shares sum to 95.9 percent. The calculation
#' reallocates sales across all remaining firms but leaves the unreported
#' fringe's squares out of both HHI sums, following the FTC brief.
#'
#' A stake could affect prices while Altria still sells competing products
#' if Altria puts weight on JLI's profits when it sets its own price. After
#' Altria exits, a purely passive stake gives the same pricing equilibrium as
#' exit alone in a price-setting model where JLI puts zero weight on Altria's
#' profits and the stake changes neither control nor costs. The public shares
#' alone do not identify demand sensitivity, markups or consumer losses.
#'
#' On June 30, 2023, after Altria relinquished its stake, the FTC vacated the
#' administrative law judge's initial decision and dismissed the complaint.
#' \href{https://www.ftc.gov/legal-library/browse/cases-proceedings/191-0075-altria-groupjuul-labs-matter}{FTC case}.
#'
#' @format Six rows with \code{firm}, \code{shares} (fractions of total units
#' sold across cartridges, pods and disposables from October 2017 through September
#' 2018), and \code{afterExit} (the brief's projected fractions after
#' proportional reallocation, missing for Altria).
#' @source FTC (2021), Docket 9393, Complaint Counsel's May 19 Pre-Trial Brief, Figure 1,
#' \url{https://www.ftc.gov/system/files/documents/cases/d09393_cc_pre-trial_briefpublic601467.pdf}.
#' See also \insertCite{levy2021;textual}{antitrust}.
#' @references \insertAllCited{}
#' @seealso \code{\link{HHI}}, \code{\link{counterfactual}}
#' @examples
#' d <- altriaJuul
#' exits <- d$firm == "Altria"
#' remainingShares <- d$shares[!exits] / (1 - d$shares[exits])
#' data.frame(firm = d$firm[!exits], beforeSharePct = 100 * d$shares[!exits],
#'   impliedAfterExitPct = round(100 * remainingShares, 1),
#'   reportedAfterExitPct = 100 * d$afterExit[!exits])
#' c(increaseInReportedFirmsHHIPoints = round(HHI(remainingShares) - HHI(d$shares)))
"altriaJuul"
