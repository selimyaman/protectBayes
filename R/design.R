# Complete-case handling is explicit; nothing is imputed.
.na_mode <- function(action) {
  if (is.character(action) && length(action) == 1L &&
      action %in% c("na.fail", "na.omit", "na.exclude")) return(action)
  if (identical(action, stats::na.fail)) return("na.fail")
  if (identical(action, stats::na.omit)) return("na.omit")
  if (identical(action, stats::na.exclude)) return("na.exclude")
  stop("na.action must be na.fail, na.omit, or na.exclude", call. = FALSE)
}

.obs_vector <- function(v, n, name, default) {
  if (is.null(v)) return(rep(default, n))
  if (!is.numeric(v) || !is.null(dim(v)) || length(v) != n)
    stop(name, " must be a numeric vector with one value per row", call. = FALSE)
  v
}

.check_weights <- function(w, family) {
  if (any(!is.finite(w) | w <= 0))
    stop("weights must be finite and strictly positive", call. = FALSE)
  if (family != "gaussian" && any(w != floor(w)))
    stop("Non-Gaussian frequency weights must be positive integers", call. = FALSE)
  if (!is.finite(sum(w)))
    stop("Sum of weights must be finite", call. = FALSE)
  w
}

.frame <- function(formula, data, offset, weights, action, ...) {
  do.call(stats::model.frame, c(list(formula = formula, data = data,
    na.action = action, drop.unused.levels = TRUE),
    if (!is.null(offset)) list(offset = offset),
    if (!is.null(weights)) list(weights = weights), list(...)))
}

