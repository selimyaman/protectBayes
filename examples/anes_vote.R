# Run from the root of the R repository: Rscript examples/anes_vote.R
library(protectBayes)

survey <- read.delim("examples/anes96.tsv", quote = "'", check.names = FALSE)
test <- seq_len(nrow(survey)) %% 5L == 0L
baseline <- mean((mean(survey$vote[!test]) - survey$vote[test])^2)
cat(sprintf("Training-share baseline | Brier %.5f\n", baseline))
priors <- list(Common = character(), Protected = c("PID", "selfLR"))

for (prior in names(priors)) {
  fit <- protect_elastic_net(
    vote ~ PID + selfLR + age + educ + income + TVnews,
    data = survey[!test, ], protected = priors[[prior]], family = "binomial",
    lasso = 1, ridge = 1, protected_sd = 2.5,
    draws = 1000, warmup = 500, chains = 4, seed = 1996
  )
  probability <- predict(fit, survey[test, ])
  stopifnot(length(probability) == 188L, all(is.finite(probability)),
            all(probability >= 0 & probability <= 1))
  brier <- mean((probability - survey$vote[test])^2)
  cat(sprintf("%s prior | %d training, %d held out | Brier %.5f\n",
              prior, sum(!test), sum(test), brier))
  print(summary(fit), row.names = FALSE, digits = 5)
}
