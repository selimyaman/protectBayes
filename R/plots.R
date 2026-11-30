.pb_palette <- function() {
  list(ink = "#182F46", muted = "#4A6279", grid = "#D9E5ED",
       paper = "#F4F8FC", white = "#FFFFFF", teal = "#087F75",
       teal_fill = "#B5DDD6", blue = "#476584", light_blue = "#DCE9F5",
       orange = "#A64421", border = "#BACAD8",
       chain = c("#087F75", "#B04A23", "#3F65B6", "#804F8C", "#846700", "#297C9E"))
}

.pb_range <- function(z, at_least = NULL) {
  r <- range(c(z, at_least), finite = TRUE)
  if (any(!is.finite(r))) return(c(-1, 1))
  if (diff(r) == 0) {
    d <- max(0.1, abs(r[1]) * 0.1)
    r <- r + c(-d, d)
  }
  r
}

.pb_name <- function(x) {
  label <- c(gaussian = "Gaussian", binomial = "Bernoulli", poisson = "Poisson")
  paste(label[[.fit_family(x)]], if (x$method == "lasso") "BPL" else "BPEN")
}

.pb_percent <- function(level) {
  paste0(format(100 * level, trim = TRUE, digits = 5), "%")
}

.pb_keep <- function(all, terms) {
  if (is.null(terms)) return(seq_along(all))
  if (!is.character(terms) || !length(terms) || anyNA(terms) || anyDuplicated(terms))
    stop("terms must be unique, nonmissing parameter names", call. = FALSE)
  j <- match(terms, all)
  if (anyNA(j)) stop("Unknown terms: ", paste(terms[is.na(j)], collapse = ", "), call. = FALSE)
  j
}

.pb_plot_window <- function(xlim, ylim, xlab, ylab, dots = list()) {
  args <- utils::modifyList(list(x = xlim, y = ylim, type = "n",
    xlim = xlim, ylim = ylim, axes = FALSE, ann = TRUE,
    xlab = xlab, ylab = ylab, bty = "n", xaxs = "i", yaxs = "i"), dots)
  # The figure's layers and axes are drawn below. A duplicate graphics option
  # in ... overrides the window's default without calling plot() twice.
  args$axes <- FALSE
  args$type <- "n"
  do.call(graphics::plot.default, args)
}

.pb_header <- function(title, subtitle, p) {
  graphics::mtext(title, side = 3, adj = 0, line = 2.55,
                  font = 2, cex = 1.23, col = p$ink)
  graphics::mtext(subtitle, side = 3, adj = 0, line = 1.14,
                  cex = 0.75, col = p$muted)
}

.pb_ticks <- function(side, at = NULL, labels = TRUE, ...) {
  if (is.null(at)) {
    graphics::axis(side, labels = labels, tick = FALSE, ...)
  } else {
    graphics::axis(side, at = at, labels = labels, tick = FALSE, ...)
  }
}

.pb_rect <- function(p) {
  u <- graphics::par("usr")
  graphics::rect(u[1], u[3], u[2], u[4], col = p$paper, border = NA)
}

.pb_footer <- function(text, p) {
  graphics::mtext(text, side = 1, line = 4.1, adj = 0, cex = 0.7, col = p$muted)
}

.pb_interval_data <- function(x, level, terms) {
  b <- .flat_beta(x)
  j <- .pb_keep(colnames(b), terms)
  qq <- apply(b[, j, drop = FALSE], 2L, stats::quantile,
              probs = c((1 - level) / 2, 0.25, 0.75, (1 + level) / 2),
              names = FALSE)
  group <- c(if (x$design$intercept) "Intercept",
             ifelse(x$design$protected, "Protected", "Exploratory"))
  data.frame(term = colnames(b)[j], center = colMeans(b[, j, drop = FALSE]),
             lo = qq[1, ], mid_lo = qq[2, ], mid_hi = qq[3, ], hi = qq[4, ],
             group = group[j], row.names = NULL)
}

