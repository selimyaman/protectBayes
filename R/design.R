.design <- function(formula, data, x, y, protected, standardize, intercept) {
  .flag(standardize, "standardize")
  .flag(intercept, "intercept")
  if (!is.character(protected) || anyNA(protected) || anyDuplicated(protected))
    stop("protected must contain unique, non-missing names", call. = FALSE)
  terms <- xlevels <- contrasts <- assign <- NULL
  if (!is.null(formula)) {
    if (!inherits(formula, "formula") || length(formula) != 3L)
      stop("formula must be a two-sided formula", call. = FALSE)
    if (!is.null(x) || !is.null(y)) stop("Supply formula/data or x/y, not both", call. = FALSE)
    mf <- stats::model.frame(formula, data, na.action = stats::na.fail,
                             drop.unused.levels = TRUE)
    terms <- attr(mf, "terms")
    if (length(attr(terms, "offset"))) stop("Offsets are not supported", call. = FALSE)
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
  center <- if (intercept) colMeans(x) else rep(0, ncol(x))
  scale <- if (standardize) apply(x, 2, stats::sd) else rep(1, ncol(x))
  # Constant columns duplicate the intercept or are unidentified even without it.
  if (any(apply(x, 2, stats::sd) == 0))
    stop("Constant predictor columns are not supported; remove them", call. = FALSE)
  if (any(!is.finite(scale) | scale <= 0)) stop("Invalid predictor scales", call. = FALSE)
  X <- sweep(sweep(x, 2, center, "-"), 2, scale, "/")
  ym <- if (intercept) mean(y) else 0
  if (any(!is.finite(X)) || any(!is.finite(y - ym))) stop("Data scaling overflow", call. = FALSE)
  list(X = X, y = y - ym, y_center = ym, center = center, scale = scale,
       names = nm, protected = mask, protected_requested = protected,
       intercept = intercept, terms = terms, xlevels = xlevels, contrasts = contrasts,
       n = nrow(x), p = ncol(x), standardize = standardize)
}
.new_matrix <- function(object, newdata) {
  d <- object$design
  if (is.null(newdata)) return(d$X)
  if (!is.null(d$terms)) {
    tt <- stats::delete.response(d$terms)
    mf <- stats::model.frame(tt, newdata, na.action = stats::na.fail, xlev = d$xlevels)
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
  sweep(sweep(x, 2, d$center, "-"), 2, d$scale, "/")
}
