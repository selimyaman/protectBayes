#' Extract Posterior Draws and Diagnostics
#'
#' @param object A fitted `protect_fit` object.
#' @param level Credible interval probability, strictly between zero and one.
#' @param ... Additional arguments; currently unused.
#' @return `as_draws()` returns a posterior draws array. `diagnostics()` returns
#'   a data frame of rank-normalized split R-hat, bulk/tail ESS and mean MCSE.
#'   `summary()` returns coefficient summaries with those diagnostics and
#'   equal-tailed credible intervals. `coef()` returns posterior means.
#' @details Diagnostics use the established `posterior` implementation. R-hat
#'   near 1 (usually below 1.01) and adequate bulk/tail ESS are necessary checks,
#'   not a proof of convergence. Inspect chains and prior sensitivity as well.
#' @examples
#' f <- protect_elastic_net(x = matrix(1:20, ncol = 1), y = 1:20,
#'                          draws = 30, warmup = 30, chains = 2)
#' coef(f)
#' dim(as_draws(f))
#' @export
as_draws <- function(object) {
  if (!inherits(object, "protect_fit")) stop("object must be a protect_fit", call. = FALSE)
  dm <- dim(object$beta)
  nms <- c(paste0("beta:", dimnames(object$beta)[[3]]),
           if (!is.null(object$sigma)) "sigma", if (!is.null(object$lambda)) "lambda")
  a <- array(NA_real_, c(dm[1:2], length(nms)), dimnames = list(NULL, NULL, nms))
  a[, , seq_len(dm[3])] <- object$beta
  if (!is.null(object$sigma)) a[, , "sigma"] <- object$sigma
  if (!is.null(object$lambda)) a[, , "lambda"] <- object$lambda
  posterior::as_draws_array(a)
}
#' @rdname as_draws
#' @export
diagnostics <- function(object) {
  as.data.frame(posterior::summarise_draws(as_draws(object), "rhat", "ess_bulk", "ess_tail", "mcse_mean"))
}
#' @rdname as_draws
#' @export
coef.protect_fit <- function(object, ...) {
  stats::setNames(apply(object$beta, 3, mean), dimnames(object$beta)[[3]])
}
#' @rdname as_draws
#' @export
summary.protect_fit <- function(object, level = 0.95, ...) {
  .level(level)
  B <- .flat_beta(object)
  dg <- diagnostics(object)[seq_len(ncol(B)), , drop = FALSE]
  q <- apply(B, 2, stats::quantile, probs = c((1-level)/2, 1-(1-level)/2), names = FALSE)
  data.frame(term = colnames(B), mean = colMeans(B), median = apply(B, 2, stats::median),
    sd = apply(B, 2, stats::sd), lower = q[1, ], upper = q[2, ],
    protected = c(if (object$design$intercept) TRUE, object$design$protected),
    rhat = dg$rhat, ess_bulk = dg$ess_bulk, ess_tail = dg$ess_tail,
    mcse_mean = dg$mcse_mean, row.names = NULL)
}
#' @export
print.protect_fit <- function(x, ...) {
  family <- .fit_family(x)
  label <- c(gaussian = "Gaussian", binomial = "Binomial", poisson = "Poisson")[[family]]
  cat("protectBayes:", label, if (x$method == "lasso") "BPL" else "BPEN", "\n")
  cat(x$design$n, "observations;", x$design$p, "predictors;", sum(x$design$protected), "protected\n")
  cat(x$settings$chains, "chains x", x$settings$draws, "retained draws\n")
  print(stats::coef(x))
  cat("Inspect summary() and diagnostics() before inference.\n")
  invisible(x)
}
.fit_family <- function(object) {
  if (is.null(object$family)) "gaussian" else object$family
}
.flat_beta <- function(object) {
  matrix(object$beta, ncol = dim(object$beta)[3],
         dimnames = list(NULL, dimnames(object$beta)[[3]]))
}
.level <- function(level) {
  .scalar(level, "level", 0, strict = TRUE)
  if (level >= 1) stop("level must be below 1", call. = FALSE)
}

