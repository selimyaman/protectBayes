# When cross-validation chooses no growth predictors

With 67 training records and 61 candidate slopes, an intercept-only growth forecast is a serious competitor. We let an ordinary Lasso choose its penalty using only the training records. It set every slope to zero. Its predictions on the remaining 23 records were exactly the training mean.

The data come from the Barro–Lee growth regressions distributed with the R package *hdm*. Initial log GDP per capita, `gdpsh465`, is the coefficient of interest. Conditional convergence predicts an inverse association between starting income and subsequent growth, conditional on other characteristics. That gives a reason to choose the term before looking at the held-out outcomes. The supplied intercept column was removed because each estimator fits its own.

## Keep the economic question fixed

The conventional Lasso used a five-fold grid search over 20 penalties; each inner training fold had its own predictor scaler. For a like-for-like comparison of priors, we also fitted two Bayesian elastic nets to the same 67 rows. Both used L1 rate 1 and L2 precision 1 on standardized slopes. In the protected fit only initial income received a separate zero-centred normal prior with SD 2.5. Growth was scaled with the training mean and SD and converted back before scoring.

The single modelling decision that changes between the two Bayesian fits is the protected set. In R, the core of the protected fit is below. The row numbers come from the released split and apply to the original matrix. Run the R snippet from the R repository after the reproduction command below has cached the data.

```r
load("fieldnotes-output/data/growth.rda")
y <- GrowthData[, "Outcome"]
x <- as.matrix(GrowthData[, setdiff(colnames(GrowthData), c("Outcome", "intercept"))])
split <- read.csv("examples/fieldnotes/test-rows.csv")
test <- split$row[split$case == "growth"]
train <- setdiff(seq_len(nrow(x)), test)
fit <- protectBayes::protect_elastic_net(
  x = x[train, ], y = as.numeric(scale(y[train])), protected = "gdpsh465",
  lasso = 1, ridge = 1, protected_sd = 2.5, chains = 4, warmup = 500, draws = 1000, seed = 421
)
forecast <- mean(y[train]) + sd(y[train]) * predict(fit, newdata = x[test, ])
sqrt(mean((forecast - y[test])^2))
```

[![Posterior intervals for initial income and selected larger standardized slopes in the protected growth regression.](figures/field-growth.svg)](figures/field-growth.svg)

The figure always includes initial income. The other displayed terms come from the three largest positive-end and four smallest negative-end posterior means on the training-SD scale, with duplicate terms shown once. Their ranking is descriptive. Continuous posterior draws make large and small estimates distinguishable without yielding an exact selected set.

| Forecast | Test RMSE in the recorded growth units |
|---|---:|
| Training mean | 0.05659 |
| Cross-validated Lasso | 0.05659 |
| Common elastic-net prior | 0.05774 |
| Protected initial income | 0.05609 |

On the original scales, the initial-income slope changed from −0.0217 to −0.0293. Its protected 95% posterior interval ran from −0.0718 to 0.0114. With just 23 test records, a 0.00050 advantage over the training mean is thin evidence for general predictive gains. The substantive result is that initial income can remain a named estimand even when prediction-based variable selection drops it.

This is a random split of released records. The data describe growth across periods and do not supply a country identifier in this matrix. The split therefore cannot establish performance in new countries or in a later economic period.

## Reproduce the analysis

From a checkout of the [Python repository](https://github.com/selimyaman/protectbayes-python), the first command installs the article environment. The next two recreate the held-out predictions, coefficient summaries and figure.

```sh
python -m pip install -r examples/fieldnotes/requirements.txt
python examples/fieldnotes/run.py growth
python examples/fieldnotes/plot.py growth
```

**See what the classical Lasso retained.** After running the commands above:

```python
import pandas as pd

p = pd.read_csv("fieldnotes-output/growth-predictions.csv")
print(p[["nonzero", "baseline", "lasso_cv"]].head().round(5))
print("Largest prediction difference:", (p.baseline - p.lasso_cv).abs().max())
```

The Python fits used four chains, 500 warmup iterations and 1,000 retained iterations per chain. Across the fitted slopes, maximum rank-normalized R-hat was 1.003 and minimum bulk effective sample size was 2,030. The independent R implementation on the same rows gave RMSE scores of 0.05789 (common) and 0.05630 (protected). From an [R checkout](https://github.com/selimyaman/protectBayes), run `Rscript examples/fieldnotes/run.R growth` after installing the development package and `digest`. [Setup and model specifications](https://selimyaman.github.io/protectBayes/docs/field-notes.html#reproduce-the-figures).

[Dataset and variable definitions](https://cran.r-project.org/web/packages/hdm/vignettes/hdm.html) · [R analysis code](https://github.com/selimyaman/protectBayes/blob/main/examples/fieldnotes/run.R) · [Python analysis code](https://github.com/selimyaman/protectbayes-python/blob/main/examples/fieldnotes/run.py). The methodological papers are [Yaman, Atalan & Gill on the Bayesian partially protected Lasso](https://doi.org/10.1016/j.electstud.2023.102730) and [Atalan, Yaman & Gill on partially protected elastic-net regularization](https://doi.org/10.1080/02664763.2025.2559025).

[All seven field notes](field-notes.md)
