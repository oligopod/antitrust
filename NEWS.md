# antitrust 1.0.1.9042

- Use the current outside expenditure share for aggregate CES elasticity, including input calibration and nested post-merger markets.
- Preserve small positive BLP shares when computing elasticities and implied costs. Allow a single remaining product after exit.

# antitrust 1.0.1.9041

- Check a step or an entire counterfactual path with `transition_ok()`.
  Use `details = TRUE` to see mismatches and unavailable checks.

# antitrust 1.0.1.9040

- Save and resume standard output CES Bertrand, Logit and CES Cournot, and
  linear or log-linear homogeneous Cournot histories. Standalone plant
  baselines preserve marginal and variable cost schedules.
- Move `checkTransition()` into the internal regression suite. Use
  `market_at()` to inspect a realized market and `checkEquilibrium()`
  to check the stored solution.

# antitrust 1.0.1.9037

- Inspect a fit with `model_capabilities()`. Validate the complete proposal before solving, including resumed steps and newly entered products.
- Align named active masks, plant and product constraints, and labelled ownership matrices to fitted identifiers. Unnamed vectors remain positional.

# antitrust 1.0.1.9036

- Compare capacity auction win probabilities and expected bidder profits.
- Value BLP quality changes and resumed paths directly from the initial
  market using the fitted draws and original cost reference.

# antitrust 1.0.1.9035

- Preserve plant cost shocks in subsequent baseline costs and diagnostics.
- Check stored AIDS and PCAIDS portfolio conditions, including solutions
  without observed prices. Check capacity auction winner costs and payments.
- Enable fixed-roster quality changes and comparisons for all BLP conduct
  models. PCAIDS comparisons now accept solved price levels.

# antitrust 1.0.1.9034

- Apply product exits at every plant in Cournot and Stackelberg markets.
  Reject whole-market exit where log-linear prices would be infinite.
- Carry solved budget shares, pricing and bidder capacity across sequential
  steps. Bidder capacity changes refer to the original bidder rows.
- Integrate welfare over BLP bargaining and auction draws. Auction
  allocations now keep a common score origin when ownership changes.

# antitrust 1.0.1.9033

- Use `duty =` in `counterfactual()` or `add_step()` to express a statutory
  duty on seller receipts. The existing `tariff =` argument still takes
  a fraction of the buyer's price. Both forms create the same tariff field.

# antitrust 1.0.1.9032

- Restore support for Logit subclasses with a vector of positive finite
  market sizes and unspecified `insideSize`.

# antitrust 1.0.1.9031

- Match named prices, shares and margins to product labels in calibration
  and refits. Unnamed vectors retain their positional order. When only
  observations are named, use their common keys as described in `calibrate()`.
- Exclude future entrants from capacity Logit shares, volumes and revenues
  before entry. Incumbents retain the previous step's sales and profit.
- Reject unknown or unused arguments in `calibrate()` and `simulate()`.
  Supply `control.equ` during calibration.
- Allow valid Logit and CES results with unspecified market size. Reporting
  outcomes in market totals still requires a scale.

# antitrust 1.0.1.9030

- Calculate solved capacity Logit margins from stored prices and effective
  costs, including for slack products with a capacity-constrained sibling.

# antitrust 1.0.1.9029

- Advance the caller's RNG stream for implicit synthetic-market seeds.
  Explicit seeds restore the caller's `.Random.seed`. R's Box-Muller
  cache is separate from this seed.
- Sample batch attempt seeds without replacement to avoid systematic
  overlap between adjacent base seeds. Use `seed_schedule = "legacy"`
  to replay batches built with consecutive seed offsets.
- Record generator errors separately from rejected draws in
  `simulate_markets()`, and report the first cause when every attempt
  fails in the generator.

# antitrust 1.0.1.9028

- Add logitAggregate() to solve batches of open flat Logit Bertrand
  markets with repeated portfolios. The existing aggregate-games methods
  share the new kernel for eligible full-ownership markets. The default
  price solver is unchanged.

# antitrust 1.0.1.9027

- Reject negative and nonfinite ownership weights, enforce the column-sum
  rule during simulation, and report cost increases by step.