.pb_interval_plot <- function(x, level, terms, main, xlab, ylab, dots, p) {
  d <- .pb_interval_data(x, level, terms)
  rows <- rev(seq_len(nrow(d)))
  cols <- c(Protected = p$teal, Exploratory = p$blue, Intercept = p$orange)[d$group]
  glyph <- c(Protected = 18L, Exploratory = 16L, Intercept = 15L)[d$group]
  term_cex <- max(0.50, min(0.87, 22 / nrow(d)))
  # Fit rather than truncate long factor/interaction labels on small devices.
  left <- min(0.43 * graphics::par("fin")[1],
              max(1.25, graphics::strwidth(d$term, units = "inches",
                                             cex = term_cex) + 0.35))
  graphics::par(mai = c(1.07, left, 0.90, 0.24))
  lim <- .pb_range(c(d$lo, d$hi), 0)
  lim <- lim + c(-0.055, 0.055) * diff(lim)
  if (is.null(xlab)) {
    xlab <- c(gaussian = "Coefficient (original scale)",
              binomial = "Coefficient (log-odds scale)",
              poisson = "Coefficient (log-mean scale)")[[.fit_family(x)]]
  }
  .pb_plot_window(lim, c(0.4, nrow(d) + 0.6), xlab, if (is.null(ylab)) "" else ylab, dots)
  .pb_rect(p)
  usr <- graphics::par("usr")
  even <- rows[rows %% 2L == 0L]
  if (length(even)) graphics::rect(usr[1], even - 0.5, usr[2], even + 0.5,
                                   col = p$white, border = NA)
  graphics::abline(v = graphics::axTicks(1), col = p$grid, lwd = 0.8)
  graphics::abline(v = 0, col = p$muted, lty = 2, lwd = 1)
  graphics::segments(d$lo, rows, d$hi, rows, col = cols, lwd = 1.5)
  if (level > 0.5) graphics::segments(d$mid_lo, rows, d$mid_hi, rows, col = cols, lwd = 4.4)
  graphics::points(d$center, rows, pch = glyph, col = cols, cex = 1.12)
  .pb_ticks(1, cex.axis = 0.83, col.axis = p$muted)
  .pb_ticks(2, at = rows, labels = d$term, las = 1,
            cex.axis = term_cex, col.axis = p$ink)
  caption <- if (level > 0.5) {
    paste0(.pb_percent(level), " interval (thin)  /  50% interval (thick)  /  posterior mean (marker)")
  } else paste0(.pb_percent(level), " equal-tailed interval  /  posterior mean (marker)")
  .pb_header(main, paste(.pb_name(x), "|", caption), p)
  key <- c(Protected = "Protected (diamond)", Exploratory = "Exploratory (circle)",
           Intercept = "Intercept (square)")
  .pb_footer(paste(unname(key[names(key) %in% d$group]), collapse = "   /   "), p)
}

.pb_predict_data <- function(x, newdata, index, observed, level, seed,
                             offset, weights, predictive) {
  e <- posterior_epred(x, newdata, offset)
  n <- ncol(e)
  seq_index <- is.null(index)
  if (seq_index) index <- seq_len(n)
  if ((is.numeric(index) || inherits(index, "Date") || inherits(index, "POSIXct")) &&
      is.null(dim(index))) index <- as.numeric(index)
  else stop("index must be numeric, Date or POSIXct", call. = FALSE)
  if (length(index) != n || any(!is.finite(index)))
    stop("index must have one finite value per prediction row", call. = FALSE)
  if (is.null(observed) && is.null(newdata)) observed <- .fit_response(x)
  if (identical(observed, FALSE)) observed <- NULL
  if (!is.null(observed)) {
    if (!is.numeric(observed) || !is.null(dim(observed)) || length(observed) != n ||
        any(is.infinite(observed)))
      stop("observed must be a numeric vector with one value per prediction row", call. = FALSE)
    .validate_glm_y(observed[!is.na(observed)], .fit_family(x))
  }
  q <- function(y, type = 7L) apply(y, 2L, stats::quantile,
    probs = c((1 - level) / 2, (1 + level) / 2), names = FALSE, type = type)
  ci <- q(e)
  pi <- if (predictive) q(posterior_predict(x, newdata, seed, offset, weights),
                          if (.fit_family(x) == "gaussian") 7L else 1L)
  data.frame(index = index, mean = colMeans(e), lo = ci[1, ], hi = ci[2, ],
    pred_lo = if (predictive) pi[1, ] else NA_real_,
    pred_hi = if (predictive) pi[2, ] else NA_real_,
    observed = if (is.null(observed)) NA_real_ else observed,
    row.names = NULL)
}