#' Predict on the Original Response Scale
#'
#' @param object A `protect_fit`.
#' @param newdata Data frame for formula fits or numeric matrix for matrix fits.
#'   NULL uses the training predictors. Responses are never required.
#'   Named matrix columns are reordered to the training schema; unnamed
#'   matrices must have the original column order.
#' @param interval One of `"none"`, `"credible"` (uncertainty in the conditional
#'   mean) or `"prediction"` (also includes observation noise).
#' @param level Interval probability.
#' @param seed Seed for posterior predictive noise, preserving the caller RNG.
#' @param offset Explicit link-scale offsets for newdata if required by the fit.
#'   Formula offsets are obtained from newdata. With no newdata, the stored
#'   training offsets are always used. For training data, fitted values and
#'   residuals are padded with NA for na.exclude; posterior matrices and
#'   predict() contain only retained training rows.
#' @param weights Optional observation weights. Gaussian posterior predictive
#'   variance is sigma^2 / weights. Default weights are the fitted weights for
#'   training predictions and one for new observations. For discrete models,
#'   frequency weights do not change the distribution of a single new draw.
#' @param ... Unused.
#' @return `predict()` gives a vector of posterior mean predictions, or a
#'   matrix with `fit`, `lower` and `upper`. `posterior_epred()` returns expected
#'   response draws and `posterior_predict()` returns replicated observations,
#'   both as (draws times chains) x observations matrices in chain order.
#'   For binomial fits, expected draws are event probabilities and predictive
#'   draws are 0 or 1; for Poisson fits, expected draws are counts per row
#'   (with exposure if offset is log-exposure) and predictive draws are counts.
#' @examples
#' f <- protect_lasso(x = matrix(1:20, ncol = 1), y = 1:20,
#'                    draws = 30, warmup = 30, chains = 2)
#' stats::predict(f, matrix(c(21,22), ncol = 1), interval = "prediction")
#' @export
posterior_epred <- function(object, newdata = NULL, offset = NULL) {
  .glm_epred(.linear_predictor(object, newdata, offset), .fit_family(object))
}
.linear_predictor <- function(object, newdata = NULL, offset = NULL) {
  if (!inherits(object, "protect_fit")) stop("object must be a protect_fit", call. = FALSE)
  X <- .new_matrix(object, newdata, offset)
  off <- attr(X, "offset")
  raw <- sweep(sweep(X, 2, object$design$scale, "*"), 2, object$design$center, "+")
  if (object$design$intercept) raw <- cbind(1, raw)
  eta <- .flat_beta(object) %*% t(raw)
  if (!is.null(off)) eta <- sweep(eta, 2, off, "+")
  if (any(!is.finite(eta))) stop("Non-finite linear predictor; check newdata and offsets", call. = FALSE)
  eta
}
#' @rdname posterior_epred
#' @export
posterior_predict <- function(object, newdata = NULL, seed = 123,
                              offset = NULL, weights = NULL) {
  mu <- posterior_epred(object, newdata, offset)
  family <- .fit_family(object)
  w <- .predict_weights(object, newdata, weights)
  if (family != "gaussian") return(.with_seed(seed, .glm_ppred(mu, family)))
  .with_seed(seed, {
    e <- matrix(stats::rnorm(length(mu)), nrow(mu)) * as.vector(object$sigma)
    mu + sweep(e, 2, sqrt(w), "/")
  })
}
#' @rdname posterior_epred
#' @export
predict.protect_fit <- function(object, newdata = NULL,
                                interval = c("none", "credible", "prediction"),
                                level = 0.95, seed = 123, offset = NULL,
                                weights = NULL, ...) {
  interval <- match.arg(interval); .level(level)
  mu <- posterior_epred(object, newdata, offset)
  point <- colMeans(mu)
  if (interval == "none") return(point)
  samples <- if (interval == "prediction")
    posterior_predict(object, newdata, seed, offset, weights) else mu
  q <- apply(samples, 2, stats::quantile, probs = c((1-level)/2, 1-(1-level)/2), names = FALSE,
             type = if (interval == "prediction" && .fit_family(object) != "gaussian") 1L else 7L)
  cbind(fit = point, lower = q[1, ], upper = q[2, ])
}
#' @rdname posterior_epred
#' @export
fitted.protect_fit <- function(object, ...)
  stats::napredict(object$design$na_action, stats::predict(object))
