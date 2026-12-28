test_that("flat CES fits retained portfolio margins in both conduct models", {
  # At gamma = 3 and shares of .2, the first firm keeps .3 of expenditure.
  # Its effective portfolio shares are .3 / .5 and .3 / 1 for products 1 and 2.
  portfolio <- c(.6, .3, .2)
  targets <- list(
    cournot = 1/3 + 2 * portfolio / (3 * (0.6 + 3 * 0.4)),
    bargaining = .5 * (1/3 + 2 * portfolio / (3 * (3 - 2 * c(.4, .4, .2))))
  )
  for (conduct in names(targets)) {
    margins <- targets[[conduct]]
    expect_no_warning(fit <- calibrate("ces", conduct, prices = rep(1, 3),
      shares = rep(.2, 3), margins = margins, ownerPre = c(1, 1, 2),
      revenueRetentionPre = c(.5, 1, 1), insideSize = 100))
    expect_equal(unname(coef(fit)$gamma), 3, tolerance = 1e-4)
    expect_equal(unname(calcMargins(fit)), margins, tolerance = 1e-4)
    if (conduct == "bargaining") {
      expect_equal(unname(calcMarginsAG(fit@model)), margins, tolerance = 1e-4)
      active <- c(TRUE, TRUE, FALSE)
      for (pre in c(TRUE, FALSE)) {
        prices <- calcPricesAG(fit@model, pre = pre, subset = active)
        markups <- calcMarginsAG(fit@model, pre = pre, level = TRUE, subset = active)
        expect_equal(unname(markups[active]),
                     unname((prices - fit@model@mcPre)[active]), tolerance = 1e-6)
      }
    }
  }
})
