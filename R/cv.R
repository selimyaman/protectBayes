#' Cross-Validate Fixed Bayesian Elastic Net Penalties
#'
#' Fits preprocessing independently within every training fold. Selects fixed
#' penalties by held-out MSE and refits the selected model on all supplied data.
#' An external test set is still needed for an unbiased performance estimate.
#' @param formula Two-sided formula.
#' @param data Complete data frame.
#' @param grid Data frame with nonnegative `lasso` and `ridge` columns. Lasso
#'   is a rate, not the paper's scale parameter.
#' @param folds Number of random, approximately balanced folds.
#' @param fold_id Optional integer fold label per row (1 through K). Use this
#'   for grouped splits. This routine does not implement rolling time splits.
#' @param seed Reproducibility seed; the caller's RNG state is preserved.
#' @param ... Arguments passed to `protect_elastic_net()`, including protected,
#'   draws, warmup, chains and prior settings. Do not supply its penalties or seed.
#' @return A list with `scores`, per-fold `fold_scores`, `fold_id`, `best`,
#'   out-of-fold predictions for the selected grid row, and the refitted `fit`.
#'   Selection MSE is optimistic for the selected candidate; use nested CV or an
#'   untouched test set. Diagnostic failures in folds are reported by a warning.
#' @export
cv_protect <- function(formula, data, grid = expand.grid(lasso = c(0.5, 1, 2), ridge = c(0, 1)),
                       folds = 5, fold_id = NULL, seed = 123, ...) {
  if (!is.data.frame(data) || nrow(data) < 6L) stop("data must have at least six rows", call. = FALSE)
  if (!is.data.frame(grid) || !setequal(names(grid), c("lasso", "ridge")) ||
      nrow(grid) < 1 || !all(vapply(grid, is.numeric, logical(1))) ||
      any(!is.finite(as.matrix(grid)) | as.matrix(grid) < 0))
    stop("grid must contain finite nonnegative lasso and ridge columns", call. = FALSE)
  dots <- list(...)
  if (length(intersect(names(dots), c("seed", "lasso", "ridge", "formula", "data", "x", "y"))))
    stop("Do not override formula, data, x, y, seed, lasso or ridge in ...", call. = FALSE)
  n <- nrow(data)
  if (is.null(fold_id)) {
    .scalar(folds, "folds", 2, integer = TRUE)
    if (folds > n) stop("folds exceeds the number of rows", call. = FALSE)
    fold_id <- .with_seed(seed, sample(rep(seq_len(folds), length.out = n)))
  }
  if (!is.numeric(fold_id) || length(fold_id) != n || any(!is.finite(fold_id)) ||
      any(fold_id != floor(fold_id)) || !identical(sort(unique(as.integer(fold_id))), seq_len(max(fold_id))))
    stop("fold_id must use consecutive integer labels starting at 1", call. = FALSE)
  K <- max(fold_id)
  if (K < 2 || any(n - tabulate(fold_id) < 3)) stop("Each training fold needs at least three rows", call. = FALSE)
  response <- stats::model.response(stats::model.frame(formula, data, na.action = stats::na.fail))
  if (!is.numeric(response) || !is.null(dim(response)) || any(!is.finite(response))) stop("Response must be finite and numeric", call. = FALSE)
  seeds <- .with_seed(seed, sample.int(.Machine$integer.max, nrow(grid)*K + 1L))
  predictions <- matrix(NA_real_, n, nrow(grid))
  fs <- vector("list", nrow(grid)*K)
  k <- 0L
  for (g in seq_len(nrow(grid))) for (fold in seq_len(K)) {
    k <- k+1L; held <- fold_id == fold
    args <- c(list(formula = formula, data = data[!held, , drop = FALSE],
                   lasso = grid$lasso[g], ridge = grid$ridge[g], seed = seeds[k]), dots)
    f <- do.call(protect_elastic_net, args)
    predictions[held, g] <- stats::predict(f, data[held, , drop = FALSE])
    dg <- diagnostics(f)
    fs[[k]] <- data.frame(candidate = g, fold = fold, n = sum(held),
       mse = mean((response[held] - predictions[held, g])^2),
       max_rhat = if (anyNA(dg$rhat)) NA_real_ else max(dg$rhat),
       min_ess_bulk = if (anyNA(dg$ess_bulk)) NA_real_ else min(dg$ess_bulk))
  }
  fold_scores <- do.call(rbind, fs)
  if (any(!is.finite(fold_scores$max_rhat) | fold_scores$max_rhat > 1.01 |
          !is.finite(fold_scores$min_ess_bulk) | fold_scores$min_ess_bulk < 100))
    warning("Some CV chains have weak diagnostics; increase draws/warmup and inspect fold_scores", call. = FALSE)
  scores <- cbind(grid, mse = colMeans((predictions - response)^2))
  best <- which.min(scores$mse)
  fit <- do.call(protect_elastic_net, c(list(formula = formula, data = data,
    lasso = grid$lasso[best], ridge = grid$ridge[best], seed = utils::tail(seeds, 1)), dots))
  list(scores = scores, fold_scores = fold_scores, fold_id = fold_id,
       best = best, predictions = predictions[, best], fit = fit)
}