.pb_predict_plot <- function(x, newdata, index, observed, level, seed, offset,
                              weights, predictive, main, xlab, ylab, dots, p) {
  d <- .pb_predict_data(x, newdata, index, observed, level, seed, offset, weights, predictive)
  d <- d[order(d$index), , drop = FALSE]
  # Only connect intervals if the caller intentionally supplied a unique
  # ordered predictor/index. Training rows are not a continuous curve.
  curve <- !is.null(index) && nrow(d) > 1L && !anyDuplicated(d$index)
  date <- inherits(index, "Date")
  # Date indexes are formatted as dates; POSIX indexes as local clock times.
  datetime <- inherits(index, "POSIXct")
  family <- .fit_family(x)
  xl <- .pb_range(d$index)
  yl <- .pb_range(unlist(d[, -1L]), if (family == "binomial") c(0, 1))
  xl <- xl + c(-0.027, 0.027) * diff(xl)
  yl <- yl + c(-0.045, 0.045) * diff(yl)
  if (is.null(xlab)) xlab <- if (is.null(index)) "Observation" else if (date) "Date" else if (datetime) "Time" else "Index"
  if (is.null(ylab)) ylab <- c(gaussian = "Response", binomial = "Event probability / outcome",
                               poisson = "Count")[[family]]
  .pb_plot_window(xl, yl, xlab, ylab, dots)
  .pb_rect(p)
  graphics::abline(h = graphics::axTicks(2), col = p$white, lwd = 1.2)
  xx <- d$index
  if (curve) {
    if (predictive) graphics::polygon(c(xx, rev(xx)), c(d$pred_lo, rev(d$pred_hi)),
                                       col = p$light_blue, border = NA)
    graphics::polygon(c(xx, rev(xx)), c(d$lo, rev(d$hi)), col = p$teal_fill, border = NA)
    graphics::lines(xx, d$mean, col = p$teal, lwd = 2.6)
  } else {
    if (predictive) graphics::segments(xx, d$pred_lo, xx, d$pred_hi, col = p$light_blue, lwd = 2.8)
    graphics::segments(xx, d$lo, xx, d$hi, col = p$teal, lwd = 1.5)
    graphics::points(xx, d$mean, pch = 16, col = p$teal, cex = 0.56)
  }
  if (any(!is.na(d$observed))) {
    graphics::points(xx, d$observed, pch = 21, bg = p$white, col = p$orange,
                       cex = 0.65, lwd = 1)
  }
  if (date) {
    graphics::axis.Date(1, as.Date(xl, origin = "1970-01-01"), tick = FALSE,
                        cex.axis = 0.81, col.axis = p$muted)
  } else if (datetime) {
    zone <- attr(index, "tzone")
    if (is.null(zone)) zone <- ""
    graphics::axis.POSIXct(1, as.POSIXct(xl, origin = "1970-01-01", tz = zone[1]),
                           tick = FALSE, cex.axis = 0.81, col.axis = p$muted)
  } else .pb_ticks(1, cex.axis = 0.81, col.axis = p$muted)
  .pb_ticks(2, las = 1, cex.axis = 0.81, col.axis = p$muted)
  .pb_header(main, paste(.pb_name(x), "|", .pb_percent(level), "equal-tailed intervals"), p)
  .pb_footer(paste(c("Teal: posterior mean + credible interval",
                     if (predictive) "Pale blue: predictive interval",
                     if (any(!is.na(d$observed))) "Rust: observed"), collapse = "   /   "), p)
}