.design <- function(formula, data, x, y, protected, standardize, intercept,
                    offset = NULL, weights = NULL, na.action = stats::na.fail,
                    family = "gaussian") {
  .flag(standardize, "standardize")
  .flag(intercept, "intercept")
  if (!is.character(protected) || anyNA(protected) || anyDuplicated(protected))
    stop("protected must contain unique, non-missing names", call. = FALSE)
  na_mode <- .na_mode(na.action)
  offset_explicit <- !is.null(offset)
  terms <- xlevels <- contrasts <- assign <- omitted <- NULL
  if (!is.null(formula)) {
    if (!inherits(formula, "formula") || length(formula) != 3L)
      stop("formula must be a two-sided formula", call. = FALSE)
    if (!is.null(x) || !is.null(y)) stop("Supply formula/data or x/y, not both", call. = FALSE)
    if (is.data.frame(data)) {
      if (!is.null(offset)) offset <- .obs_vector(offset, nrow(data), "offset", 0)
      if (!is.null(weights)) weights <- .obs_vector(weights, nrow(data), "weights", 1)
    }
    mf <- .frame(formula, data, offset, weights, getExportedValue("stats", na_mode))
    terms <- attr(mf, "terms")
    omitted <- attr(mf, "na.action")
    offset <- stats::model.offset(mf)
    weights <- stats::model.weights(mf)
    y <- stats::model.response(mf)
    mm <- stats::model.matrix(terms, mf)
    contrasts <- attr(mm, "contrasts")
    xlevels <- lapply(mf[vapply(mf, is.factor, logical(1))], levels)
    intercept <- attr(terms, "intercept") == 1L
    assign <- attr(mm, "assign")
    keep <- assign != 0L
    x <- mm[, keep, drop = FALSE]
    assign <- assign[keep]
  } else {
    if (!is.null(data)) stop("data requires a formula", call. = FALSE)
    if (is.data.frame(x)) {
      if (!all(vapply(x, is.numeric, logical(1))))
        stop("Use a formula to encode categorical predictors", call. = FALSE)
      x <- as.matrix(x)
    }
    if (is.matrix(x) && is.numeric(x) && is.numeric(y) &&
        is.null(dim(y)) && length(y) == nrow(x)) {
      n0 <- nrow(x)
      offset <- .obs_vector(offset, n0, "offset", 0)
      weights <- .obs_vector(weights, n0, "weights", 1)
      na <- which(!stats::complete.cases(x, y, offset, weights))
      if (length(na)) {
        if (na_mode == "na.fail") stop("missing values in the data", call. = FALSE)
        omitted <- structure(na, class = if (na_mode == "na.exclude") "exclude" else "omit")
        x <- x[-na, , drop = FALSE]
        y <- y[-na]; offset <- offset[-na]; weights <- weights[-na]
      }
    }
  }
  if (!is.matrix(x) || !is.numeric(x) || nrow(x) < 3L || ncol(x) < 1L || any(!is.finite(x)))
    stop("x must be a finite numeric matrix with >=3 rows and >=1 column", call. = FALSE)
  if (!is.numeric(y) || !is.null(dim(y)) || length(y) != nrow(x) || any(!is.finite(y)))
    stop("y must be a finite numeric vector with one value per row", call. = FALSE)
  if (is.null(colnames(x))) colnames(x) <- paste0("x", seq_len(ncol(x)))
  nm <- colnames(x)
  if (anyNA(nm) || any(!nzchar(nm)) || anyDuplicated(nm) || "(Intercept)" %in% nm)
    stop("Predictor names must be unique, nonempty and not '(Intercept)'", call. = FALSE)
  labels <- if (!is.null(terms)) attr(terms, "term.labels") else character()
  unknown <- setdiff(protected, c(nm, labels))
  if (length(unknown)) stop("Unknown protected names: ", paste(unknown, collapse = ", "), call. = FALSE)
  mask <- nm %in% protected
  if (length(labels)) mask <- mask | labels[assign] %in% protected
  offset <- .obs_vector(offset, nrow(x), "offset", 0)
  if (any(!is.finite(offset))) stop("offset must be finite", call. = FALSE)
  weights <- .check_weights(.obs_vector(weights, nrow(x), "weights", 1), family)
  adjusted <- if (family == "gaussian") y - offset else y
  center <- if (!intercept) rep(0, ncol(x)) else if (family != "gaussian" || all(weights == 1)) {
    colMeans(x)
  } else as.vector(crossprod(weights / sum(weights), x))
  scale <- if (standardize) apply(x, 2, stats::sd) else rep(1, ncol(x))
  # Constant columns duplicate the intercept or are unidentified even without it.
  if (any(apply(x, 2, stats::sd) == 0))
    stop("Constant predictor columns are not supported; remove them", call. = FALSE)
  if (any(!is.finite(scale) | scale <= 0)) stop("Invalid predictor scales", call. = FALSE)
  X <- sweep(sweep(x, 2, center, "-"), 2, scale, "/")
  ym <- if (!intercept || family != "gaussian") 0 else if (all(weights == 1)) {
    mean(adjusted)
  } else sum((weights / sum(weights)) * adjusted)
  if (any(!is.finite(X)) || any(!is.finite(adjusted - ym))) stop("Data scaling overflow", call. = FALSE)
  list(X = X, y = adjusted - ym, y_center = ym, center = center, scale = scale,
       response = y, offset = offset, weights = weights, offset_explicit = offset_explicit,
       na_action = omitted, na_mode = na_mode,
       names = nm, protected = mask, protected_requested = protected,
       intercept = intercept, terms = terms, xlevels = xlevels, contrasts = contrasts,
       n = nrow(x), p = ncol(x), standardize = standardize)
}
.new_matrix <- function(object, newdata, offset = NULL) {
  d <- object$design
  if (is.null(newdata)) {
    X <- d$X
    if (!is.null(offset)) stop("offset can only override offsets for newdata", call. = FALSE)
    attr(X, "offset") <- if (is.null(d$offset)) rep(0, nrow(X)) else d$offset
    return(X)
  }
  formula_offset <- NULL
  if (isTRUE(d$offset_explicit) && is.null(offset))
    stop("Supply offset for newdata when an explicit training offset was used", call. = FALSE)
  if (!is.null(d$terms)) {
    tt <- stats::delete.response(d$terms)
    mf <- stats::model.frame(tt, newdata, na.action = stats::na.fail, xlev = d$xlevels)
    formula_offset <- stats::model.offset(mf)
    mm <- stats::model.matrix(tt, mf, contrasts.arg = d$contrasts)
    x <- mm[, colnames(mm) != "(Intercept)", drop = FALSE]
  } else {
    if (is.data.frame(newdata)) {
      if (!all(vapply(newdata, is.numeric, logical(1)))) stop("newdata must be numeric", call. = FALSE)
      newdata <- as.matrix(newdata)
    }
    x <- newdata
    if (!is.matrix(x) || !is.numeric(x)) stop("newdata must be a numeric matrix", call. = FALSE)
    if (is.null(colnames(x))) {
      if (ncol(x) != d$p) stop("Wrong number of newdata columns", call. = FALSE)
      colnames(x) <- d$names
    }
  }
  if (anyDuplicated(colnames(x)) || !setequal(colnames(x), d$names))
    stop("newdata columns must match the training predictors", call. = FALSE)
  x <- x[, d$names, drop = FALSE]
  if (nrow(x) == 0L || any(!is.finite(x))) stop("newdata must have finite values and at least one row", call. = FALSE)
  X <- sweep(sweep(x, 2, d$center, "-"), 2, d$scale, "/")
  o <- .obs_vector(offset, nrow(X), "offset", 0) +
    .obs_vector(formula_offset, nrow(X), "formula offset", 0)
  if (any(!is.finite(o))) stop("offset must be finite", call. = FALSE)
  attr(X, "offset") <- o
  X
}

.predict_weights <- function(object, newdata, weights = NULL) {
  d <- object$design
  n <- if (is.null(newdata)) d$n else nrow(newdata)
  family <- if (is.null(object$family)) "gaussian" else object$family
  if (is.null(newdata) && is.null(weights)) weights <- d$weights
  .check_weights(.obs_vector(weights, n, "weights", 1), family)
}
