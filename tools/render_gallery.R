# Run from the repository root after R CMD INSTALL .
# Use the current checkout so the figures match the current graphics API.
suppressPackageStartupMessages(library(protectBayes))
stopifnot(file.exists("DESCRIPTION"), dir.exists("docs"))
if (!capabilities("cairo")) stop("The gallery exporter needs R with Cairo support")

set.seed(8319)
n <- 70
z <- function() stats::rnorm(n)
daily <- data.frame(
  temperature = stats::runif(n, -4, 22), occupancy = z(),
  hour_mix = z(), humidity = z(), wind = z(), cloud = z(), traffic = z(),
  weekday = stats::rbinom(n, 1, .7)
)
curve <- function(t) ((t - 13) / 10)^2
daily$temp_curve <- curve(daily$temperature)
daily$demand <- with(daily,
  68 + 13 * temp_curve - .27 * temperature + 5.1 * occupancy + 1.8 * hour_mix -
    1.6 * humidity + .7 * wind + 2.4 * weekday + stats::rnorm(n, sd = 5.0))
form <- demand ~ temperature + temp_curve + occupancy + hour_mix + humidity + wind +
  cloud + traffic + weekday
protected <- c("temperature", "temp_curve", "occupancy")
lasso <- protect_lasso(form, daily, protected = protected,
  draws = 800, warmup = 800, seed = 109L)
elastic <- protect_elastic_net(form, daily, protected = protected,
  lasso = 1.2, ridge = .35, draws = 800, warmup = 700, seed = 197L)
held <- data.frame(temperature = seq(-6, 25, length.out = 25L),
  occupancy = 0, hour_mix = 0, humidity = 0, wind = 0, cloud = 0,
  traffic = 0, weekday = 1)
held$temp_curve <- curve(held$temperature)
held$demand <- with(held, 68 + 13 * temp_curve - .27 * temperature + 2.4)
at <- seq(1, nrow(held), by = 2L)
set.seed(602)
seen <- rep(NA_real_, nrow(held))
seen[at] <- held$demand[at] + stats::rnorm(length(at), sd = 5.0)

target <- "docs/figures"
dir.create(target, recursive = TRUE, showWarnings = FALSE)
write_figure <- function(name, draw, width = 10.8, height = 5.3, png = FALSE) {
  grDevices::svg(file.path(target, paste0(name, ".svg")),
    width = width, height = height, family = "sans")
  tryCatch(draw(), finally = invisible(grDevices::dev.off()))
  if (png) {
    grDevices::png(file.path(target, paste0(name, ".png")),
      width = width, height = height, units = "in", res = 130,
      type = "cairo", family = "sans")
    tryCatch(draw(), finally = invisible(grDevices::dev.off()))
  }
}

write_figure("coefficients", function() plot(lasso, type = "intervals", level = .95,
  terms = setdiff(names(coef(lasso)), "(Intercept)"),
  main = "Daily energy demand | protected Lasso"), width = 10, height = 6.2, png = TRUE)
write_figure("predictions", function() plot(elastic, type = "prediction",
  newdata = held, index = held$temperature, observed = seen, level = .90,
  main = "Daily demand on a temperature grid | elastic net",
  xlab = "Outside temperature (degrees Celsius)", ylab = "Daily demand (simulated units)"),
  width = 10, height = 5.7, png = TRUE)
write_figure("diagnostics", function() plot(elastic, type = "diagnostics",
  main = "Chain diagnostics | elastic net"), width = 10, height = 6.2)
write_figure("trace", function() plot(elastic, type = "trace",
  parameter = "temp_curve", main = "Retained draws for the temperature curve | elastic net"),
  width = 10, height = 4.8)
