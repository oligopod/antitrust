test_that("implicit designs advance the caller by one seed draw per market", {
    set.seed(7321)
    expected_seeds <- replicate(2L, sample.int(2147483646L, 1L))
    expected_state <- .Random.seed
    sample.int(2147483646L, 1L)
    state_after_failure <- .Random.seed

    set.seed(7321)
    first <- fake_market(cost_rule = "uniform")
    second <- fake_market(cost_rule = "uniform")
    expect_identical(c(first$design$seed, second$design$seed), expected_seeds)
    expect_identical(.Random.seed, expected_state)
    expect_false(identical(first$shares, second$shares))
    expect_identical(first, fake_market(cost_rule = "uniform", seed = expected_seeds[1]))
    expect_identical(second, fake_market(cost_rule = "uniform", seed = expected_seeds[2]))
    expect_identical(.Random.seed, expected_state)
    expect_error(fake_market(shares = c(1, 1, 1, 1)), "shares")
    expect_identical(.Random.seed, state_after_failure)
})

test_that("seeded designs preserve existing or absent caller RNG state on errors", {
    set.seed(961)
    before <- .Random.seed
    a <- fake_market(seed = 203)
    expect_identical(a, fake_market(seed = 203))
    expect_identical(.Random.seed, before)
    expect_error(fake_market(seed = 203, shares = c(1, 1, 1, 1)), "shares")
    expect_identical(.Random.seed, before)
    a <- simulate_markets(2, seed = 203)
    expect_identical(a, simulate_markets(2, seed = 203))
    expect_identical(.Random.seed, before)

    rm(".Random.seed", envir = .GlobalEnv)
    on.exit(assign(".Random.seed", before, envir = .GlobalEnv), add = TRUE)
    fake_market(seed = 203)
    expect_false(exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
    simulate_markets(2, seed = 203)
    expect_false(exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
    expect_error(simulate_markets(2, seed = 203, n_firms = 2,
                                  costs = c(1, -1, 3)),
                 "All.*generator attempts failed.*costs")
    expect_false(exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))

    market <- fake_market()
    expect_true(exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
    expect_identical(market, fake_market(seed = market$design$seed))
    rm(".Random.seed", envir = .GlobalEnv)
    batch <- simulate_markets(2)
    expect_true(exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
    expect_identical(batch, simulate_markets(2, seed = batch$diagnostics$base_seed))
})

test_that("implicit batches replay as distinct batches and consume one base seed even on error", {
    set.seed(522)
    expected_seeds <- replicate(3L, sample.int(2147483646L, 1L))
    expected_state <- .Random.seed

    set.seed(522)
    a <- simulate_markets(3)
    b <- simulate_markets(3)
    expect_identical(c(a$diagnostics$base_seed, b$diagnostics$base_seed),
                     expected_seeds[1:2])
    expect_false(identical(a$markets[[1]]$shares, b$markets[[1]]$shares))
    expect_identical(a, simulate_markets(3, seed = expected_seeds[1]))
    expect_identical(b, simulate_markets(3, seed = expected_seeds[2]))
    expect_error(simulate_markets(3, max_attempts = 2, n_firmss = 4),
                 "All.*generator attempts failed.*n_firmss")
    expect_identical(.Random.seed, expected_state)
})

test_that("adjacent batch seeds yield distinct markets and retry seeds stay assigned", {
    a <- simulate_markets(10, seed = 47)
    b <- simulate_markets(10, seed = 48)
    expect_length(intersect(a$seeds, b$seeds), 0L)
    expect_identical(a$markets, lapply(a$seeds, function(seed) fake_market(seed = seed)))
    expect_identical(b$markets, lapply(b$seeds, function(seed) fake_market(seed = seed)))

    rejected <- function(seed) NULL
    schedule <- simulate_markets(10, seed = 47, max_attempts = 3, generator = rejected)
    adjacent <- simulate_markets(10, seed = 48, max_attempts = 3, generator = rejected)
    all_seeds <- unlist(schedule$diagnostics$attempt_seeds)
    expect_length(unique(all_seeds), 30L)
    expect_length(intersect(all_seeds, unlist(adjacent$diagnostics$attempt_seeds)), 0L)
    expect_identical(a$seeds, vapply(schedule$diagnostics$attempt_seeds, `[[`, 1L, 1L))
    expect_equal(schedule$diagnostics$n_rejected, 10)
    expect_equal(schedule$diagnostics$n_failed, 0)

    retry <- simulate_markets(10, seed = 47, max_attempts = 2,
        realizer = function(market) {
            if (market$design$seed == a$seeds[1]) return(NULL)
            market
        })
    expect_identical(retry$diagnostics$attempt_seeds[[1]],
                     schedule$diagnostics$attempt_seeds[[1]][1:2])
    expect_identical(retry$markets[-1], a$markets[-1])
    expect_identical(retry$seeds[-1], a$seeds[-1])
    expect_identical(retry$seeds[1], schedule$diagnostics$attempt_seeds[[1]][2])
})

test_that("legacy batch offsets replay explicit designs, including retries and wraparound", {
    expect_identical(simulate_markets(3, seed = 7, seed_schedule = "legacy")$seeds,
                     8:10)
    batch <- simulate_markets(3, seed = 2147483645L, max_attempts = 2,
        seed_schedule = "legacy", generator = function(seed) {
            if (seed == 2147483646L) stop("generation failed")
            fake_market(seed = seed, n_firms = 2, n_products = c(1, 2))
        })
    expect_identical(batch$seeds, c(1L, 2L, 4L))
    expect_identical(batch$diagnostics$attempt_seeds,
                     list(c(2147483646L, 1L), 2L, 4L))
    expect_identical(batch$markets, lapply(c(1L, 2L, 4L), function(seed) {
        fake_market(seed = seed, n_firms = 2, n_products = c(1, 2))
    }))
})

test_that("generator failures and economic rejections have different batch diagnostics", {
    batch <- simulate_markets(3, seed = 7, max_attempts = 2, seed_schedule = "legacy",
        generator = function(seed) {
            if (seed %in% 10:11) stop("invalid generator setting")
            fake_market(mode = "primitives", n_firms = 1, seed = seed,
                        shares = c(.4, .6), alpha = -1,
                        price_level = if (seed == 9L) 5 else 1)
        }, realizer = function(market) realize_market(market, "logit"))
    d <- batch$diagnostics
    expect_equal(d$n_success, 1)
    expect_equal(d$n_rejected, 1)
    expect_equal(d$n_failed, 1)
    expect_equal(d$n_generator_errors, 2)
    expect_equal(d$rejection_rate, 1 / 3)
    expect_equal(batch$markets[[1]]$costs, 5 - 1 / (1 - c(.4, .6)))
    expect_null(batch$markets[[2]])
    expect_null(batch$markets[[3]])
    expect_match(d$rejection_reasons[[1]][["8"]], "negative marginal costs")
    expect_length(d$rejection_reasons[[2]], 0L)
    expect_match(d$rejection_reasons[[3]][["13"]], "negative marginal costs")
    expect_length(d$generator_error_reasons[[1]], 0L)
    expect_identical(d$generator_error_reasons[[2]],
                     c("10" = "invalid generator setting", "11" = "invalid generator setting"))
    expect_length(d$generator_error_reasons[[3]], 0L)
    expect_identical(batch$seeds, c(9L, 11L, 13L))
})

test_that("a combined CES Cournot generator rejects economically infeasible draws", {
    probe <- simulate_markets(8, seed = 47, reference_margin = .2)
    # Cournot gamma = (1 - s_ref) / (margin - s_ref) must exceed one.
    ref <- vapply(probe$markets, function(x) x$observed$reference_share, numeric(1))
    run <- function(margin) simulate_markets(8, generator = synthetic_market,
        seed = 47, demand = "ces", supply = "cournot", reference_margin = margin)
    mixed <- run(.2)
    expect_true(any(ref >= .2) && any(ref < .2))
    expect_identical(vapply(mixed$markets, is.null, logical(1)), ref >= .2)
    expect_equal(mixed$diagnostics$n_rejected, sum(ref >= .2))
    expect_equal(mixed$diagnostics$n_generator_errors, 0)
    none <- run(min(ref) / 2)
    expect_equal(none$diagnostics$n_rejected, 8)
    expect_equal(none$diagnostics$n_generator_errors, 0)
    expect_match(none$diagnostics$rejection_reasons[[1]], "reference margin")
})
