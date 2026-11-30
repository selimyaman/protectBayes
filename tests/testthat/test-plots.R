test_that("coefficient figures preserve estimates, matching intervals and protection roles", {
  d <- example_data()
  f <- protect_lasso(y ~ a + b, d, protected = "a",
                    draws = 20, warmup = 15, chains = 2)
  z <- protectBayes:::.pb_interval_data(f, 0.9, c("b", "(Intercept)", "a"))
  expect_identical(z$term, c("b", "(Intercept)", "a"))
  expect_identical(z$group, c("Exploratory", "Intercept", "Protected"))
  s <- suppressWarnings(summary(f, level = 0.9))
  j <- match(z$term, s$term)
  expect_equal(z$center, s$mean[j])
  expect_equal(z$lo, s$lower[j])
  expect_equal(z$hi, s$upper[j])
  expect_true(all(z$lo <= z$mid_lo & z$mid_hi <= z$hi))
  expect_error(protectBayes:::.pb_interval_data(f, 0.9, "not a coefficient"), "Unknown terms")
})

test_that("prediction plot data uses response-scale and predictive distributions", {
  x <- matrix(c(-1, 0, 1, 2, 1, 0), ncol = 1)
  f <- protect_elastic_net(x = x, y = c(1, 3, 5, 4, 3, 1),
    offset = rep(0.4, nrow(x)), weights = rep(1.2, nrow(x)),
    draws = 35, warmup = 20, chains = 2)
  nd <- matrix(c(2, -1, 0), ncol = 1)
  offset <- c(0.3, 0.2, -0.2)
  weights <- c(1.2, 2, 0.5)
  y <- c(4, NA_real_, 2)
  z <- protectBayes:::.pb_predict_data(f, nd, nd[,1], y, 0.9,
                  12, offset, weights, TRUE)
  inside <- predict(f, nd, interval = "credible", level = 0.9, offset = offset)
  outside <- predict(f, nd, interval = "prediction", level = 0.9,
                     seed = 12, offset = offset, weights = weights)
  expect_equal(z$index, nd[,1])
  expect_equal(z$observed, y)
  expect_equal(z$mean, unname(inside[, "fit"]))
  expect_equal(z$lo, unname(inside[, "lower"]))
  expect_equal(z$hi, unname(inside[, "upper"]))
  expect_equal(z$pred_lo, unname(outside[, "lower"]))
  expect_equal(z$pred_hi, unname(outside[, "upper"]))
  expect_error(protectBayes:::.pb_predict_data(f, nd, c(1,2), y, 0.9,
                  12, offset, weights, TRUE), "one finite value")
})

test_that("all plot types render, preserve caller state and do not overlay pages", {
  f <- protect_lasso(y ~ a + b, example_data(), protected = "a",
                    draws = 20, warmup = 10, chains = 2)
  d <- tempfile(fileext = ".pdf")
  grDevices::pdf(d, width = 8, height = 5, compress = FALSE)
  on.exit({
    grDevices::dev.off()
    unlink(d)
  }, add = TRUE)
  original <- graphics::par(c("mar", "mgp", "las", "tcl", "col", "fg"))
  set.seed(71)
  state <- .Random.seed
  expect_identical(plot(f, main = "Key coefficients", xlim = c(-5, 5)), f)
  expect_identical(plot(f, type = "prediction", observed = FALSE), f)
  expect_identical(plot(f, type = "trace", parameter = "sigma"), f)
  expect_identical(plot(f, type = "diagnostics", terms = c("beta:a", "sigma")), f)
  expect_identical(graphics::par(names(original)), original)
  expect_identical(.Random.seed, state)
  grDevices::dev.off()
  on.exit(unlink(d), add = FALSE)
  raw <- readBin(d, "raw", n = file.info(d)$size)
  expect_length(grepRaw("/Type /Page /", raw, fixed = TRUE, all = TRUE), 4L)
})

test_that("discrete response plots and minimal chains render on base graphics", {
  x <- matrix(c(-2, -1, 0, 1, 2, 3), ncol = 1)
  y <- c(0, 1, 1, 0, 1, 0)
  f <- protect_elastic_net(x = x, y = y, family = "binomial", draws = 1,
                          chains = 1, warmup = 2)
  d <- tempfile(fileext = ".pdf")
  grDevices::pdf(d, width = 8, height = 5)
  on.exit({
    grDevices::dev.off()
    unlink(d)
  }, add = TRUE)
  expect_identical(plot(f, type = "trace"), f)
  expect_identical(plot(f, type = "intervals", terms = "x1", level = 0.4), f)
  expect_identical(plot(f, type = "diagnostics"), f)
  expect_identical(plot(f, type = "prediction", index = as.Date("2024-01-01") + 1:6,
                        level = 0.8), f)
  p <- protect_lasso(x = x, y = y + 2, family = "poisson", draws = 10,
                    chains = 2, warmup = 10)
  expect_identical(plot(p, type = "prediction", index = x[,1]), p)
})
