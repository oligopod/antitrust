test_that("nested score welfare recomputes the best alternative after exit and cost shocks", {
  # At fixed costs an ownership-only change cannot detect use of the flat
  # inclusive value. Independently remove each portfolio from each state.
  s <- c(.07, .11, .10, .25, .27)
  g <- c(1, 1, 1, 2, 2)
  S <- c(.28, .52)
  sigma <- .65
  a <- 2.5
  loss <- S[g] * (1 - (1 - s / S[g])^sigma)
  m <- -log1p(-loss)/(a*s)
  post <- c(1, 1, 3, 1, 5)
  surplus <- function(owner, available, shock) {
    weight <- (S[g]/.2)^(1/sigma) * s/S[g] * exp(shock/sigma)
    score <- function(keep) {
      mass <- sum(weight[keep & g == 1])^sigma + sum(weight[keep & g == 2])^sigma
      log(1 + mass)/a
    }
    best <- score(available)
    rent <- vapply(unique(owner[available]), function(f)
      best - score(available & owner != f), numeric(1))
    best - sum(rent)
  }
  for (output in c(TRUE, FALSE)) {
    x <- auction2nd.logit.nests(prices = 2:6, shares = s, margins = m, nests = g,
      ownerPre = 1:5, ownerPost = post, output = output)
    slope <- if (output) -a else a
    for (exit in c(FALSE, TRUE)) {
      x@subset <- c(rep(TRUE, 4), !exit)
      x@mcDelta <- c(rep(0, 4), if (exit) 0 else .25)
      expected <- surplus(1:5, rep(TRUE, 5), numeric(5)) -
        surplus(post, x@subset, slope*x@mcDelta)
      expect_equal(as.numeric(CV(x)), expected, tolerance = 1e-5)
    }
    # The outside alternative and all bids move together. Probabilities
    # stay fixed, but the common change affects the non-bidding side.
    x@subset[] <- TRUE
    x@ownerPost <- x@ownerPre
    x@mcDelta[] <- x@priceOutside <- .125
    expect_equal(as.numeric(CV(x)), if (output) .125 else -.125, tolerance = 1e-6)
  }
})
