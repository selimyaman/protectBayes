test_that("formula and explicit offsets add on the original response scale", {
  d <- example_data(); d$o <- seq_len(nrow(d)) / 10
  a <- protect_lasso(y ~ a + b + offset(o), d, offset = d$o,
                     draws = 30, warmup = 30, chains = 2)
  adjusted <- transform(d, y = y - o - o)
  b <- protect_lasso(y ~ a + b, adjusted, draws = 30, warmup = 30, chains = 2)
  expect_equal(a$beta, b$beta)
  expect_equal(a$sigma, b$sigma)
  expect_equal(a$design$offset, 2 * d$o)
  expect_equal(predict(a), predict(b) + 2 * d$o)
  expect_equal(predict(a, d[1:3,], offset = d$o[1:3]),
               predict(b, d[1:3,]) + 2 * d$o[1:3])
  expect_error(predict(a, d[1:3,]), "Supply offset")
  expect_equal(log_lik(a), log_lik(b))
  form_only <- protect_lasso(y ~ a + b + offset(o), d, draws = 4, warmup = 5, chains = 1)
  expect_equal(predict(form_only, d[1:3,]), predict(form_only)[1:3])
})

test_that("known Gaussian precisions match explicit whitening", {
  d <- example_data()
  x <- as.matrix(d[c("a", "b")]); w <- seq(0.5, 4, length.out = nrow(x))
  o <- sin(d$a)
  for (fit in list(protect_lasso, protect_elastic_net)) {
    f <- fit(x = x, y = d$y, offset = o, weights = w, intercept = FALSE,
             standardize = FALSE, draws = 50, warmup = 30, chains = 2)
    transformed <- fit(x = x * sqrt(w), y = (d$y - o) * sqrt(w),
                       intercept = FALSE, standardize = FALSE, draws = 50,
                       warmup = 30, chains = 2)
    expect_equal(f$beta, transformed$beta)
    expect_equal(f$sigma, transformed$sigma)
    mu <- posterior_epred(f)
    s <- outer(as.vector(f$sigma), 1 / sqrt(w))
    expected <- matrix(stats::dnorm(rep(d$y, each = nrow(mu)), as.vector(mu),
                       as.vector(s), log = TRUE), nrow(mu))
    expect_equal(log_lik(f), expected)
    set.seed(12)
    z <- matrix(rnorm(length(mu)), nrow(mu))
    expect_equal(posterior_predict(f, seed = 12), mu + z * s)
  }
})

test_that("weighted intercept matches the analytic conditional", {
  d <- example_data()
  w <- seq(0.4, 3, length.out = nrow(d))
  f <- protect_elastic_net(y ~ a + b, d, weights = w,
                            draws = 700, warmup = 250, chains = 2)
  stopifnot(isTRUE(all.equal(f$design$y_center, weighted.mean(d$y, w))))
  b <- protectBayes:::.flat_beta(f)
  x_center <- drop(crossprod(w / sum(w), as.matrix(d[c("a","b")])))
  z <- (b[,1] + drop(b[,2:3] %*% x_center) - weighted.mean(d$y, w)) *
    sqrt(sum(w)) / as.vector(f$sigma)
  expect_lt(abs(mean(z)), 0.12)
  expect_lt(abs(stats::sd(z) - 1), 0.12)
})

test_that("complete cases are recorded in both input paths and infinity still errors", {
  d <- example_data(); d$a[3] <- NA_real_; d$y[5] <- NA_real_
  w <- rep(1, nrow(d)); w[7] <- NA_real_
  o <- rep(0, nrow(d)); o[10] <- NA_real_
  keep <- setdiff(seq_len(nrow(d)), c(3,5,7,10))
  m <- as.matrix(d[c("a", "b")])
  f <- protect_lasso(y ~ a+b, d, weights = w, offset = o, na.action = na.omit,
                     draws = 8, chains = 1, warmup = 10)
  g <- protect_lasso(x = m, y = d$y, weights = w, offset = o, na.action = "na.exclude",
                     draws = 8, chains = 1, warmup = 10)
  h <- protect_lasso(y ~ a+b, d[keep,], draws = 8, chains = 1, warmup = 10)
  expect_equal(f$beta, h$beta)
  expect_equal(g$beta, h$beta)
  expect_equal(as.integer(g$design$na_action), c(3,5,7,10))
  expect_equal(which(is.na(fitted(g))), c(3,5,7,10))
  expect_equal(which(is.na(residuals(g))), c(3,5,7,10))
  expect_equal(unname((fitted(g) + residuals(g))[keep]), d$y[keep])
  expect_length(fitted(f), length(keep))
  expect_equal(unname(f$design$response), d$y[keep])
  expect_error(protect_lasso(y ~ a+b, d), "missing")
  expect_error(protect_lasso(y ~ a+b, d[keep,], weights = rep(0, length(keep))), "strictly positive")
  d$a[4] <- Inf
  expect_error(protect_lasso(y ~ a+b, d, na.action = na.omit), "finite")
})

test_that("CV excludes incomplete observations and evaluates weighted held-out errors", {
  d <- example_data(27); d$o <- d$a / 10
  w <- seq(0.5, 3, length.out = nrow(d)); w[8] <- NA_real_
  d$y[5] <- NA_real_; d$b[9] <- NA_real_
  ids <- rep(1:3, length.out = nrow(d))
  cv <- suppressWarnings(cv_protect(y ~ a+b+offset(o), d, weights = w,
    offset = rep(0.4, nrow(d)), na.action = na.omit, fold_id = ids,
    grid = data.frame(lasso = c(.5, 1), ridge = c(1, 1)),
    draws = 20, warmup = 20, chains = 2))
  keep <- setdiff(seq_len(nrow(d)), c(5,8,9))
  expect_equal(which(is.na(cv$predictions)), c(5,8,9))
  expect_equal(cv$scores$mse[cv$best],
               stats::weighted.mean((cv$predictions[keep] - d$y[keep])^2, w[keep]))
  expect_equal(cv$fit$design$n, length(keep))
})
