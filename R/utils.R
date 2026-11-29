.scalar <- function(x, name, lower = -Inf, strict = FALSE, integer = FALSE) {
  if (!is.numeric(x) || length(x) != 1L || is.na(x) || !is.finite(x) ||
      (if (strict) x <= lower else x < lower) ||
      (integer && (x != floor(x) || x > .Machine$integer.max)))
    stop(name, " must be a finite ", if (integer) "integer " else "number ",
         if (strict) "> " else ">= ", lower, call. = FALSE)
  invisible(x)
}
.flag <- function(x, name) {
  if (!is.logical(x) || length(x) != 1L || is.na(x))
    stop(name, " must be TRUE or FALSE", call. = FALSE)
}
.with_seed <- function(seed, code) {
  if (is.null(seed)) return(force(code))
  .scalar(seed, "seed", 0, integer = TRUE)
  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = .GlobalEnv)
  kind <- RNGkind()
  on.exit({
    do.call(RNGkind, as.list(kind))
    if (had) assign(".Random.seed", old, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
      rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)
  set.seed(seed)
  force(code)
}
# Draw v from v^(-1/2) exp[-(rate^2*v + b^2/v)/2].
# Stable algebra for the reciprocal inverse-Gaussian draw; beta=0 has a
# Gamma(1/2, rate^2/2) limit. No arbitrary beta clipping or retry loops.
.local_variance <- function(b, rate) {
  z <- stats::rnorm(length(b))^2
  h <- abs(b) / rate
  a <- z / (2 * rate^2)
  large <- h + a + sqrt(a) * sqrt(2 * h + a)
  prob_large <- 1 / (1 + h / large)
  v <- ifelse(stats::runif(length(b)) <= prob_large, large, h * (h / large))
  if (any(!is.finite(v) | v <= 0))
    stop("Local variance overflow/underflow; rescale data or revise priors.", call. = FALSE)
  v
}
# Q = U' U. The covariance draw is U^-1 z, not U'^-1 z.
.normal_precision <- function(Q, h) {
  U <- tryCatch(chol(Q), error = function(e)
    stop("Posterior precision is not numerically positive definite; rescale data.", call. = FALSE))
  m <- backsolve(U, forwardsolve(t(U), h))
  drop(m + backsolve(U, stats::rnorm(length(h))))
}
# Exact Gaussian auxiliary-variable sampler when p>n; solves an n x n system.
# Otherwise solve the p x p precision system. Both target the same conditional.
.normal_regression <- function(X, XX, Xy, y, s, precision) {
  p <- ncol(X); n <- nrow(X)
  if (p <= n) return(.normal_precision(XX/s + diag(precision, p), Xy/s))
  D <- 1/precision
  u <- stats::rnorm(p) * sqrt(D)
  delta <- stats::rnorm(n) * sqrt(s)
  XD <- sweep(X, 2, D, "*")
  A <- tcrossprod(XD, X) + diag(s, n)
  U <- tryCatch(chol(A), error = function(e)
    stop("Auxiliary precision is not numerically positive definite; rescale data", call. = FALSE))
  w <- backsolve(U, forwardsolve(t(U), y - X %*% u - delta))
  drop(u + D * crossprod(X, w))
}
