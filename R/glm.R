.family_name <- function(family) {
  if (inherits(family, "family")) {
    label <- family$family
    link <- c(gaussian = "identity", binomial = "logit", poisson = "log")[label]
    if (length(link) != 1L || is.na(link) || !identical(family$link, unname(link)))
      stop("Supported likelihoods and links: Gaussian/identity, binomial/logit, Poisson/log", call. = FALSE)
    family <- label
  }
  if (!is.character(family) || length(family) != 1L || is.na(family) ||
      !family %in% c("gaussian", "binomial", "poisson"))
    stop("family must be gaussian, binomial (Bernoulli), or poisson", call. = FALSE)
  family
}

.validate_glm_y <- function(y, family) {
  if (family == "binomial" && any(!y %in% c(0, 1)))
    stop("Binomial outcomes must be numeric 0 or 1 (one Bernoulli trial per row)", call. = FALSE)
  if (family == "poisson" && any(y < 0 | y != floor(y)))
    stop("Poisson outcomes must be nonnegative integers", call. = FALSE)
  invisible(y)
}

.glm_log_lik <- function(eta, y, family) {
  # y and eta have the same length, or y is scalar.
  if (family == "binomial") {
    z <- (1 - 2 * y) * eta
    return(-(pmax(z, 0) + log1p(exp(-abs(z)))))
  }
  mu <- exp(eta)
  ans <- stats::dpois(y, mu, log = TRUE)
  # Preserve finite log rates below the representable range for lambda.
  under <- mu == 0 & y > 0 & is.finite(eta)
  ans[under] <- y[under] * eta[under] - lgamma(y[under] + 1)
  ans
}

.glm_epred <- function(eta, family) {
  if (family == "gaussian") return(eta)
  if (family == "binomial") return(stats::plogis(eta))
  mu <- exp(eta)
  if (any(!is.finite(mu))) stop("Poisson prediction overflow on the response scale; check newdata and offsets", call. = FALSE)
  mu
}

.glm_ppred <- function(mu, family) {
  sim <- if (family == "binomial") stats::rbinom(length(mu), 1L, mu) else stats::rpois(length(mu), mu)
  matrix(sim, nrow(mu), ncol(mu), dimnames = dimnames(mu))
}

.glm_chain <- function(d, draws, warmup, thin, method, lp, protected_rate,
                       lasso, ridge, protected_sd, family, intercept_sd) {
  X <- if (d$intercept) cbind(1, d$X) else d$X
  p <- d$p
  at <- as.integer(d$intercept)
  reg <- !d$protected
  offset <- if (is.null(d$offset)) rep(0, d$n) else d$offset
  weight <- if (is.null(d$weights)) rep(1, d$n) else d$weights
  y <- if (is.null(d$response)) d$y + d$y_center else d$response
  .validate_glm_y(y, family)
  # The residual scale is fixed by the likelihood. Integrating the
  # normal-exponential mix gives the link-scale partially protected Lasso.
  b <- numeric(p + at)
  if (at) {
    if (family == "binomial") {
      b[1] <- stats::qlogis((sum(weight * y) + 0.5) / (sum(weight) + 1)) -
        stats::weighted.mean(offset, weight)
    } else {
      a <- max(offset)
      b[1] <- log(sum(weight * y) + 0.5) - a - log(sum(weight * exp(offset - a)))
    }
  }
  xb <- drop(X %*% b)
  likelihood <- function(z) {
    eta <- z + offset
    if (any(!is.finite(eta))) return(-Inf)
    sum(weight * .glm_log_lik(eta, y, family))
  }
  ll <- likelihood(xb)
  if (!is.finite(ll)) stop("Non-finite initial likelihood; check responses and offsets", call. = FALSE)
  lam2 <- if (method == "lasso" && any(reg)) stats::rgamma(1, lp[1], rate = lp[2]) else NA_real_
  v <- rep(1, p)
  B <- matrix(NA_real_, draws, p + at)
  L <- if (method == "lasso" && any(reg)) numeric(draws) else NULL
  for (i in seq_len(warmup + draws * thin)) {
    if (method == "lasso") {
      sd <- sqrt(v)
    } else {
      sd <- rep(protected_sd, p)
      sd[reg] <- 1 / sqrt(ridge + if (lasso > 0) 1/v[reg] else 0)
    }
    sd <- c(if (at) intercept_sd, sd)
    # Elliptical slice sampling uses the exact conditional Gaussian prior.
    # The angular bracket shrinks around 0 (current state) until the
    # likelihood slice is reached; no stepsize or acceptance tuning.
    nu <- stats::rnorm(p + at) * sd
    xnu <- drop(X %*% nu)
    height <- ll - stats::rexp(1)
    angle <- stats::runif(1, 0, 2 * pi)
    lo <- angle - 2 * pi
    hi <- angle
    accepted <- FALSE
    for (attempt in seq_len(2000L)) {
      a <- cos(angle); c <- sin(angle)
      proposal <- a * xb + c * xnu
      candidate_ll <- likelihood(proposal)
      if (is.finite(candidate_ll) && candidate_ll >= height) {
        b <- a * b + c * nu
        # Recalculate from the coefficients after accept, to avoid accumulation of roundoff.
        xb <- drop(X %*% b)
        ll <- likelihood(xb)
        if (!is.finite(ll))
          stop("Non-finite sampler state; rescale data or revise priors", call. = FALSE)
        accepted <- TRUE
        break
      }
      if (angle < 0) lo <- angle else hi <- angle
      angle <- stats::runif(1, lo, hi)
    }
    if (!accepted) stop("GLM slice sampler failed; rescale data or revise priors", call. = FALSE)
    slope <- b[seq.int(at + 1L, at + p)]
    if (method == "lasso") {
      rates <- rep(sqrt(2 * protected_rate), p)
      rates[reg] <- sqrt(lam2)
      v <- .local_variance(slope, rates)
      if (any(reg)) {
        lam2 <- stats::rgamma(1, lp[1] + sum(reg), rate = lp[2] + sum(v[reg])/2)
        if (!is.finite(lam2) || lam2 <= 0)
          stop("Non-finite Lasso rate; rescale data or revise priors", call. = FALSE)
      }
    } else if (lasso > 0 && any(reg)) {
      v[reg] <- .local_variance(slope[reg], lasso)
    }
    if (i > warmup && (i - warmup) %% thin == 0L) {
      k <- (i - warmup) %/% thin
      raw <- slope / d$scale
      B[k, ] <- c(if (at) b[1] - sum(d$center * raw), raw)
      if (!is.null(L)) L[k] <- sqrt(lam2)
    }
  }
  list(beta = B, sigma = NULL, lambda = L)
}
