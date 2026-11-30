#' Bayesian Partially Protected Regression
#'
#' Multiple-chain posterior samplers for the BPL hierarchy and the fixed-penalty
#' BPEN prior. Protection is resolved by exact model-matrix column names or
#' complete formula term names. No predictor is silently discarded.
#'
#' @param formula Two-sided model formula, or NULL when supplying `x` and `y`.
#' @param data Data frame for the formula.
#' @param x Finite numeric predictor matrix; data frames must be all numeric.
#' @param y Numeric response vector: continuous for Gaussian, 0/1 for
#'   binomial, and nonnegative integers for Poisson.
#' @param protected Character vector of columns or formula terms to protect.
#'   A factor term protects all its encoded contrast columns.
#' @param draws Number of retained draws per chain (after warmup and thinning).
#' @param warmup Number of initial iterations discarded per chain.
#' @param chains Number of independent chains.
#' @param thin Retain every `thin`th post-warmup iteration. Default 1.
#' @param seed Integer seed or NULL. A supplied seed restores the caller's RNG.
#' @param standardize Scale predictors by training sample standard deviations.
#'   Priors apply on this scale. Coefficients are returned on the original scale.
#' @param intercept Include an intercept in matrix mode. Formula mode follows
#'   the formula. The intercept has a flat prior for Gaussian fits and a
#'   proper normal prior for binomial or Poisson fits.
#' @param variance_prior Length-two positive vector: shape and scale of the
#'   inverse-gamma prior on residual variance. Default `c(2,1)` has mean 1;
#'   this is an explicit response-unit prior, not a universally weak choice.
#' @param lambda_prior Positive shape and rate of the Gamma prior on the BPL
#'   global squared Lasso rate. Only unprotected local variances update it.
#' @param protected_rate Positive fixed exponential rate for protected BPL
#'   local variances. Default 1 reproduces the papers' Gamma(1,1) variance prior.
#' @param lasso Nonnegative BPEN L1 **rate**, the reciprocal of Appendix 2's
#'   Laplace scale lambda1. Larger values imply stronger shrinkage.
#' @param ridge Nonnegative BPEN L2 precision. Its log-prior is
#'   `-ridge * beta^2 / 2` on unprotected coefficients.
#' @param protected_sd Positive BPEN normal prior standard deviation on
#'   protected coefficients, independent of residual variance. Defaults to
#'   100 for Gaussian and 2.5 for discrete likelihoods.
#'
#' @param offset Known additive offset on the linear-predictor scale, one
#'   value per input row. Formula fits may also use offset(); the two
#'   components are added if both are present.
#' @param weights Positive weights, one per input row. Gaussian weights are
#'   relative precisions, with conditional variance sigma^2 / weights.
#'   For binomial and Poisson they must be positive integers and represent
#'   replicated rows. Survey weights are not supported.
#' @param na.action Missing-data action. Defaults to stats::na.fail; use
#'   stats::na.omit or stats::na.exclude to fit complete cases. There is no
#'   imputation. With na.exclude, fitted values and residuals are padded
#'   with NA at omitted training positions.
#' @param family One of "gaussian" (default, identity link), "binomial"
#'   (logit; one Bernoulli trial per row), or "poisson" (log link).
#'   An R family object with one of these exact family/link pairs is accepted.
#' @param intercept_sd Positive standard deviation of the proper normal
#'   intercept prior for binomial or Poisson fits (at the centered design).
#'   It is not used for Gaussian fits.
#'
#' @details
#' `protect_lasso()` uses `beta[j] | v[j], s ~ N(0,s*v[j])`, with
#' `v[j] ~ Exp(lambda^2/2)` for unprotected columns and
#' `v[j] ~ Exp(protected_rate)` otherwise. Thus protection excludes a
#' coefficient from the learned global penalty, but retains fixed local
#' shrinkage. It does not guarantee less shrinkage or a nonzero interval.
#'
#' `protect_elastic_net()` uses a normalized prior proportional to
#' `exp(-lasso*abs(beta) - ridge*beta^2/2)` on unprotected coefficients and
#' `N(0,protected_sd^2)` on protected coefficients. Penalties are fixed,
#' making the normalizing constant independent of sampled parameters.
#' Setting `ridge=0` gives a residual-independent Bayesian Lasso; this is
#' different from the residual-scaled, hierarchical BPL model above.
#' Setting `lasso=0` gives ridge; at least one penalty must be positive if
#' any coefficient is unprotected. All-protected models are allowed.
#'
#' The Gaussian samplers integrate out a flat intercept during slope/variance
#' updates and then draw it conditionally. The proper variance prior makes even
#' constant-response data well-defined. In binomial and Poisson fits there is
#' no fitted residual scale. BPL uses the same hierarchical variance mixtures
#' with slope variance equal to the local variance, on the link scale. BPEN
#' uses its same fixed-penalty prior on the link scale. Both use coordinate-wise
#' stepping-out slice sampling for the coefficients, Gibbs draws for latent scales or rates,
#' and a proper normal intercept prior. The discrete model extensions are not
#' the Gaussian samplers from the cited papers. Inspect convergence diagnostics
#' and prior sensitivity before inference.
#'
#' @return A `protect_fit` object with original-scale `beta` draws
#'   (draw x chain x coefficient), Gaussian-only `sigma` draws, BPL `lambda` draws when
#'   identified, saved training design, sampler settings and chain seeds.
#' @references
#' Yaman, Atalan and Gill (2024), <doi:10.1016/j.electstud.2023.102730>.
#' Atalan, Yaman and Gill (2026), <doi:10.1080/02664763.2025.2559025>.
#' @examples
#' set.seed(4)
#' d <- data.frame(x = rnorm(40), z = rnorm(40))
#' d$y <- 3 + 2*d$x + rnorm(40)
#' fit <- protect_lasso(y ~ x + z, d, protected = "x",
#'                      draws = 50, warmup = 50, chains = 2)
#' coef(fit)
#' predict(fit, d[1:3, ])
#' en <- protect_elastic_net(y ~ x + z, d, protected = "x",
#'                           draws = 50, warmup = 50, chains = 2)
#' dim(posterior_predict(en, d[1:3, ], seed = 9))
#' @export
protect_lasso <- function(formula = NULL, data = NULL, x = NULL, y = NULL,
                          protected = character(), draws = 1000, warmup = 1000,
                          chains = 4, thin = 1, seed = 123, standardize = TRUE,
                          intercept = TRUE, variance_prior = c(2, 1),
                          lambda_prior = c(1, 0.1), protected_rate = 1,
                          offset = NULL, weights = NULL, na.action = stats::na.fail,
                          family = "gaussian", intercept_sd = 5) {
  .fit(formula, data, x, y, protected, draws, warmup, chains, thin, seed,
       standardize, intercept, variance_prior, "lasso", lambda_prior,
       protected_rate, 1, 0, 100, match.call(), offset, weights, na.action,
       family, intercept_sd)
}

