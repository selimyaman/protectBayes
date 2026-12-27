# How do I predict counts with unequal exposure?

Three events over two days and three over eight days imply different rates. Here each row records an event count over a known number of days. All durations must be positive. The eight rows below are illustrative.

## Install

This example uses Poisson regression and an offset. Both require the GitHub development version. The command below installs the revision used for this example.

```r
if (!requireNamespace("remotes", quietly = TRUE)) install.packages("remotes")
remotes::install_url("https://github.com/selimyaman/protectBayes/archive/3ecd2a313e3c0e908142d56a31ad1a1398d98169.tar.gz")
```

## Fit and check

```r
library(protectBayes)
d <- data.frame(weekend = rep(c(0, 1), 4),
                days = c(2, 2, 4, 4, 8, 8, 3, 3),
                events = c(3, 5, 6, 9, 13, 18, 4, 7))
fit <- protect_elastic_net(
  events ~ weekend + offset(log(days)), data = d, family = "poisson",
  chains = 4, warmup = 300, draws = 500, seed = 27
)
future <- data.frame(weekend = c(0, 0), days = c(3, 6))
mu <- posterior_epred(fit, future)
stopifnot(isTRUE(all.equal(mu[, 2], 2 * mu[, 1], check.attributes = FALSE)))
print(round(colMeans(mu), 2))
print(diagnostics(fit))
```

This run gave expected counts of 4.72 and 9.44 (rounded). The two columns are expected counts for otherwise identical three-day and six-day periods. The second is twice the first in every posterior draw because log exposure enters with coefficient one. To simulate observed counts, use `posterior_predict` with the same new data and exposures. Individual simulated counts will fluctuate around these means.

[Run this example in Python](https://selimyaman.github.io/protectbayes-python/docs/poisson-exposure.html) · [Election survey example](anes-vote.md)
