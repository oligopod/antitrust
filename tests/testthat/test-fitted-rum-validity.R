.fitted_rum_validity_wrapper <- function(fit, target) {
  model <- fit@model
  values <- lapply(slotNames(model), function(name) slot(model, name))
  names(values) <- slotNames(model)
  values$parmsStart <- c(-1, .2)
  if (identical(target, "LogitCapALM")) {
    values$capacitiesPre <- values$capacitiesPost <- rep(Inf, length(model@shares))
  }
  suppressWarnings(do.call(new, c(list(Class = target), values)))
}

test_that("omitting the market scale permits reuse of fitted Logit and CES results", {
  args <- list(prices = c(2, 2.2, 2.5), shares = c(.35, .25, .2),
               margins = c(.4, .35, .3), ownerPre = LETTERS[1:3])
  owners <- c("A", "A", "C")
  for (demand in c("logit", "ces")) {
    result <- qa_value(do.call(get(demand), c(args, list(ownerPost = owners))),
                       paste("legacy", demand, "without inside size"))
    fit <- qa_value(do.call(calibrate, c(list(demand, "bertrand"), args)),
                    paste("calibrated", demand, "without inside size"))
    simulated <- simulate(fit, owners)
    for (model in list(result, fit@model, simulated)) {
      expect_identical(model@insideSize, NA_real_)
      expect_identical(model@mktSize, NA_real_)
      expect_true(qa_value(validObject(model), paste("unscaled", demand, "validity")))
    }
    subclass <- setClass(paste0("Unscaled", class(result)), contains = class(result),
                         where = new.env())
    wrapped <- subclass(simulated)
    expect_true(validObject(wrapped))
    expect_equal(calcShares(wrapped, pre = FALSE), calcShares(simulated, pre = FALSE))
  }
})

test_that("an unscaled Logit ALM fit keeps its identified outside share", {
  fit <- calibrate("logit", "bertrand", variant = "alm",
                   prices = c(2, 2.2, 2.5), shares = c(.4, .35, .25),
                   margins = c(.4, .35, .3), ownerPre = LETTERS[1:3])
  result <- simulate(fit, c("A", "A", "C"))
  expect_lt(result@shareInside, 1)
  expect_identical(result@insideSize, NA_real_)
  expect_true(validObject(result))
})

test_that("invalid supplied market scales are distinct from an omitted scale", {
  args <- list(prices = c(2, 2.2, 2.5), shares = c(.35, .25, .2),
               margins = c(.4, .35, .3), ownerPre = LETTERS[1:3],
               ownerPost = c("A", "A", "C"))
  for (size in list(-1, 0, Inf, NaN, numeric(0), c(1, 2))) {
    expect_error(do.call(logit, c(args, list(insideSize = size))), "'insideSize'")
  }
  model <- do.call(logit, c(args, list(insideSize = 100)))
  for (size in list(-1, 0, Inf, NaN, NA_real_, numeric(0), c(1, 2))) {
    model@mktSize <- size
    expect_error(validObject(model), "'mktSize'")
  }
})

test_that("Logit extensions can store a separate size for each market", {
  model <- logit(prices = c(2, 2.2, 2.5), shares = c(.35, .25, .2),
                 margins = c(.4, .35, .3), ownerPre = LETTERS[1:3],
                 ownerPost = c("A", "A", "C"))
  expect_identical(model@insideSize, NA_real_)
  expect_identical(model@mktSize, NA_real_)
  expect_true(validObject(model))
  expect_true(.has_fitted_rum_state(model))

  multi_market <- setClass("MultiMarketSizeTestLogit", contains = "Logit",
                           where = new.env())
  sizes <- c(north = 100, south = 125)
  result <- multi_market(model, mktSize = sizes)
  expect_true(validObject(result))
  expect_identical(result@mktSize, sizes)
  expect_false(.has_fitted_rum_state(result))

  for (size in c(-1, 0, Inf, NaN, NA_real_)) {
    result@mktSize <- c(100, size)
    expect_error(validObject(result), "'mktSize'")
  }
})