#' @rdname protect_lasso
#' @export
protect_elastic_net <- function(formula = NULL, data = NULL, x = NULL, y = NULL,
                                protected = character(), draws = 1000, warmup = 1000,
                                chains = 4, thin = 1, seed = 123, standardize = TRUE,
                                intercept = TRUE, variance_prior = c(2, 1),
                                lasso = 1, ridge = 1, protected_sd = 100,
                                offset = NULL, weights = NULL, na.action = stats::na.fail,
                                family = "gaussian", intercept_sd = 5) {
  if (missing(protected_sd) && .family_name(family) != "gaussian") protected_sd <- 2.5
  .fit(formula, data, x, y, protected, draws, warmup, chains, thin, seed,
       standardize, intercept, variance_prior, "elastic_net", c(1, 0.1),
       1, lasso, ridge, protected_sd, match.call(), offset, weights, na.action,
       family, intercept_sd)
}

.fit <- function(formula, data, x, y, protected, draws, warmup, chains, thin,
                 seed, standardize, intercept, variance_prior, method,
                 lambda_prior, protected_rate, lasso, ridge, protected_sd, call,
                 offset, weights, na.action, family, intercept_sd) {
  family <- .family_name(family)
  .scalar(intercept_sd, "intercept_sd", 0, strict = TRUE)
  for (nm in c("draws", "chains", "thin")) .scalar(get(nm), nm, 1, integer = TRUE)
  .scalar(warmup, "warmup", 0, integer = TRUE)
  .scalar(warmup + draws * thin, "total iterations", 1, integer = TRUE)
  for (nm in c(if (family == "gaussian") "variance_prior", "lambda_prior")) {
    v <- get(nm)
    if (!is.numeric(v) || length(v) != 2L || any(!is.finite(v) | v <= 0))
      stop(nm, " must contain two positive finite parameters", call. = FALSE)
  }
  .scalar(protected_rate, "protected_rate", 0, strict = TRUE)
  .scalar(protected_sd, "protected_sd", 0, strict = TRUE)
  .scalar(lasso, "lasso", 0); .scalar(ridge, "ridge", 0)
  d <- .design(formula, data, x, y, protected, standardize, intercept,
               offset, weights, na.action, family)
  if (method == "elastic_net" && lasso == 0 && ridge == 0 && any(!d$protected))
    stop("At least one penalty must be positive for unprotected predictors", call. = FALSE)
  out <- .with_seed(seed, {
    seeds <- sample.int(.Machine$integer.max, chains)
    ans <- lapply(seeds, function(s) .with_seed(s, {
      if (family == "gaussian")
        .chain(d, draws, warmup, thin, method, variance_prior, lambda_prior,
               protected_rate, lasso, ridge, protected_sd)
      else
        .glm_chain(d, draws, warmup, thin, method, lambda_prior, protected_rate,
                   lasso, ridge, protected_sd, family, intercept_sd)
    }))
    list(ans = ans, seeds = seeds)
  })
  names_beta <- c(if (d$intercept) "(Intercept)", d$names)
  beta <- array(NA_real_, c(draws, chains, length(names_beta)),
                dimnames = list(NULL, paste0("chain", seq_len(chains)), names_beta))
  sigma <- if (family == "gaussian") matrix(NA_real_, draws, chains)
  lambda <- if (method == "lasso" && any(!d$protected)) matrix(NA_real_, draws, chains)
  for (k in seq_len(chains)) {
    beta[, k, ] <- out$ans[[k]]$beta
    if (!is.null(sigma)) sigma[, k] <- out$ans[[k]]$sigma
    if (!is.null(lambda)) lambda[, k] <- out$ans[[k]]$lambda
  }
  structure(list(beta = beta, sigma = sigma, lambda = lambda, design = d,
    method = method, family = family, call = call, chain_seeds = out$seeds,
    settings = list(draws = draws, warmup = warmup, chains = chains, thin = thin,
      seed = seed, variance_prior = variance_prior, lambda_prior = lambda_prior,
      protected_rate = protected_rate, lasso = lasso, ridge = ridge,
      protected_sd = protected_sd, intercept_sd = intercept_sd),
    provenance = list(package_version = as.character(utils::packageVersion("protectBayes")), R_version = R.version.string,
                      rng_kind = RNGkind())), class = "protect_fit")
}

