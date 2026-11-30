# Run from the repository root: Rscript examples/fieldnotes/run.R elections
library(protectBayes)
args <- commandArgs(trailingOnly = TRUE)
case <- args[1]
cache <- if (length(args) >= 2L) args[2] else "fieldnotes-output/data"
folder <- "examples/fieldnotes"
sources <- read.csv(file.path(folder, "sources.csv"))
stopifnot(length(case) == 1L, case %in% sources$case)
source_row <- sources[sources$case == case, ]
dir.create(cache, showWarnings = FALSE, recursive = TRUE)
path <- file.path(cache, paste0(case, if (case == "growth") ".rda" else ".csv"))
if (!file.exists(path)) download.file(source_row$url, path, mode = "wb")
stopifnot(digest::digest(file = path, algo = "sha256") == source_row$sha256)
if (case == "growth") {
  load(path)
  d <- as.data.frame(GrowthData)
} else {
  d <- read.csv(path, check.names = FALSE)
  d$rownames <- NULL
}

if (case == "elections") {
  key <- paste(d$state, d$year)
  d$lag4 <- d$demVote[match(paste(d$state, d$year - 4), key)]
  d$lag8 <- d$demVote[match(paste(d$state, d$year - 8), key)]
  d <- subset(d, year >= 1972 & complete.cases(lag4, lag8))
  d <- d[order(d$state, d$year), ]
  d$south <- as.integer(d$south)
  target <- "demVote"; features <- c("lag4", "lag8", "south"); keep <- "lag4"
} else if (case == "growth") {
  target <- "Outcome"; features <- setdiff(names(d), c(target, "intercept")); keep <- "gdpsh465"
} else if (case == "birth") {
  target <- "low"; features <- c("age", "lwt", "smoke", "ptl", "ht", "ui")
  keep <- c("smoke", "ht")
} else if (case == "psychology") {
  keys <- list(sociability = c("-E1", "-E2", "E3", "E5"),
               agreeableness = c("-A1", "A2", "A3", "A4", "A5"),
               conscientiousness = c("C1", "C2", "C3", "-C4", "-C5"),
               neuroticism = paste0("N", 1:5), openness = c("O1", "-O2", "O3", "O4", "-O5"))
  for (name in names(keys)) {
    items <- sapply(keys[[name]], function(key) {
      if (startsWith(key, "-")) 7 - d[[substring(key, 2)]] else d[[key]]
    })
    d[[name]] <- rowMeans(items)
  }
  target <- "E4"; features <- c(names(keys), "age"); keep <- "sociability"
} else if (case == "survey") {
  d$age_curve <- ((d$age - 45) / 10)^2
  d$female <- as.integer(d$gender == "female")
  d$us_born <- as.integer(d$nativeBorn == "yes")
  d$decade <- (d$year - 2000) / 10
  target <- "vocab"; features <- c("educ", "age", "age_curve", "us_born", "female", "decade")
  keep <- "educ"
} else if (case == "finance") {
  change <- 100 * diff(log(as.matrix(d)))
  i <- 21:nrow(change)
  d <- as.data.frame(change[i - 1, ])
  names(d) <- paste0("lag_", names(d))
  d$past5 <- vapply(i, function(j) mean(change[(j - 5):(j - 1), "DAX"]), numeric(1))
  d$past20_abs <- vapply(i, function(j) mean(abs(change[(j - 20):(j - 1), "DAX"])), numeric(1))
  features <- names(d); target <- "target"; keep <- "lag_DAX"
  d$target <- change[i, "DAX"]
} else {
  target <- "Fertility"; features <- setdiff(names(d), target); keep <- "Education"
}
d <- d[complete.cases(d[, c(target, features)]), ]
test_sets <- switch(case, elections = list(which(d$year > 2004)),
                    survey = list(which(d$year > 2010)), finance = list(tail(seq_len(nrow(d)), 400)))
if (is.null(test_sets)) {
  rows <- read.csv(file.path(folder, "test-rows.csv"))
  rows <- rows[rows$case == case, ]
  test_sets <- split(rows$row, rows$fold)
}
binary <- case == "birth"
held_out <- list()
for (i in seq_along(test_sets)) {
  test <- test_sets[[i]]
  train <- setdiff(seq_len(nrow(d)), test)
  y <- d[[target]][train]
  center <- if (binary) 0 else mean(y)
  scale <- if (binary) 1 else sd(y)
  out <- data.frame(observed = d[[target]][test])
  for (label in c("common", "protected")) {
    options <- list(x = as.matrix(d[train, features]), y = (y - center) / scale,
                    protected = if (label == "common") character() else keep,
                    draws = 1000, warmup = 500, chains = 4, seed = 420L + i,
                    family = if (binary) "binomial" else "gaussian")
    if (case %in% c("elections", "psychology", "statistics")) {
      fit <- do.call(protect_lasso, c(options, list(protected_rate = 1)))
    } else {
      fit <- do.call(protect_elastic_net, c(options, list(lasso = 1, ridge = 1, protected_sd = 2.5)))
    }
    out[[label]] <- center + scale * predict(fit, newdata = as.matrix(d[test, features]))
  }
  held_out[[i]] <- out
}
scores <- do.call(rbind, held_out)
stopifnot(all(is.finite(as.matrix(scores))))
loss <- colMeans((scores[c("common", "protected")] - scores$observed)^2)
print(if (binary) loss else sqrt(loss), digits = 7)