- Use the full Bertrand equations for nested Logit and CES when the
  aggregate solver is requested. Flat formulas omit substitution within nests.
- Account for product-specific revenue retention when fitting flat CES
  Cournot and bargaining models.

# antitrust 1.0.1.9026

- Reject missing, blank and nonfinite owner IDs before assigning products
  to firms. Use `exit` to remove a product while preserving its owner ID.
- Reject closed Bertrand monopolies when ALM estimates a zero outside share.
  With a positive outside share and one CES owner, use the standard price
  solver to avoid aggregate solutions that violate optimality.

# antitrust 1.0.1.9025

- Report flat CES margin and market elasticity discrepancies in their
  natural units. The warning now describes calibration fit independently
  of solver convergence. Existing estimation weights are unchanged.

# antitrust 1.0.1.9024

- Reject closed Logit Bertrand markets where a single firm owns every
  active product, including after rivals exit. Apply the active-product
  test consistently to CES aggregate pricing as well.

# antitrust 1.0.1.9023

- Reject ownership vectors and matrices that do not match the number of
  products or plants. Partial transfers by name remain supported.
- Warn when a proportional output cost cut exceeds 100 percent. A 5 percent
  reduction is entered as `-0.05`.

# antitrust 1.0.1.9022

- Compare Stackelberg leader profits across follower entry and capacity
  thresholds in a single linear market with independent plants, one leader
  and supported built-in costs. `checkEquilibrium()` reports the remaining
  profit gain as `leader_deviation` in these cases.
- In nested second-score auctions, calibrate and report margins conditional
  on the winning bid. Refit models with owners spanning several nests.
  Non-partition ownership matrices retain the weighted approximation with
  a warning. Compensation now uses the nested score distribution when
  costs or available bids change.

# antitrust 1.0.1.9021

- `network_model()` exposes final demand, its price Jacobian and strategic
  profit weights to simultaneous production networks.

# antitrust 1.0.1.9020

- Rename the state argument from `preMerger` to `pre`. For each counterfactual
  step, `pre = TRUE` reads the state immediately before the step and
  `pre = FALSE` reads its outcome. The defaults are unchanged.

# antitrust 1.0.1.9019

- Accept `conduct` as a named alias for `supply` in `synthetic_market()`.
  If both are supplied they must identify the same conduct model.

# antitrust 1.0.1.9018

- Keep the modeled outside share consistent with the Logit and second-score
  auction normalization when inside shares are close to one.
- Retain conditional margin information in second-score Logit auctions
  without prices. Honor explicit expected-payment comparisons.
- Normalize level price indices over the comparable products in the basket.

# antitrust 1.0.1.9017

- Calibrate nested Logit input markets from observed shares and buyer markdowns.

# antitrust 1.0.1.9016

- In input markets, `combine = TRUE` gives the replacement offer the higher
  marginal value to the buyer. The PNB example compares one deposit offer
  with two rates under common ownership.

# antitrust 1.0.1.9015

- Use observed deposit markdowns to calibrate the Philadelphia National Bank
  example and compare its rate effects with the specified BLP example.
- Store the canola study's assumed crush margin and inverse demand intercept.

# antitrust 1.0.1.9012

- Add InBev and Anheuser-Busch beer pricing and Arch Coal mine production
  examples. Both simulate changes in ownership using published inputs.

# antitrust 1.0.1.9011

- Match supplied nested Logit and CES scales by label and retain the
  full nest vector when a singleton contributes no free parameter.
- Preserve the CES outside-good specification across entry and report zero
  quantity shares for inactive products.
- Normalize nested Logit market elasticity by active inside sales.
- Compare CES expenditure shares in calibration diagnostics. Report
  missing discrepancies when a specification lacks observed shares.

# antitrust 1.0.1.9010

- Flat Bertrand Logit ALM solves an admissible single-margin, known-elasticity
  calibration directly for a wholly owned anchor portfolio. Other flat ALM
  fits use dimensionless prices and slope parameters. Changing currency units
  preserves fitted proportional margins and the estimated outside share.

# antitrust 1.0.1.9009

