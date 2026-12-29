# Bertrand calibration benchmarks

Run the same script on two source trees in separate R sessions. The second run
compares economic results with the first and stops if differences exceed the
`1e-10` tolerance. Keep the two output paths distinct. The script uses the
development packages `pkgload` and `testthat`.

```sh
export ANTITRUST_SIZES=4,10,38,100,250
Rscript --vanilla benchmarks/calibration.R /path/to/base /tmp/before.rds
Rscript --vanilla benchmarks/calibration.R . /tmp/after.rds /tmp/before.rds
```

The default run covers 4, 10 and 38 products. Each product initially has
a separate owner. Market shares sum to 0.8. The two smallest products merge.
Single-product markup equations give the observed margins. The script
requires one passing stationarity check per active product at both stages.
It records calibrated parameters, costs, prices, quantities, shares, margins,
elasticities, diversion, producer surplus, compensating variation and
stationarity residuals.

Times are medians of seven evaluations after one warm-up. The script counts
calls to the default price solver separately. Internal retries within a call
do not increase that count. On builds with memory profiling, each byte count
is the total allocation reported by `Rprofmem` in one extra warmed call.
Peak memory use can differ.

## Comparison with cd1055b

R 4.6.2 on Linux gave identical recorded economic results in all ten cases.
The largest scaled stationarity residual was below `9.6e-9`. Each calibration
went from two solver calls to one. Each counterfactual still required one call.

| Demand | Products | Calibration ms before | After | Allocated kB before | After |
| --- | ---: | ---: | ---: | ---: | ---: |
| Logit | 4 | 6 | 6 | 25 | 22 |
| CES | 4 | 8 | 11 | 26 | 22 |
| Logit | 10 | 6 | 5 | 232 | 208 |
| CES | 10 | 9 | 6 | 156 | 126 |
| Logit | 38 | 8 | 12 | 3266 | 2933 |
| CES | 38 | 9 | 10 | 2192 | 1752 |
| Logit | 100 | 15 | 13 | 20930 | 18983 |
| CES | 100 | 19 | 15 | 13333 | 10767 |
| Logit | 250 | 73 | 104 | 127519 | 116068 |
| CES | 250 | 133 | 99 | 79719 | 64628 |

Other checks ran concurrently, so individual timings varied. In particular,
250-product Logit took longer in this comparison. A follow-up measuring only
calibration on installed builds in reverse order on the second pass
gave medians of 89 and 74 ms for that case over 14 samples per build. The consistent gains were
one fewer solve and lower calibration allocations. Merger allocations were
unchanged across all ten markets.

## Aggregative Logit

Run `Rscript --vanilla benchmarks/aggregate.R` with the package installed.
The first exercise compares the existing `calcPrices()` and `calcPricesAG()`
interfaces on the same calibrated objects. Times exclude calibration.
The second compares one batch with 400 separate `logitAggregate()` calls.
The 400 markets share four portfolios with multiplicities 0–1, 0–1, 0–9
and 0–9. It checks equality of per-firm profits, including the empty market.

On Linux with R 4.5.0 and antitrust 1.0.1.9028, elapsed milliseconds per
call were medians of three sets of ten calls after warming up.

| Market | Products | Base default | Base AG | Post default | Post AG |
| --- | ---: | ---: | ---: | ---: | ---: |
| Input | 5 | 1.3 | 1.3 | 5.6 | 1.6 |
| Input | 10 | 0.7 | 1.3 | 4.4 | 1.4 |
| Input | 25 | 1.3 | 1.9 | 8.0 | 1.2 |
| Output | 5 | 0.6 | 0.9 | 3.1 | 1.0 |
| Output | 10 | 0.6 | 1.0 | 3.8 | 1.3 |
| Output | 25 | 0.9 | 1.4 | 10.9 | 1.5 |

The largest post-merger absolute price difference was 7.72e-9.
The batch took 3 ms versus 700 ms serially (medians of five runs).
That comparison measures batching, including avoided setup costs.
The baseline results favor keeping the default. Timing varies by host,
starting point and market. These examples cover open, unconstrained
flat Logit with full ownership. They provide no performance evidence
for other demand systems or for partial ownership.
