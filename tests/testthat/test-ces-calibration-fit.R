test_that("currency units cannot hide CES margin discrepancies or reverse the beer savings result", {
  run <- function(k) {
    fit <- qa_capture(with(beer, calibrate("ces", "bertrand",
      prices = k * prices, shares = revenueShares, margins = margins,
      ownerPre = ownerPre, labels = product, insideSize = k * 100)),
      "beer CES fit")
    expect_length(fit$warnings, 1L)
    expect_match(fit$warnings, "CES calibration fit.*margin.*percentage points")
    # The post-merger first-order conditions need not share the calibration error.
    effects <- vapply(c(0, -.05), function(cut) {
      deal <- simulate(fit$value, counterfactual(ownership = beer$ownerPost,
        costs = ifelse(beer$product %in% c("BUD", "OLD STYLE"), cut, 0)))
      check <- checkEquilibrium(deal)
      status <- check$status[check$stage == "post" & check$check == "stationarity"]
      expect_equal(status, rep("pass", nrow(beer)))
      calcPriceDelta(deal)[match(c("BUD", "OLD STYLE"), beer$product)]
    }, numeric(2))
    list(gamma = coef(fit$value)$gamma, warnings = fit$warnings, effects = effects)
  }
  original <- run(1)
  rescaled <- run(1000)
  expect_identical(rescaled$warnings, original$warnings)
  expect_equal(rescaled$gamma, original$gamma, tolerance = 1e-8)
  expect_equal(rescaled$effects, original$effects, tolerance = 1e-6)
  expect_true(all(original$effects[, 1] > 0))
  expect_gt(original$effects[1, 2], 0)
  expect_lt(original$effects[2, 2], 0)
})

test_that("CES fit diagnostics preserve the historical margin weighting and ignore missing margins", {
  # Equal shares imply a common margin. The fitted margin minimizes
  # (m - .40)^2 + (m - .50)^2 / 4, so m = .42. Missing margins
  # contribute neither weight nor error to the diagnostic.
  fit <- qa_capture(calibrate("ces", "bertrand", prices = c(1, 2, 3),
    shares = rep(.2, 3), margins = c(.4, .5, NA), ownerPre = 1:3,
    insideSize = 100), "CES margin weighting")
  expect_equal(unname(coef(fit$value)$gamma), (1 / .42 - .2) / .8, tolerance = 1e-5)
  expect_match(fit$warnings, "margin.*5[.]83 percentage points")
  expect_no_warning(calibrate("ces", "bertrand", prices = c(1, 2, 3),
    shares = rep(.2, 3), margins = c(.4, .4, NA), ownerPre = 1:3,
    insideSize = 100))
})