#' @rdname posterior_epred
#' @export
residuals.protect_fit <- function(object, ...)
  stats::naresid(object$design$na_action, .fit_response(object) - stats::predict(object))

.fit_response <- function(object) {
  if (!is.null(object$design$response)) object$design$response
  else object$design$y + object$design$y_center
}

#' Pointwise Log Likelihood
#' @param object A fitted protect_fit.
#' @param newdata Optional new predictors. Supply y when using newdata.
#' @param y Optional observed responses, one per prediction row.
#' @param offset Explicit prediction offsets; see [posterior_epred()].
#' @param weights Optional observation weights; see [posterior_predict()].
#'   Stored weights are used for the training design by default.
#' @return A draws-by-observations matrix. For discrete models, each frequency
#'   weight multiplies the log likelihood of the corresponding observation.
#'   A weighted row is one group in this output, not separate LOO units.
#' @export
log_lik <- function(object, newdata = NULL, y = NULL, offset = NULL, weights = NULL) {
  if (is.null(y)) {
    if (!is.null(newdata)) stop("Supply y for newdata", call. = FALSE)
    y <- .fit_response(object)
  }
  eta <- .linear_predictor(object, newdata, offset)
  if (!is.numeric(y) || !is.null(dim(y)) || length(y) != ncol(eta) || any(!is.finite(y)))
    stop("y must be finite with one value per observation", call. = FALSE)
  w <- .predict_weights(object, newdata, weights)
  family <- .fit_family(object)
  obs <- rep(y, each = nrow(eta))
  if (family != "gaussian") {
    .validate_glm_y(y, family)
    return(matrix(.glm_log_lik(as.vector(eta), obs, family) *
                  rep(w, each = nrow(eta)), nrow(eta)))
  }
  sd <- as.vector(outer(as.vector(object$sigma), 1/sqrt(w)))
  matrix(stats::dnorm(obs, as.vector(eta), sd, log = TRUE), nrow(eta))
}

#' Plot Coefficient Intervals or Trace Draws
#' @param x A `protect_fit`.
#' @param type `"intervals"` or `"trace"`.
#' @param parameter Coefficient name for a trace plot.
#' @param level Credible interval probability.
#' @param ... Further graphical arguments.
#' @return The fit, invisibly.
#' @export
plot.protect_fit <- function(x, type = c("intervals", "trace"),
                             parameter = dimnames(x$beta)[[3]][1], level = 0.95, ...) {
  type <- match.arg(type)
  if (type == "trace") {
    j <- match(parameter, dimnames(x$beta)[[3]])
    if (is.na(j)) stop("Unknown parameter", call. = FALSE)
    graphics::matplot(x$beta[, , j, drop = FALSE][, , 1], type = "l",
                      xlab = "Retained draw", ylab = parameter, ...)
  } else {
    s <- summary(x, level = level)
    graphics::plot(s$mean, seq_len(nrow(s)), xlim = range(s$lower, s$upper),
                   yaxt = "n", xlab = "Coefficient", ylab = "", ...)
    graphics::axis(2, at = seq_len(nrow(s)), labels = s$term, las = 1)
    graphics::segments(s$lower, seq_len(nrow(s)), s$upper, seq_len(nrow(s)))
    graphics::abline(v = 0, lty = 2, col = "grey")
  }
  invisible(x)
}