test_that("fitted ALM wrappers retain known normalization and demand", {
  cases <- list(
    list(demand = "logit", conduct = "bertrand", target = "LogitALM"),
    list(demand = "logit", conduct = "cournot", target = "LogitCournotALM"),
    list(demand = "ces", conduct = "bertrand", target = "CESALM"),
    list(demand = "logit", conduct = "bertrand", target = "LogitCapALM"),
    list(demand = "logit", conduct = "auction2nd", target = "Auction2ndLogitALM")
  )
  for (case in cases) {
    parameters <- if (case$demand == "ces") {
      list(gamma = 3, alpha = .4, meanval = c(1, .8, 1.2))
    } else list(alpha = -1.5, meanval = c(1, .8, 1.2))
    source <- suppressWarnings(specify(
      case$demand, case$conduct, prices = c(2, 2.2, 2.5),
      parameters = parameters, ownerPre = c("A", "B", "C"),
      insideSize = 100
    ))
    expect_false(isTRUE(all.equal(source@model@shareInside, 1)))
    target <- .fitted_rum_validity_wrapper(source, case$target)
    expect_true(suppressWarnings(validObject(target)), info = case$target)
    expect_identical(target@shareInside, source@model@shareInside)
    expect_identical(target@slopes, source@model@slopes)
    expect_equal(calcShares(target), calcShares(source@model), tolerance = 1e-12)
    expect_equal(elast(target), elast(source@model), tolerance = 1e-12)

    ## Without fitted parameters, these remain calibration inputs and must
    ## satisfy the historical ALM inside-share marker.
    target@slopes <- list()
    expect_error(suppressWarnings(validObject(target)), "sum of 'shares' must equal 1")
  }
})

test_that("fitted single-product ALM state needs no identifying margin pair", {
  source <- suppressWarnings(specify(
    "logit", "bertrand", prices = 2,
    parameters = list(alpha = -1.5, meanval = 1),
    ownerPre = "A", insideSize = 100
  ))
  expect_false(isTRUE(all.equal(source@model@shareInside, 1)))
  target <- .fitted_rum_validity_wrapper(source, "LogitALM")
  expect_true(suppressWarnings(validObject(target)))
  expect_equal(calcShares(target), calcShares(source@model), tolerance = 1e-12)
  target@slopes <- list()
  expect_error(suppressWarnings(validObject(target)), "At least 2 elements")
})

test_that("fitted RUM eligibility rejects invalid signs, bounds, sizes, and normalization", {
  source <- suppressWarnings(specify(
    "logit", "bertrand", prices = c(2, 2.2, 2.5),
    parameters = list(alpha = -1.5, meanval = c(1, .8, 1.2)),
    ownerPre = c("A", "B", "C"), insideSize = 100
  ))
  target <- .fitted_rum_validity_wrapper(source, "LogitALM")
  expect_true(.has_fitted_rum_state(target))

  bad_alpha <- target
  bad_alpha@slopes$alpha <- abs(bad_alpha@slopes$alpha)
  expect_false(.has_fitted_rum_state(bad_alpha))

  bad_inside_size <- target
  bad_inside_size@insideSize <- 0
  expect_false(.has_fitted_rum_state(bad_inside_size))

  bad_market_size <- target
  bad_market_size@mktSize <- NA_real_
  expect_false(.has_fitted_rum_state(bad_market_size))

  bad_shares <- target
  bad_shares@shares[1] <- 0
  expect_false(.has_fitted_rum_state(bad_shares))

  bad_norm <- target
  bad_norm@normIndex <- 0L
  expect_false(.has_fitted_rum_state(bad_norm))

  no_outside <- target
  no_outside@shares <- c(.3, .3, .4)
  no_outside@shareInside <- 1
  no_outside@normIndex <- 1L
  expect_true(.has_fitted_rum_state(no_outside))
  no_outside@normIndex <- NA_integer_
  expect_false(.has_fitted_rum_state(no_outside))

  bad_ces_output <- suppressWarnings(specify(
    "ces", "bertrand", prices = c(2, 2.2, 2.5),
    parameters = list(gamma = 3, alpha = .4, meanval = c(1, .8, 1.2)),
    ownerPre = c("A", "B", "C"), insideSize = 100
  ))
  bad_ces_output <- .fitted_rum_validity_wrapper(bad_ces_output, "CESALM")
  bad_ces_output@slopes$gamma <- 1
  expect_false(.has_fitted_rum_state(bad_ces_output))

  ces_input <- suppressWarnings(specify(
    "ces", "bertrand", prices = c(2, 2.2, 2.5),
    parameters = list(gamma = -1, alpha = .4, meanval = c(1, .8, 1.2)),
    ownerPre = c("A", "B", "C"), insideSize = 100,
    output = FALSE
  ))
  ces_input <- .fitted_rum_validity_wrapper(ces_input, "CESALM")
  expect_true(.has_fitted_rum_state(ces_input))
  ces_input@slopes$gamma <- 0
  expect_false(.has_fitted_rum_state(ces_input))
})