- Solve flat Logit Bertrand margin calibration analytically so that changing
  currency units preserves fitted margins.
- Retry BLP calibration with the selected run's warm start if the final
  cold contraction fails, and report a calibration error if both fail.
- Keep extreme trial values finite during Logit Cournot optimization.
  Check input markdowns with the correct sign and use current expenditure
  shares for CES Cournot margins after a counterfactual.
- Qualify horizontal specification calls in case examples so they also
  work with vertical attached.

# antitrust 1.0.1.9008

- Add JetBlue/Spirit, Kroger/Albertsons and Altria/JUUL market examples.

# antitrust 1.0.1.9007

- Add ten market datasets with cited examples and identify the Bazaarvoice
  and PowerReviews inputs in procurement.

# antitrust 1.0.1.9005

- Validate homogeneous Cournot ownership matrices against the number of
  plants so mergers with more than two plants work again.
- Preserve pre-shock quality in nested Logit, nested CES and BLP welfare
  calculations. Only reuse initial prices for linear welfare comparisons
  when no entry or quality change has intervened.

# antitrust 1.0.1.9004

- Compare linear Bertrand outcomes across steps and report the required
  ownership matrix dimensions when the product set changes.

# antitrust 1.0.1.9003

- Use conditional within-nest shares in standard nested Logit calibration.
- Solve no-outside-good Logit Cournot prices by portfolio where possible.
  Check the margin equations and warn when a deal changes the reference
  portfolio. Stabilize shares for large common price shifts.

# antitrust 1.0.1.9002

- Move integration checks and coordinated release tools to ioverse. Keep the retired GUI entry point as a warning only.

# antitrust 1.0.1.9001

- Add `compare()` for final predictions and within-model counterfactual changes.

# antitrust 1.0.1

- Solve homogeneous Cournot and Stackelberg games subject to output and plant capacity constraints. Report physical marginal costs. Stackelberg calibration and simulation now account for joint follower responses. Recalibrate existing fits before comparing merger estimates.

- Check homogeneous Cournot and Stackelberg output against physical costs and dispatch path diagnostics to each solved model.
- The shared PNB application now includes all 39 banks, annual rates on total deposits and operating markdowns. Use `bank` for labels and compute shares from quantities and an explicit outside share. Ownership uses holding company IDs.

- Use `calibrate_model()` and `specify_model()` to dispatch on model specifications. Saved update calls now identify their calibration package.

- Convert statutory rates to buyer-price fractions with `tariff_rate()`. A 25% statutory duty is a 20% share of the buyer price.
- Compute Cournot consumer welfare at and near unit elasticity using the logarithmic limit.
- Honor `mktElast` in observed synthetic PCAIDS markets. Plain and nested PCAIDS calibration warn when assuming -1.
- Warn when an entrant defaults to buyer power 0.5 and any incumbent differs.

- Correct quality changes in specialized Logit models. A positive shock now increases choice weight even when baseline utility is negative or zero. Nested Logit uses the within-nest scale.
- Check stored outcomes with `checkEquilibrium()`. The full option differentiates each eligible firm's portfolio profit with rival prices fixed.
- Correct the optional `isMax` check and report unavailable curvature for unsupported objectives.
- Mark synthetic first-order residuals verified only when they satisfy the reported tolerance.

# antitrust 1.0

The fitted workflow separates market calibration from simulation. Calibrate
with `calibrate()` or supply structural parameters with `specify()`, then pass
the fit and a `counterfactual()` to `simulate()`. The direct constructors
remain available for one-off simulations.