.pb_trace_plot <- function(x, parameter, main, xlab, ylab, dots, p) {
  bnm <- dimnames(x$beta)[[3]]
  j <- match(parameter, bnm)
  if (!is.na(j)) {
    b <- matrix(x$beta[, , j, drop = FALSE], nrow = dim(x$beta)[1L])
  } else if (parameter %in% c("sigma", "lambda") && !is.null(x[[parameter]])) {
    b <- x[[parameter]]
  } else stop("Unknown parameter: ", parameter, call. = FALSE)
  t <- seq_len(nrow(b))
  range_y <- .pb_range(b)
  range_y <- range_y + c(-0.08, 0.08) * diff(range_y)
  .pb_plot_window(.pb_range(t), range_y, if (is.null(xlab)) "Retained draw" else xlab,
                   if (is.null(ylab)) parameter else ylab, dots)
  .pb_rect(p)
  graphics::abline(h = graphics::axTicks(2), col = p$white, lwd = 1.2)
  cols <- rep_len(p$chain, ncol(b))
  ltys <- rep(rep_len(1:6, ceiling(ncol(b) / length(p$chain))),
               each = length(p$chain), length.out = ncol(b))
  for (i in seq_len(ncol(b))) {
    if (nrow(b) == 1L) graphics::points(t, b[, i], pch = 16, col = cols[i])
    else graphics::lines(t, b[, i], col = cols[i], lty = ltys[i], lwd = 1.15)
  }
  .pb_ticks(1, cex.axis = 0.81, col.axis = p$muted)
  .pb_ticks(2, las = 1, cex.axis = 0.81, col.axis = p$muted)
  .pb_header(main, paste(.pb_name(x), "|", parameter, "|", ncol(b),
                         if (ncol(b) == 1L) "chain" else "chains"), p)
  if (ncol(b) <= 6L) {
    graphics::legend("topright", legend = paste("Chain", seq_len(ncol(b))),
                     lty = ltys, col = cols, horiz = ncol(b) < 5L,
                     lwd = 1.65, cex = 0.72, bg = p$white, box.col = p$border,
                     text.col = p$ink, inset = 0.018)
  }
  .pb_footer("Look for chains that overlap without persistent drift.", p)
}