.chain <- function(d, draws, warmup, thin, method, vp, lp, protected_rate,
                   lasso, ridge, protected_sd) {
  X <- d$X; y <- d$y; n <- d$n; p <- d$p; reg <- !d$protected
  w <- d$weights
  sw <- if (is.null(w)) n else sum(w)
  if (!is.null(w) && !all(w == 1)) {
    # Whiten the centred design for known relative observation precisions.
    root_w <- sqrt(w)
    X <- X * root_w
    y <- y * root_w
  }
  XX <- if (p <= n) crossprod(X) else NULL
  Xy <- drop(crossprod(X, y))
  beta <- stats::rnorm(p)
  s <- exp(stats::rnorm(1))
  lam2 <- stats::rgamma(1, lp[1], rate = lp[2])
  v <- rep(1, p)
  B <- matrix(NA_real_, draws, p + as.integer(d$intercept))
  S <- L <- numeric(draws)
  for (i in seq_len(warmup + draws * thin)) {
    if (method == "lasso") {
      beta <- .normal_regression(X, XX, Xy, y, s, 1/(s*v))
      rates <- rep(sqrt(2 * protected_rate), p); rates[reg] <- sqrt(lam2)
      v <- .local_variance(beta / sqrt(s), rates)
      shape <- vp[1] + (n - as.integer(d$intercept) + p) / 2
      scale <- vp[2] + (sum((y - X %*% beta)^2) + sum(beta^2 / v)) / 2
      s <- 1 / stats::rgamma(1, shape, rate = scale)
      if (any(reg)) lam2 <- stats::rgamma(1, lp[1] + sum(reg),
                                        rate = lp[2] + sum(v[reg])/2)
    } else {
      precision <- rep(1/protected_sd^2, p)
      precision[reg] <- ridge + if (lasso > 0) 1/v[reg] else 0
      beta <- .normal_regression(X, XX, Xy, y, s, precision)
      if (lasso > 0 && any(reg)) v[reg] <- .local_variance(beta[reg], lasso)
      shape <- vp[1] + (n - as.integer(d$intercept)) / 2
      scale <- vp[2] + sum((y - X %*% beta)^2) / 2
      s <- 1 / stats::rgamma(1, shape, rate = scale)
    }
    if (!is.finite(s) || s <= 0 || any(!is.finite(beta)) || !is.finite(lam2))
      stop("Non-finite sampler state; rescale data or revise priors", call. = FALSE)
    if (i > warmup && (i - warmup) %% thin == 0L) {
      k <- (i - warmup) %/% thin
      raw <- beta / d$scale
      B[k, ] <- c(if (d$intercept) stats::rnorm(1, d$y_center, sqrt(s/sw)) - sum(d$center * raw), raw)
      S[k] <- sqrt(s); L[k] <- sqrt(lam2)
    }
  }
  list(beta = B, sigma = S, lambda = L)
}
