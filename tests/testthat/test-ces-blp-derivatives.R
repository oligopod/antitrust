# A reversed input-market moment can double a simulated markdown.
test_that("input CES fits a consistent supply elasticity and keeps the merger prediction", {
  s <- c(.35, .25, .20)
  fit <- function(e) ces(c(2, 2.2, 2.5), s, 1 / (6 * (1 - s) - s),
    ownerPre = 1:3, ownerPost = c(1, 1, 3), output = FALSE, insideSize = 100, mktElast = e)
  base <- fit(NA_real_)
  expect_equal(unname(elast(base, market = TRUE)), .4, tolerance = 1e-4)
  adjusted <- fit(.4)
  expect_equal(unname(adjusted@slopes$gamma), -6, tolerance = 1e-4)
  expect_equal(adjusted@pricePost, base@pricePost, tolerance = 1e-4)
})

# A baseline inside-share normalization is no longer valid after merger.
test_that("nested CES aggregate follows a proportional change at post-merger prices", {
  o <- suppressWarnings(ces.nests(c(2, 2.2, 2.5), c(.35, .25, .20), c(.4, .35, .3),
    ownerPre = 1:3, ownerPost = c(1, 1, 3), nests = c(1, 1, 2),
    parmsStart = c(2, 4), insideSize = 100, priceOutside = 1.2))
  total <- function(h) {
    o@pricePost <- o@pricePost * exp(h)
    log(sum(calcQuantities(o, FALSE)))
  }
  expect_equal(unname(elast(o, FALSE, market = TRUE)),
    (total(1e-5) - total(-1e-5)) / 2e-5, tolerance = 1e-7)
})

.blp_elasticity_case <- function(last) {
  specify("blp", "bertrand", prices = c(2, 2.2, 2.5), ownerPre = 1:3,
    insideSize = 100, parameters = list(alpha = -1.5, sigma = .2, draws = c(-1, 1),
    drawWeights = c(.25, .75), meanval = c(.2, .1, last)))
}

# A share floor can turn a positive implied cost into a large negative one.
test_that("BLP keeps the log slope and cost of a low-share product", {
  fit <- .blp_elasticity_case(-26)
  log_share <- function(h) {
    m <- fit@model
    m@pricePre[3] <- m@pricePre[3] * exp(h)
    log(unname(calcShares(m, TRUE)[3]))
  }
  e <- (log_share(1e-5) - log_share(-1e-5)) / 2e-5
  expect_equal(unname(elast(fit)[3, 3]), e, tolerance = 1e-7)
  expect_equal(unname(calcMC(fit)[3]), 2.5 * (1 + 1/e), tolerance = 1e-7)
})

# Dropping the matrix dimension used to break the last surviving product.
test_that("BLP aggregate equals the only active product's elasticity after exit", {
  a <- simulate(.blp_elasticity_case(-.1), counterfactual(exit = 2:3))
  expect_equal(unname(elast(a, FALSE, market = TRUE)), unname(elast(a, FALSE)[1, 1]))
})

# Prices of previously exited products are NA and cannot enter active derivatives.
test_that("carrying a BLP exit forward preserves the active elasticity matrix", {
  path <- simulate(.blp_elasticity_case(-.1),
    add_step(counterfactual(exit = 2L), costs = c(-.01, 0, -.01)))
  a <- path@results[[1]]
  b <- path@results[[2]]
  expect_equal(elast(b, TRUE), elast(a, FALSE))
  expect_equal(elast(b, TRUE, market = TRUE), elast(a, FALSE, market = TRUE))
})

# Quantity setters use the inverse elasticity matrix in their margin equations.
test_that("CES input Cournot calibration uses the same aggregate supply moment", {
  s <- c(.35, .25, .2)
  elasticity <- diag(6, 3) - matrix(7 * s, 3, 3, byrow = TRUE)
  fit <- ces.cournot(c(2, 2.2, 2.5), s, diag(solve(elasticity)),
    ownerPre = 1:3, ownerPost = c(1, 1, 3), output = FALSE,
    insideSize = 100, mktElast = .4)
  expect_equal(unname(fit@slopes$gamma), -6, tolerance = 1e-4)
})
