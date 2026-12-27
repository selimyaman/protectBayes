# Migrating from protectR

`protectBayes` is the improved second version of the `protectR` package,
distributed under a new package name. It preserves the three original
developers and cites both papers. Updated prior specifications, sampling,
protection by name and prediction handling mean that numerical results need
not match the first version.

For Gaussian models, run `install.packages("protectBayes")` to install [CRAN 0.1.0](https://CRAN.R-project.org/package=protectBayes).
The [GitHub development version](https://selimyaman.github.io/protectBayes/#development-version) adds
`na.action = na.omit`, offsets, weights, and the binary and count models described below.

| Old protectR | protectBayes |
|---|---|
| `bayesian_lasso(df, outcome_var, protected_vars)` | `protect_lasso(y ~ ., data, protected=...)` |
| `num.reps`, `burn` | `draws` retained **per chain**, `warmup` discarded **per chain** |
| `mean_beta` in standardized-predictor units | `coef(fit)` in original predictor/response units, with intercept |
| `beta_post` matrix | `fit$beta`: draw x chain x coefficient; `as_draws(fit)` |
| `calculate_mse(...)` | `mean((test$y - predict(fit,test))^2)` |
| `get_coefficients(model,df,outcome_var)` | `summary(fit)`; no training frame needed |
| `plot_beta_post` or `plot_from_coefs` | `plot(fit)` and `plot(fit,type="trace",parameter="x")` |
| Optional automatic file output | Explicit `saveRDS(fit,"fit.rds")` |
| No elastic-net fitter | `protect_elastic_net(...)` |

Protection names are case-sensitive. Unknown and duplicate names error. Formula
term protection includes all contrast columns for a factor, and interactions
must be protected explicitly by their term name. Inspect `fit$design$names`
and `fit$design$protected` to audit the actual decision. Protecting a main
effect does not automatically protect every interaction containing it.

Categorical variables are encoded rather than silently discarded. Missing
values error by default. Pass `na.action = na.omit` for complete-case fitting,
or model/impute missingness separately within training splits and account for
that uncertainty. New factor levels at prediction time error explicitly.

The BPL default interprets protected Gamma(1,1) as a prior on local variance,
which remains a fixed shrinkage prior. All-protected BPL is therefore not
flat-prior linear regression. For the JAS weak-normal protected prior, use
BPEN. Setting BPEN `ridge=0` produces its independent-scale Lasso limit, not
hierarchical BPL. The `variance_prior` default is a proper inverse-gamma(2,1),
not the old sampler's implicit improper prior. Set it deliberately in outcome
units; inspect the mathematics and perform sensitivity analyses.

Use `family = "binomial"` for binary 0/1 outcomes and `family = "poisson"`
for counts. These new likelihoods are explicit opt-ins; Gaussian stays the default.
Gaussian precision weights and discrete frequency weights are not survey-design
weights. Use `offset()` or an explicit offset for a known linear predictor term.
