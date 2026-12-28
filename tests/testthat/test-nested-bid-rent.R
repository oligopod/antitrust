# Bid i wins with a gap above y iff it still wins after a common score
# penalty y on its whole portfolio. Differentiate the expected maximum
# numerically with respect to i's own value to get that win probability.
bid_gap_reference <- function(s, nests, sigma, owner, a) {
  mass <- ave(s, nests, FUN = sum)
  v <- (log(mass) + sigma[nests] * log(s / mass)) / a
  vapply(seq_along(s), function(i) {
    maximum <- function(y, change) {
      value <- v
      value[i] <- value[i] + change
      penalized <- matrix(value, length(value), length(y)) -
        outer(owner == owner[i], y)
      total <- 1 - sum(s)
      for (g in unique(nests)) {
        z <- penalized[nests == g, , drop = FALSE]
        total <- total + colSums(exp(a * z / sigma[g]))^sigma[g]
      }
      log(total) / a
    }
    prob <- function(y) (maximum(y, 1e-5) - maximum(y, -1e-5)) / 2e-5
    integrate(prob, 0, 40 / a, abs.tol = 1e-9)$value / s[i]
  }, numeric(1))
}

test_that("averaging rents across nests distorts calibration and conditional payments", {
  s <- c(.07, .11, .10, .25, .27)
  p <- c(2, 2.1, 2.2, 2.3, 2.4)
  g <- c(1, 1, 1, 2, 2)
  sigma <- c(.55, .83)
  a <- 2.5
  before <- c(1, 1, 3, 1, 5)
  after <- c(1, 1, 1, 1, 5) # no rival left in the first nest
  m <- bid_gap_reference(s, g, sigma, before, a)
  n <- bid_gap_reference(s, g, sigma, after, a)
  expect_gt(abs(m[1] - m[4]), .1)
  expect_equal(m[1], m[2], tolerance = 1e-7)
  for (output in c(TRUE, FALSE)) {
    z <- auction2nd.logit.nests(prices = p, shares = s, margins = m,
      nests = g, ownerPre = outer(before, before, "==") * 1, ownerPost = after,
      constraint = FALSE, output = output)
    sign <- if (output) 1 else -1
    expect_equal(unname(z@slopes$alpha), -sign * a, tolerance = 1e-5)
    expect_equal(unname(z@slopes$sigma), sigma, tolerance = 1e-5)
    expect_equal(calcMargins(z), m, tolerance = 1e-5)
    expect_equal(calcMargins(z, FALSE), n, tolerance = 1e-5)
    expect_equal(unname(calcPrices(z, FALSE)), p + sign * (n - m), tolerance = 1e-5)
    # Removing the whole portfolio leaves the outside option and bid 5.
    gap <- -log(1 - sum(s) + .52 * (.27 / .52)^sigma[2]) / a
    expect_equal(sum(calcMargins(z, FALSE, exAnte = TRUE)[1:4]), gap, tolerance = 1e-5)
  }
})

test_that("narrow auction nests retain bids when uncentered score weights overflow", {
  s <- c(.07, .11, .10, .25, .27)
  g <- c(1, 1, 1, 2, 2)
  mass <- ave(s, g, FUN = sum)
  sigma <- c(.0001, .7)
  loss <- -mass * expm1(sigma[g] * log1p(-s / mass))
  z <- auction2nd.logit.nests(shares = s, nests = g, margins = -log1p(-loss)/(2.5*s),
    ownerPre = 1:5, ownerPost = c(1,1,3,1,5), constraint = FALSE)
  expect_equal(as.numeric(calcShares(z)), s, tolerance = 1e-6)
  retained <- .2 + .28 * (.10/.28)^sigma[1] + .52 * (.27/.52)^sigma[2]
  expected <- -log(retained)/2.5
  expect_equal(sum(calcMargins(z, FALSE, exAnte = TRUE)[c(1,2,4)]),
               expected, tolerance = 1e-6)
  # A score handicap can drive one active bid below floating-point
  # resolution. Treating it as an exit would change competing payments.
  z@mcDelta[1] <- .5
  expect_error(calcMargins(z, FALSE), "active bid with zero")
  z@mcDelta[1:3] <- 500
  expect_error(calcMargins(z, FALSE), "active bid with zero")
})

test_that("fractional auction ownership cannot silently imply bid-level conditioning", {
  s <- c(.1,.18,.25,.27)
  g <- c(1,1,2,2)
  mass <- ave(s, g, FUN = sum)
  loss <- mass * (1 - (1-s/mass)^.65)
  owner <- diag(4)
  owner[1,3] <- owner[3,1] <- .2
  owner[1,1] <- owner[3,3] <- .8
  expect_warning(z <- auction2nd.logit.nests(shares = s, nests = g,
    margins = -log1p(-loss)/(2.5*s), ownerPre = 1:4, ownerPost = owner),
    "weighted portfolio approximation")
  # The historical weighted calculation uses the within-nest stakes.
  weighted_loss <- mass * (1 - (1 - diag(owner) * s/mass)^.65)
  expected <- -log1p(-drop(owner %*% (weighted_loss/diag(owner)))) / (2.5 * drop(owner %*% s))
  expect_equal(calcMargins(z, FALSE), expected, tolerance = 1e-5)
})
