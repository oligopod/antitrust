# A. ALM inputs are conditional on purchase. Fitted inside mass excludes
# the recovered outside option, including when constructors start at one.
test_that("outside mass survives validation across auction, bargaining and quantity fits", {
  p <- c(2, 2.5, 3)
  s <- c(.55, .30, .15)
  actual <- .75 * s
  power <- c(.2, .4, .6)
  pre <- LETTERS[1:3]
  post <- c("A", "A", "C")
  # Single-product margins for gamma = 4 or alpha = -1.5.
  cournot <- 1/4 + 3 * (1 + 1/3) * actual / (4 * (1 + 4/3))
  auction <- 1 - (1 - actual)^(1/3)
  ces <- (1 - power) / (4 - 3 * actual)
  logit <- -log1p(-actual) /
    (power / (1 - power) * actual / (1 - actual) - log1p(-actual)) /
    (1 - actual) / 1.5 / p
  fits <- list(
    ces.cournot.alm(p, s, cournot, ownerPre = pre, ownerPost = post, parmsStart = c(4, .25)),
    auction2nd.ces.alm(p, s, auction, ownerPre = pre, ownerPost = post),
    bargaining.ces.alm(p, s, ces, ownerPre = pre, ownerPost = post,
                       bargpowerPre = power, parmsStart = c(3, .4)),
    bargaining.logit.alm(p, s, logit, ownerPre = pre, ownerPost = post,
                         bargpowerPre = power, parmsStart = c(-1.5, .25))
  )
  for (fit in fits) {
    expect_lt(abs(fit@shareInside - .75), .001)
    expect_true(validObject(fit))
    fit@shareInside <- 1.1
    expect_error(validObject(fit))
  }
})

test_that("Logit auction cost units are visible before and during a price simulation", {
  shares <- c(.15, .20, .25, .20)
  owner <- c("A", "A", "B", "C")
  q <- ave(shares, owner, FUN = sum)
  fit <- calibrate("logit", "auction2nd", prices = rep(10, 4), shares = shares,
                   margins = -log1p(-q) / (2.5 * q), ownerPre = owner,
                   labels = LETTERS[1:4], insideSize = 100)
  caps <- model_capabilities(fit)
  expect_match(caps$reason[caps$operation == "costs"], "currency per unit")
  expect_message(z <- simulate(fit, counterfactual(costs = c(A = -.1))),
                 "additive cost changes")
  expect_equal(unname(calcMC(z, FALSE) - calcMC(z, TRUE)), c(-.1, 0, 0, 0))
})

test_that("partial auction prices cannot discard elasticity or observed dollar margins", {
  priced <- function(margins, elasticity = NA_real_, last = NA_real_) {
    auction2nd.logit.alm(prices = c(10, 10, 10, last), shares = c(.4, .3, .2, .1),
      margins = margins, ownerPre = c("A", "B", "C", "C"),
      ownerPost = c("A", "A", "C", "C"), mktElast = elasticity)
  }
  expect_error(priced(rep(2.5, 4), last = Inf), "finite or NA")
  expect_error(priced(rep(2.5, 4)), "positive price for each observed")
  expect_error(priced(c(2.5, 2.5, 2.5, NA), -1), "all prices")
})
