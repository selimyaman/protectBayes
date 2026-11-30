# How do I give two predictors their own prior?

Suppose baseline response and age are specified in your analysis plan, and two additional predictors are exploratory. With a partially protected elastic net you can fix a normal prior for the first two while sharing elastic net penalties across the others. Choose the protected set before inspecting the outcome.

## Install

```r
if (!requireNamespace("remotes", quietly = TRUE)) install.packages("remotes")
remotes::install_url("https://github.com/selimyaman/protectBayes/archive/3ecd2a313e3c0e908142d56a31ad1a1398d98169.tar.gz")
```

## Fit and check

```r
library(protectBayes)
set.seed(17)
d <- as.data.frame(matrix(rnorm(80 * 4), ncol = 4))
names(d) <- c("baseline", "age_z", "x1", "x2")
d$y <- 2 + d$baseline + 0.4 * d$age_z + rnorm(80)
fit <- protect_elastic_net(
  y ~ baseline + age_z + x1 + x2, data = d,
  protected = c("baseline", "age_z"), lasso = 1, ridge = 1,
  protected_sd = 2, chains = 4, warmup = 300, draws = 500, seed = 27
)
slopes <- subset(summary(fit), term != "(Intercept)")
print(slopes[c("term", "mean", "lower", "upper", "protected")], row.names = FALSE)
stopifnot(setequal(slopes$term[slopes$protected], c("baseline", "age_z")))
print(diagnostics(fit))
```

The four slope rows should mark only `baseline` and `age_z` as protected. Their normal prior has mean zero and SD 2 on the standardized predictor scale. Increase or decrease that SD to check prior sensitivity. The reported coefficients are back on the input scale. The interval columns are posterior quantiles. A zero inside an interval does not imply that the sampler selected a coefficient of zero.

[Run this example in Python](https://selimyaman.github.io/protectbayes-python/docs/protect-two-predictors.html) · [Election survey example](anes-vote.md)