.pb_diagnostic_plot <- function(x, terms, main, dots, p) {
  d <- diagnostics(x)
  key <- as.character(d$variable)
  beta <- startsWith(key, "beta:")
  labels <- ifelse(beta, sub("^beta:", "", key), key)
  colliding <- duplicated(labels) | duplicated(labels, fromLast = TRUE)
  labels[colliding & !beta] <- paste0(labels[colliding & !beta], " (sampler)")
  if (!is.null(terms)) {
    # Accept friendly labels and the canonical names returned by diagnostics().
    resolved <- terms
    j <- match(terms, key)
    hit <- !is.na(j)
    resolved[hit] <- labels[j[hit]]
    use <- .pb_keep(labels, resolved)
    d <- d[use, , drop = FALSE]
    labels <- labels[use]
  }
  rows <- rev(seq_len(nrow(d)))
  finite_ess <- c(d$ess_bulk, d$ess_tail)
  finite_ess <- finite_ess[is.finite(finite_ess) & finite_ess > 0]
  ess_xlim <- .pb_range(log10(c(1, 400, finite_ess)))
  rh_xlim <- .pb_range(d$rhat, c(0.99, 1.02))
  rh_xlim <- rh_xlim + c(-0.08, 0.08) * diff(rh_xlim)
  main <- if (is.null(main)) "Chain diagnostics" else main
  term_cex <- max(0.50, min(0.86, 22 / nrow(d)))
  size <- graphics::par("fin")
  left <- min(size[1] * 0.36,
              max(1.0, graphics::strwidth(labels, units = "inches",
                                           cex = term_cex) + 0.32))
  graphics::par(mai = c(1.07, left, 0.91, 0.25))
  .pb_plot_window(c(0, 1), c(0.4, nrow(d) + 0.6), "", "", dots)
  yr <- graphics::par("usr")[3:4]
  left_panel <- c(0, 0.45)
  right_panel <- c(0.53, 1)
  map_rh <- function(a) (a - rh_xlim[1]) / diff(rh_xlim) * diff(left_panel) + left_panel[1]
  ess_xlim <- ess_xlim + c(-0.08, 0.08)
  map_ess <- function(a) (log10(a) - ess_xlim[1]) / diff(ess_xlim) * diff(right_panel) + right_panel[1]
  graphics::rect(left_panel[1], yr[1], left_panel[2], yr[2], col = p$paper, border = NA)
  graphics::rect(right_panel[1], yr[1], right_panel[2], yr[2], col = p$paper, border = NA)
  graphics::segments(left_panel[1], rows, left_panel[2], rows, col = p$white)
  graphics::segments(right_panel[1], rows, right_panel[2], rows, col = p$white)
  graphics::segments(map_rh(1.01), yr[1], map_rh(1.01), yr[2], col = p$orange,
                     lty = 2, lwd = 1.25)
  graphics::segments(map_ess(400), yr[1], map_ess(400), yr[2], col = p$orange,
                     lty = 2, lwd = 1.25)
  ok <- is.finite(d$rhat)
  graphics::points(map_rh(d$rhat[ok]), rows[ok], pch = 16, cex = 0.91,
                   col = ifelse(d$rhat[ok] >= 1.01, p$orange, p$teal))
  if (any(!ok)) graphics::text(rep(mean(left_panel), sum(!ok)), rows[!ok],
                                "NA", col = p$muted, cex = 0.68)
  .pb_ticks(2, at = rows, labels = labels, las = 1, col.axis = p$ink, cex.axis = term_cex)
  rt <- pretty(rh_xlim, n = 4)
  rt <- rt[rt >= rh_xlim[1] & rt <= rh_xlim[2]]
  .pb_ticks(1, at = map_rh(rt), labels = format(rt, trim = TRUE),
            col.axis = p$muted, cex.axis = 0.77)
  pairs <- is.finite(d$ess_bulk) & d$ess_bulk > 0 & is.finite(d$ess_tail) & d$ess_tail > 0
  if (any(pairs)) graphics::segments(map_ess(d$ess_bulk[pairs]), rows[pairs] + 0.10,
                                        map_ess(d$ess_tail[pairs]), rows[pairs] - 0.10,
                                        col = p$border, lwd = 1.25)
  for (metric in c("ess_bulk", "ess_tail")) {
    ok <- is.finite(d[[metric]]) & d[[metric]] > 0
    is_bulk <- metric == "ess_bulk"
    graphics::points(map_ess(d[[metric]][ok]), rows[ok] + if (is_bulk) 0.10 else -0.10,
                     pch = if (is_bulk) 16 else 17, col = if (is_bulk) p$teal else p$blue,
                     cex = 0.88)
  }
  missing_both <- !is.finite(d$ess_bulk) & !is.finite(d$ess_tail)
  if (any(missing_both)) graphics::text(rep(mean(right_panel), sum(missing_both)),
                                          rows[missing_both], "NA", col = p$muted, cex = 0.68)
  ticks <- sort(unique(c(10^seq(floor(ess_xlim[1]), ceiling(ess_xlim[2])), 400)))
  ticks <- ticks[log10(ticks) >= ess_xlim[1] & log10(ticks) <= ess_xlim[2]]
  # Follow scale spacing: use the dashed guide itself instead of a near-duplicate.
  ticks <- ticks[abs(log10(ticks / 400)) > 0.16 | ticks == 400]
  .pb_ticks(1, at = map_ess(ticks), labels = format(ticks, trim = TRUE, big.mark = ",",
             scientific = FALSE), col.axis = p$muted, cex.axis = 0.77)
  .pb_header(main, paste(.pb_name(x), "| Rank-normalized diagnostics"), p)
  graphics::mtext("Split R-hat", side = 1, at = mean(left_panel), line = 2.0,
                  font = 2, cex = 0.89, col = p$ink)
  graphics::mtext("Effective sample size (log scale)", side = 1, at = mean(right_panel),
                  line = 2.0, font = 2, cex = 0.89, col = p$ink)
  .pb_footer("Dashed guides: R-hat 1.01, ESS 400  /  Bulk (circle), tail (triangle)", p)
}

