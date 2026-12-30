# protectBayes

**Bayesian partially protected Lasso and elastic net regression for R.**
Fit continuous, binary and count outcomes with Gaussian, Bernoulli and Poisson models.
Choose a separate prior for predictors specified in advance and estimate the remaining slopes under a common shrinkage prior.

[![CRAN status](https://www.r-pkg.org/badges/version/protectBayes)](https://CRAN.R-project.org/package=protectBayes)
[![R checks](https://github.com/selimyaman/protectBayes/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/selimyaman/protectBayes/actions/workflows/R-CMD-check.yaml)

[Documentation](https://selimyaman.github.io/protectBayes/) ·
[Plot gallery](https://selimyaman.github.io/protectBayes/docs/visualizations.html) ·
[Mathematical specification](https://selimyaman.github.io/protectBayes/docs/mathematics.html) ·
[Migration](https://selimyaman.github.io/protectBayes/docs/migration.html) ·
[Python implementation](https://github.com/selimyaman/protectbayes-python)

Developed by **Selim Yaman, Yasir Atalan and Jeff Gill**. **protectBayes is the
improved second version of the [protectR package](https://github.com/selimyaman/protectR)**,
distributed under the new package name `protectBayes`. It expands protectR with
Bayesian partially protected Lasso **and elastic net**, updated mathematical
implementation, richer documentation, reproducible workflows and extensive tests.

## Install

Install the [CRAN package](https://CRAN.R-project.org/package=protectBayes) in R 4.1 or later and check the installed version.

```r
install.packages("protectBayes")
packageVersion("protectBayes")
```

Version 0.1.0 fits Gaussian models. Version 0.2.0 adds binary and count outcomes,
offsets, observation weights, complete-case fitting, and prediction and diagnostic plots.
See the [release history](https://selimyaman.github.io/protectBayes/docs/release-status.html) and
[seven real-data tutorials in R and Python](https://selimyaman.github.io/protectBayes/docs/field-notes.html).

## What changes when you protect party identification?

This logistic regression example requires protectBayes 0.2.0 or later. In the 1996 American National Election Studies, respondents reported which candidate they expected to vote for. We fitted the same six-predictor model twice, giving party identification and ideology their own priors in the second fit. The party-identification slope moved from 1.02 to 1.05 log odds per scale point. Predictions for the 188 held-out respondents barely changed.

![Posterior means and 95% intervals for party identification and ideology under the two priors](https://selimyaman.github.io/protectBayes/docs/figures/anes-vote.png)

[Read the election example and run it in R](https://selimyaman.github.io/protectBayes/docs/anes-vote.html) · [Give two predictors a separate prior](https://selimyaman.github.io/protectBayes/docs/protect-two-predictors.html) · [Predict counts with unequal exposure](https://selimyaman.github.io/protectBayes/docs/poisson-exposure.html)

## Fit and predict

The Gaussian example works with protectBayes 0.1.0 and later.

```r
library(protectBayes)
set.seed(41)
d <- data.frame(theory = rnorm(120), exploratory = rnorm(120),
                group = factor(rep(c("A", "B", "C"), 40)))
d$y <- 3 + 1.5*d$theory + 0.4*(d$group == "B") + rnorm(120)
train <- d[1:90, ]
test <- d[91:120, ]

bpl <- protect_lasso(y ~ theory + exploratory + group, train,
                     protected = c("theory", "group"), seed = 123)
bpen <- protect_elastic_net(y ~ theory + exploratory + group, train,
                            protected = c("theory", "group"),
                            lasso = 1, ridge = 0.5, seed = 123)
summary(bpen)
diagnostics(bpen)
predict(bpen, test, interval = "prediction")
mean((test$y - predict(bpen, test))^2)
plot(bpen)
```

Use `posterior_epred()` for conditional-mean draws, `posterior_predict()` for
replicated observations, and `log_lik()` for pointwise predictive densities.
A fitted object retains predictor names, contrasts, training means/scales,
chain seeds and sampler settings. `saveRDS()` preserves the complete analysis
object. R/Python draws agree in distribution, not bit for bit.

## Visualize model results

Version 0.1.0 includes coefficient intervals and chain traces. Version 0.2.0 adds prediction and diagnostic plots.

**Which coefficients did you protect?** A posterior interval plot separates
protected predictors from exploratory predictors in a partially protected Lasso.
The intercept is omitted and slopes are shown in their original units.

![Posterior intervals for protected and exploratory slopes from simulated daily energy data](https://selimyaman.github.io/protectBayes/docs/figures/coefficients.png)

**How uncertain is a new observation?** In a partially protected elastic net
fit, the credible band describes the expected response and the predictive
band describes individual outcomes. The points are simulated held-out data.

![Elastic net temperature predictions with credible and predictive bands and held-out points](https://selimyaman.github.io/protectBayes/docs/figures/predictions.png)

The [plot gallery](https://selimyaman.github.io/protectBayes/docs/visualizations.html)
has full-size figures, sampler diagnostics, and the script to recreate the
examples. These are fitted results from simulated data, not a real-data benchmark.

## What protection means

* **BPL:** protected local variances have a fixed exponential prior rather than
  the learned global Lasso rate. They still have fixed local shrinkage.
* **BPEN:** protected slopes have a weak normal prior, while other slopes have
  both Laplace and Gaussian penalties. `lasso` is an L1 **rate** and `ridge`
  is an L2 precision. Appendix 2's Laplace scale maps to `lasso=1/lambda1`.
* Names and complete formula terms determine protection. Unknown names error.
  Factor terms protect all their contrast columns. Main-effect protection does
  not implicitly protect interactions.
* Protection does not guarantee significance, exact nonzero effects, causal
  identification or better prediction. Continuous shrinkage is not discrete
  variable selection. Inspect diagnostics and prior sensitivity.

The default Gaussian residual prior is inverse-gamma(2,1), with mean variance 1
in squared response units. Change `variance_prior` when that scale is unsuitable.

## Tune without test leakage

```r
cv <- cv_protect(y ~ theory + exploratory + group, train,
                 protected = c("theory", "group"),
                 grid = expand.grid(lasso = c(0.5, 1), ridge = c(0, 1)),
                 folds = 3, draws = 500, warmup = 500, chains = 4, seed = 21)
cv$scores
cv$fold_scores
mean((test$y - predict(cv$fit, test))^2)
```

Scaling is fitted independently inside each training fold. The selected CV
score is optimistic after tuning; evaluate on untouched data or with nested
CV. For clustered data, provide group-aware `fold_id`. Rolling time splits
are not implemented. Unseen factor levels produce a clear error.

## Reliability and scope

For Gaussian models, the package uses exact Gibbs conditionals, Cholesky solves, an auxiliary
Gaussian sampler for p>n, local RNG state, multiple chains, and established
rank-normalized diagnostics from `posterior`. Tests include independent
numerical posterior integration, conditional moments, data/schema handling,
original-unit prediction and leakage checks. See [validation](https://selimyaman.github.io/protectBayes/docs/validation.html)
for executed results and limits. Dense matrices and stored posterior draws
still constrain very large problems.

### Binary and count outcomes, offsets and weights (0.2.0 or later)

```r
# Each row represents one observation period.
visits <- data.frame(
  weekend = rep(c(0, 1), 4),
  days = c(2, 2, 4, 4, 8, 8, 3, 3),
  events = c(3, 5, 6, 9, 13, 18, 4, 7),
  repeat_visit = c(0, 1, 0, 0, 1, 1, 0, 1)
)
binary <- protect_lasso(repeat_visit ~ weekend, visits, family = "binomial", seed = 27)
counts <- protect_elastic_net(events ~ weekend + offset(log(days)), visits,
                              family = "poisson", seed = 27)
predict(binary, data.frame(weekend = c(0, 1)))
predict(counts, data.frame(weekend = c(0, 0), days = c(3, 6)))
```

* Use formula `offset()` or an explicit `offset` vector (the two add).
  An offset is fixed, on the linear predictor scale, and has no fitted coefficient.
* The default rejects missing training values; `na.action = na.omit` opts
  into complete-case fitting. Omitted rows are recorded. This is not imputation.
* Gaussian `weights` specify known relative observation precision:
  `Var(y[i]) = sigma^2 / weights[i]`. Binomial and Poisson weights are positive
  integer frequency counts. None is a complex-survey weight.
* For prediction with explicit offsets, supply them for new rows too. Use
  formula offsets for automatic evaluation in `newdata`. Prediction requires
  complete predictors; new Gaussian precision weights default to one.
* `cv_protect()` uses MSE for Gaussian fits and held-out posterior predictive
  log scores for discrete fits. Both may be weighted. Non-Gaussian
  models have no residual scale parameter and use proper intercept priors.
  Inspect R-hat, effective sample sizes and posterior predictive checks.

## Required scholarly citation

Please cite the methodological articles in research, reports and software
using these methods. Cite **both** when using both BPL and BPEN:

1. Yaman, S., Atalan, Y., & Gill, J. (2024). Bridging prediction and theory:
   Introducing the Bayesian Partially-Protected Lasso. *Electoral Studies*,
   87, 102730. [doi:10.1016/j.electstud.2023.102730](https://doi.org/10.1016/j.electstud.2023.102730).
2. Atalan, Y., Yaman, S., & Gill, J. (2026). Bayesian partially-protected
   regularization as a model selection tool. *Journal of Applied Statistics*,
   53(7), 1316–1341. [doi:10.1080/02664763.2025.2559025](https://doi.org/10.1080/02664763.2025.2559025).

Run `citation("protectBayes")` for bibliographic records. `CITATION.cff` and
`codemeta.json` provide machine-readable metadata. This scholarly citation
request does not add restrictions to the MIT license.

## Development and AI assistance

See [contributing](https://selimyaman.github.io/protectBayes/CONTRIBUTING.html). This successor was prepared with AI
assistance in Codex; the maintainer requested the acknowledgement
**“GPT-6.2 Astra, extra high.”** The three named developers retain attribution. AI assistance is not an author or a substitute for scientific
review; the derivations, tests and limitations are available for inspection.

[Agent guide](https://selimyaman.github.io/protectBayes/llms.txt) ([GitHub mirror](https://raw.githubusercontent.com/selimyaman/protectBayes/main/llms.txt)) · [Machine-readable metadata](https://selimyaman.github.io/protectBayes/codemeta.json) ·
[License](https://selimyaman.github.io/protectBayes/LICENSE.html)
