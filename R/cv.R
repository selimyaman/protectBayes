#' Cross-Validate Fixed Bayesian Elastic Net Penalties
#'
#' Fits preprocessing independently within every training fold. Selects fixed
#' penalties by held-out MSE (Gaussian) or negative log posterior predictive
#' density (Bernoulli-logistic and Poisson-log), and refits on all supplied data.
#' An external test set is still needed for an unbiased performance estimate.
#' @param formula Two-sided formula.
#' @param data Data frame.
#' @param offset Optional additive offset vector (one value per input row).
#'   Formula `offset()` terms are also included.
#' @param weights Optional positive Gaussian precision or positive integer
#'   discrete frequency weights. Used in fitting and relative weighting of
#'   held-out scores, not survey weights.
#' @param na.action `na.fail` (default), `na.omit` or `na.exclude`. In
#'   complete-case mode omitted rows receive NA predictions and are not scored.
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
#'   The selected score is optimistic; use nested CV or an
#'   untouched test set. Diagnostic failures in folds are reported by a warning.
#' @export
cv_protect <- function(formula, data, grid = expand.grid(lasso = c(0.5, 1, 2), ridge = c(0, 1)),
                       folds = 5, fold_id = NULL, seed = 123, ...,
                       offset = NULL, weights = NULL, na.action = stats::na.fail) {
  if (!is.data.frame(data) || nrow(data) < 6L) stop("data must have at least six rows", call. = FALSE)
  if (!is.data.frame(grid) || !setequal(names(grid), c("lasso", "ridge")) ||
      nrow(grid) < 1 || !all(vapply(grid, is.numeric, logical(1))) ||
      any(!is.finite(as.matrix(grid)) | as.matrix(grid) < 0))
    stop("grid must contain finite nonnegative lasso and ridge columns", call. = FALSE)
  dots <- list(...)
  if (length(intersect(names(dots), c("seed", "lasso", "ridge", "formula", "data", "x", "y"))))
    stop("Do not override formula, data, x, y, seed, lasso or ridge in ...", call. = FALSE)
  family <- if (is.null(dots$family)) "gaussian" else .family_name(dots$family)
  score_name <- if (family == "gaussian") "mse" else "neg_log_score"
  n <- nrow(data)
  if (!is.null(offset)) offset <- .obs_vector(offset, n, "offset", 0)
  if (!is.null(weights)) weights <- .obs_vector(weights, n, "weights", 1)
  mode <- .na_mode(na.action)
  # Only identify the rows to score here; design transforms are fitted in each fold.
  model <- .frame(formula, data, offset, weights, getExportedValue("stats", mode))
  omitted <- as.integer(attr(model, "na.action"))
  keep <- setdiff(seq_len(n), omitted)
  response <- rep(NA_real_, n)
  resp <- stats::model.response(model)
  if (!is.numeric(resp) || !is.null(dim(resp)) || any(!is.finite(resp)))
    stop("Response must be finite and numeric", call. = FALSE)
  if (family != "gaussian") .validate_glm_y(resp, family)
  response[keep] <- resp
  w <- .check_weights(.obs_vector(stats::model.weights(model), length(keep), "weights", 1), family)
  score_w <- numeric(n); score_w[keep] <- w
  subset_or_null <- function(x, i) if (is.null(x)) NULL else x[i]
  if (is.null(fold_id)) {
    .scalar(folds, "folds", 2, integer = TRUE)
    if (folds > length(keep)) stop("folds exceeds the number of complete rows", call. = FALSE)
    fold_id <- integer(n)
    fold_id[keep] <- .with_seed(seed, sample(rep(seq_len(folds), length.out = length(keep))))
    fold_id[omitted] <- 1L
  }
  if (!is.numeric(fold_id) || length(fold_id) != n || any(!is.finite(fold_id)) ||
      any(fold_id != floor(fold_id) | fold_id < 1 | fold_id > n) ||
      !identical(sort(unique(as.integer(fold_id))), seq_len(length(unique(fold_id)))))
    stop("fold_id must use consecutive integer labels starting at 1", call. = FALSE)
  K <- max(fold_id)
  held_n <- tabulate(fold_id[keep], nbins = K)
  if (K < 2 || any(length(keep) - held_n < 3) || any(held_n == 0))
    stop("Each fold needs at least three complete training rows and one complete held-out row", call. = FALSE)
  seeds <- .with_seed(seed, sample.int(.Machine$integer.max, nrow(grid)*K + 1L))
  predictions <- matrix(NA_real_, n, nrow(grid))
  losses <- matrix(NA_real_, n, nrow(grid))
  fs <- vector("list", nrow(grid)*K)
  k <- 0L
  for (g in seq_len(nrow(grid))) for (fold in seq_len(K)) {
    k <- k+1L
    held <- keep[fold_id[keep] == fold]
    train <- keep[fold_id[keep] != fold]
    args <- c(list(formula = formula, data = data[train, , drop = FALSE],
                   offset = subset_or_null(offset, train),
                   weights = subset_or_null(weights, train),
                   lasso = grid$lasso[g], ridge = grid$ridge[g], seed = seeds[k]), dots)
    f <- do.call(protect_elastic_net, args)
    nd <- data[held, , drop = FALSE]
    off <- subset_or_null(offset, held)
    predictions[held, g] <- stats::predict(f, nd, offset = off)
    if (family == "gaussian") {
      losses[held, g] <- (response[held] - predictions[held, g])^2
    } else {
      # Average each observation's predictive density across draws before
      # weighting by frequency. log_lik's default newdata weights are one.
      ll <- log_lik(f, nd, y = response[held], offset = off)
      losses[held, g] <- apply(ll, 2, function(v) {
        m <- max(v)
        if (is.infinite(m) && m < 0) return(Inf)
        -m - log(mean(exp(v - m)))
      })
    }
    dg <- diagnostics(f)
    fs[[k]] <- data.frame(candidate = g, fold = fold, n = length(held),
       score = stats::weighted.mean(losses[held, g], score_w[held]),
       max_rhat = if (anyNA(dg$rhat)) NA_real_ else max(dg$rhat),
       min_ess_bulk = if (anyNA(dg$ess_bulk)) NA_real_ else min(dg$ess_bulk))
  }
  fold_scores <- do.call(rbind, fs)
  names(fold_scores)[names(fold_scores) == "score"] <- score_name
  if (any(!is.finite(fold_scores$max_rhat) | fold_scores$max_rhat > 1.01 |
          !is.finite(fold_scores$min_ess_bulk) | fold_scores$min_ess_bulk < 100))
    warning("Some CV chains have weak diagnostics; increase draws/warmup and inspect fold_scores", call. = FALSE)
  scores <- grid
  scores[[score_name]] <- apply(losses[keep, , drop = FALSE], 2, stats::weighted.mean, w = w)
  if (!any(is.finite(scores[[score_name]])))
    stop("No candidate had a finite cross-validation score", call. = FALSE)
  best <- which.min(scores[[score_name]])
  fit <- do.call(protect_elastic_net, c(list(formula = formula, data = data,
    lasso = grid$lasso[best], ridge = grid$ridge[best], seed = utils::tail(seeds, 1),
    offset = offset, weights = weights, na.action = na.action), dots))
  list(scores = scores, fold_scores = fold_scores, fold_id = fold_id,
       best = best, predictions = predictions[, best], fit = fit)
}