#' Visualize Partially Protected Model Fits
#'
#' Four base-R views for both fitting methods and all supported families.
#'
#' @param x A fitted `protect_fit` object.
#' @param type `"intervals"` draws coefficient intervals; `"trace"` shows one
#'   parameter by chain; `"prediction"` shows uncertainty on the response scale;
#'   `"diagnostics"` shows rank-normalized split R-hat and bulk/tail ESS.
#' @param parameter Coefficient name for a trace. Also accepts `"sigma"` or
#'   `"lambda"` when present and not masked by a coefficient of the same name.
#' @param level Probability of the equal-tailed credible and predictive intervals.
#' @param ... Additional base graphics options for the primary plotting window,
#'   such as `xlim` or `ylim`. Marks, colors, and axes use the package theme.
#' @param terms Optional character vector selecting or ordering coefficient
#'   names for `"intervals"` or parameter labels for `"diagnostics"`. Diagnostics
#'   also accept the canonical names returned by `diagnostics()`.
#' @param newdata Optional prediction data; see [posterior_epred()].
#' @param index Optional numeric, Date or POSIXct vector, one value per prediction
#'   row. A unique supplied index produces a curve sorted by index; otherwise
#'   intervals are drawn for individual rows.
#' @param observed Optional numeric outcomes, one per prediction row; use NA
#'   where observations are not available. Defaults to training outcomes only
#'   when `newdata` is NULL. Use `FALSE` to hide them.
#' @param seed Reproducibility seed for posterior predictive draws. The caller's
#'   RNG state is preserved.
#' @param offset,weights Optional prediction offsets and weights; see
#'   [posterior_predict()].
#' @param predictive Logical: include predictive intervals, which account for
#'   observation variability in addition to uncertainty in the mean.
#' @param main Optional title for the figure.
#' @param xlab,ylab Optional axis labels used by all single-panel views.
#' @details Coefficients are on the original predictor scale; for Bernoulli and
#'   Poisson fits they are still on the log-odds and log-mean scales respectively.
#'   The thin interval has probability `level` and, when `level > .5`, the thick
#'   interval shows the central 50%. Marker shapes distinguish protected terms,
#'   exploratory terms and the unpenalized or separately-prioritized intercept.
#'   Deciding whether a coefficient is important is not part of this plot.
#'
#'   A prediction view's teal layer summarizes draws of the conditional
#'   mean (event probability for binomial fits); its pale blue interval is
#'   for a new outcome, not the mean. For Bernoulli data this interval can span
#'   0 to 1 and can collapse at an endpoint. Use `predictive = FALSE` to focus on
#'   uncertainty in the probability.
#'
#'   Diagnostic guides are R-hat 1.01 and ESS 400; they are not pass/fail
#'   guarantees. Unavailable diagnostic statistics are marked NA.
#' @return The fitted object, invisibly. The figure is drawn on the active device.
#' @examples
#' d <- data.frame(exposure = seq(-1, 1, length.out = 21))
#' d$y <- 2 * d$exposure + cos(seq_len(nrow(d)))
#' f <- protect_elastic_net(y ~ exposure, d, protected = "exposure",
#'                         draws = 45, warmup = 45, chains = 2)
#' plot(f)
#' plot(f, type = "prediction", newdata = d, index = d$exposure, observed = d$y)
#' plot(f, type = "trace", parameter = "exposure")
#' plot(f, type = "diagnostics")
#' @export
plot.protect_fit <- function(x, type = c("intervals", "trace", "prediction", "diagnostics"),
                             parameter = dimnames(x$beta)[[3]][1], level = 0.95, ...,
                             terms = NULL, newdata = NULL, index = NULL, observed = NULL,
                             seed = 123, offset = NULL, weights = NULL, predictive = TRUE,
                             main = NULL, xlab = NULL, ylab = NULL) {
  if (!inherits(x, "protect_fit")) stop("x must be a protect_fit", call. = FALSE)
  type <- match.arg(type)
  .level(level)
  .flag(predictive, "predictive")
  p <- .pb_palette()
  dots <- list(...)
  old <- graphics::par(c("mar", "mgp", "las", "tcl", "col", "fg"))
  on.exit(graphics::par(old), add = TRUE)
  graphics::par(mar = c(5.35, 4.9, 4.55, 1.15), mgp = c(1.8, 0.48, 0),
                las = 1, tcl = 0, fg = p$ink, col = p$ink)
  if (is.null(main)) main <- switch(type,
    intervals = "Coefficient posteriors", trace = "Posterior trace",
    prediction = "Posterior predictions", diagnostics = "Chain diagnostics")
  if (type == "intervals") {
    .pb_interval_plot(x, level, terms, main, xlab, ylab, dots, p)
  } else if (type == "prediction") {
    .pb_predict_plot(x, newdata, index, observed, level, seed, offset, weights,
                     predictive, main, xlab, ylab, dots, p)
  } else if (type == "trace") {
    if (!is.character(parameter) || length(parameter) != 1L || is.na(parameter))
      stop("parameter must be one coefficient or sampler parameter name", call. = FALSE)
    .pb_trace_plot(x, parameter, main, xlab, ylab, dots, p)
  } else .pb_diagnostic_plot(x, terms, main, dots, p)
  invisible(x)
}
