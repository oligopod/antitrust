# antitrust

Would a merger raise prices? How much would production costs have to fall to protect consumers? Could a new competitor do more?

`antitrust` is an R package for comparing mergers, entry, exit, changes in product quality and cost savings. Fit a market once and compare each proposal with the same starting point. Models let firms set prices, choose quantities, bargain or bid for contracts.

## Installation

Run this in a fresh R session.

```r
install.packages("antitrust", repos = c(
  oligopod = "https://oligopod.r-universe.dev",
  CRAN = "https://cloud.r-project.org"
))
```

[Install the ioverse packages together](https://oligopod.github.io/ioverse/#install-from-r-universe)

## Would a 10% cost saving offset a merger?

A buys B. Each of the three firms sells one product. If A raises its price, some customers switch to B. After the merger, A earns a profit on those sales.

Suppose buyers choose among the products using Logit demand, and firms compete by setting prices. The three products reach 80% of potential buyers. The other 20% buy none of them. Fit demand and costs using prices, shares and margins, then simulate the deal with and without a 10% cut in B’s marginal cost.

```r
fit <- antitrust::calibrate(
  "logit", "bertrand",
  prices = c(2, 2.2, 2.5), shares = c(.35, .25, .20),
  margins = c(.40, .35, .30), ownerPre = c("A", "B", "C"),
  labels = c("A", "B", "C"), insideSize = 100
)
owners <- c("A", "A", "C")
merger <- antitrust::simulate(fit, antitrust::counterfactual(ownership = owners))
savings <- antitrust::simulate(fit, antitrust::counterfactual(
  ownership = owners, costs = c(B = -.10)
))
data.frame(
  product = c("A", "B", "C"),
  mergerPct = round(100 * antitrust::calcPriceDelta(merger), 1),
  withSavingsPct = round(100 * antitrust::calcPriceDelta(savings), 1)
)
```

B’s predicted price increase falls from **15.6% to 10.2%**, while A’s rises from **11.4% to 12.8%**. The merged firm now earns more on sales that switch to B. A cost saving on one product can strengthen the incentive to raise another product’s price.

[Follow the full example through entry and consumer welfare](https://oligopod.github.io/antitrust/articles/Workflow.html) · [Compare scenarios](https://oligopod.github.io/antitrust/reference/compare.html)

## Explore real cases

- [Pennzoil and Quaker State](https://oligopod.github.io/antitrust/reference/motorOil.html). How well do two estimates of price sensitivity predict what happened to motor oil prices relative to store brands?
- [Philadelphia National Bank and Girard](https://oligopod.github.io/antitrust/reference/pnb.html). Estimated annual depositor losses are **$2.8 million** if both accounts remain, **$11.9 million** if one account matches PNB’s quality and **$2.4 million** if one higher-quality account draws as much in deposits as both together at a common rate.

[Browse all case studies](https://oligopod.github.io/ioverse/case-studies.html)

## Check a result

Use `antitrust::supportedModels()` to see which combinations of demand and conduct the package supports. Compare fitted margins with your observations using `antitrust::calcDiagnostics(fit)`. Run `antitrust::checkEquilibrium(savings, level = "full")` to test the pricing equations and local profit incentives. These checks cannot establish that the assumptions describe your market.

[Economic models](https://oligopod.github.io/antitrust/articles/Models.html) · [Monte Carlo experiments](https://oligopod.github.io/antitrust/articles/MonteCarlo.html) · [Proofs and checks](https://oligopod.github.io/ioverse/lean/Evidence.html)

## Further reading

[Function reference](https://oligopod.github.io/antitrust/reference/index.html) · [Architecture](https://oligopod.github.io/antitrust/articles/Architecture.html) · [Migration guide](https://oligopod.github.io/antitrust/articles/Workflow.html#migrate-existing-scripts) · [Interactive app](https://oligopod.github.io/competitiontoolbox/articles/gui-to-r-merger.html) · [Report a problem](https://github.com/oligopod/antitrust/issues)