- Add three worked datasets. Use `beer` for multiproduct pricing, `procurement` for auction calibration with one known cost, and `pnb` for deposit competition with heterogeneous depositors.
- Label and compose counterfactual steps with `add_step()`, change ownership by product name, and add entrants with an optional starting price. Use `result_at()` to retrieve a step by label and inspect the whole path with `summary()`, `calcPrices()` and `CV()`.
- Baseline prices, margins, marginal costs, shares, quantities, revenues, producer surplus, elasticities and diversion can be calculated directly on an `AntitrustFit`. `coef(fit)` retrieves its structural parameters. Requests for post-merger outcomes, price changes, compensating variation, UPP or CMCR on a fit now direct the caller to simulate a proposal.
- Recompute fitted Bertrand UPP for unequal product prices, changes in seller retention and input rates. The corrected profit gradient can reverse the direction of pricing pressure.
- Recompute capacity-auction bidder probabilities and conditional outcomes following capacity changes or reordering of supplier rows. Post-merger capacities are normalized only for the conditional winning shares.
- Recompute Cournot CMCR for multiple merging firms, unchanged ownership or party-specific price-relative standalone screens. Market cost percentages use the baseline cost of the affected units.
- Refit observed-margin Logit-Bertrand and CES-Bertrand markets with heterogeneous retention within a portfolio. Demand calibration now uses retained margins before recovering costs and simulating mergers.
- Correct compensating variation for BLP fits with no outside alternative and for flat and nested CES demand at posted output prices. Recalculate monetary welfare and expenditure percentages for affected analyses.
- Enforce merging-party eligibility in the 2010 hypothetical monopolist test, count equality at the threshold, and validate general Cournot plant and product indices separately. Input Logit coalitions can optimize over signed rates. Proportional changes require positive baseline rates.
- Compute general Cournot concentration with the selected state's plant ownership, counting each fully owned firm once per market. The nested CES singleton warning now reports the fitted zero convention.
- Add a Monte Carlo vignette with paired Logit-Bertrand simulations of market structure, cost savings and product quality.
- Expand the installed Workflow, Models, and Architecture guides. Examples cover fitted costs, price and welfare effects, efficiency sensitivity, conduct comparisons, BLP calibration, and migration from direct constructors.
- Document class-specific conventions for diversion, HMT, auction payments and margins, signed input rates, and output scales. The family help pages give calibration equations for nested Logit, nested CES, LA-AIDS and capacity-constrained auctions. The reference index groups help topics by task.
- Add checked `solver = "zeta"` equilibrium updates for supported differentiated models. Allow signed simulated rates in supported input Logit and BLP models and retain the optional positive price domain.
- Preserve plain Logit auction value indices, incremental cost shocks, and active products when advancing sequential counterfactuals. This maintains the solved post-state as the next baseline without recalibration.
- Vectorize nested `elast()` for BLP over draws, and return zero instead of NaN for draws whose inside shares underflow.
- Solve input-market (signed-rate) BLP level FOCs and level margins with the analytic share Jacobian from `elast(partial = TRUE)` instead of a numerical Jacobian of `calcShares()`.
- Select the input-market level-FOC solver and level margins by inheritance rather than exact class name, so subclasses of `LogitBLP` (and `Logit`) are solved like their parent classes.
- Fix nested shares in the `calcMeanval()` BLP contraction, which omitted the within-nest factor `H^(sigmaNest - 1)`; nested models now recover mean utilities consistent with `calcShares()`.
- Compute BLP nested shares and log inclusive values with one max-shifted kernel in `calcShares()`, `calcSlopes()`, `calcMeanval()` and `CV()`, so draws with utilities beyond the range of `exp()` stay finite and calibration no longer clips utilities at +/-700.
- Add an opt-in SQUAREM-accelerated contraction for the legacy supplied-parameter BLP route (`contractionMethod = "squarem"` in the demand parameters). Its damped fixed point remains the default. Retain `contractionTol`, `contractionMaxIter` and `contractionMethod` when `calcSlopes()` rebuilds the slopes.

# antitrust 0.99.43

Development milestone after CRAN 0.99.33.

- Keep homogeneous Cournot calibration inside its finite objective domain and scale optimization across price and quantity units.
- Separate calibration, structural specification, updating, model translation and simulation while retaining established S4 result methods.
- Add reusable counterfactual paths and ownership-aware synthetic markets.
- Correct signed input BLP equilibria, fractional ownership weights, rare-share convergence, and legacy heterogeneous draw reconstruction.
- Use `coordination` for price leadership and repeated-game models, and `vertical` for vertical bargaining. The deprecated graphical interface redirects users to `competitiontoolbox::ct_shiny()`.
