# Validation record

Observed on 30 November 2026. R 4.4.1 on Apple Silicon, macOS. Full environment
and BLAS details are in `validation/simulation-log.txt`.

## Development likelihood and input tests

The development test suite compares tiny Bernoulli-Lasso and Poisson-elastic-net
posterior means and SDs against direct two-dimensional grid integration.
Gaussian precision weighting is checked against explicit whitening and the
analytic conditional intercept distribution. Tests also check offset additivity,
frequency-weighted log likelihoods, outcome-scale posterior prediction,
complete-case row alignment, and held-out precision-weighted CV scoring.
These fixtures do not establish performance on large or highly informative models.

## Automated checks

* 19 test groups, **90 passing assertions**, zero failures/skips/warnings in the
  clean-locale local run. Exact test results are in `validation/r-test-results.csv`.
* Independent normal-precision and high-dimensional Gaussian moment checks.
* Local-variance analytic moment tests including the beta=0 limit.
* BPEN posterior means/variances checked against direct numerical integration
  after analytically integrating residual variance; ridge is checked separately.
* Protected BPL checked against a two-dimensional numerical posterior integral.
* Name/term protection, factor encoding, RNG scope, one-predictor and
  all-protected cases, missing/invalid inputs, exact retained dimensions,
  original-unit predictions, noise uncertainty, diagnostics and fold-local CV.
* Final local `R CMD check --as-cran` completed with zero errors/warnings;
  the current-R source archive also passed R-devel with only the expected
  new-submission note. Final check and registry status are recorded in
  [release status](release-status.md), including environment-only local notes.
* GitHub Actions test current R on Linux, Windows and macOS, plus R-devel.
  See the [live check history](https://github.com/selimyaman/protectBayes/actions/workflows/R-CMD-check.yaml)
  for per-commit outcomes; a configured workflow alone is not evidence of passing.

## Prior-predictive calibration

`validation/simulation.R 250` generates **250 independent synthetic datasets
for each model** (500 total). Each has n=40, p=3, correlated predictors, one
protected and two exploratory variables. Parameters and outcomes are drawn
from the stated priors/likelihood, then each dataset is fit with four chains,
500 warmup and 1,000 retained draws per chain. No-intercept, unstandardized
models are used so the prior-generating and fitted models coincide exactly.
BPEN uses lasso=1, ridge=0.7 and protected_sd=2. BPL uses the default hierarchy.
The residual prior is inverse-gamma(2,1). All seeds and per-dataset summaries
are saved. Runtime was 116.848 seconds on the recorded machine.

| Model | Parameter | 90% interval coverage | 95% binomial interval |
|---|---|---:|---:|
| elastic_net | explore1 | 89.2% | 84.7%–92.8% |
| lasso | explore1 | 90.8% | 86.5%–94.1% |
| elastic_net | explore2 | 89.2% | 84.7%–92.8% |
| lasso | explore2 | 90.4% | 86.1%–93.8% |
| elastic_net | sigma | 91.6% | 87.4%–94.7% |
| lasso | sigma | 89.2% | 84.7%–92.8% |
| elastic_net | theory | 90.8% | 86.5%–94.1% |
| lasso | theory | 88.0% | 83.3%–91.8% |

All eight binomial intervals include the nominal 90% target. Maximum R-hat
across these recorded parameters was 1.0054 (rounded upward); the minimum bulk
ESS was above 1,488. This is evidence of calibration under these simulation
conditions, not proof for arbitrary designs, priors, extreme scales or
misspecified likelihoods. Rank fractions are also retained for inspection.
The experiment first used 50 datasets; broad coverage uncertainty motivated
the prespecified-model extension to 250, without modifying the sampler or
choosing datasets based on their results.

These are prior-averaged Bayesian coverage checks, not a claim of uniform
frequentist coverage at every fixed coefficient. Parameters within a dataset
are correlated; coverage is reported separately rather than pooling them as
independent trials. No original empirical paper application has been reproduced.

## Reproduce

From a clone with package dependencies installed:

```sh
R CMD INSTALL .
Rscript -e 'testthat::test_local()'
Rscript validation/simulation.R 250
R CMD build .
version=$(Rscript -e 'cat(read.dcf("DESCRIPTION")[1, "Version"])')
R CMD check --as-cran "protectBayes_${version}.tar.gz"
```

The simulation script is outside package tests so CRAN checks remain quick.
Numeric integration tests are part of the ordinary suite. A supplied seed
restores caller RNG; exact bitwise cross-platform reproduction is not promised.

## Remaining limits

The 0.1.0 results above are for Gaussian models. The development version
adds binary and count likelihoods; these Gaussian benchmarks do not validate
them. No sparse-design, imputation, survey-weighted or multilevel likelihood. Real-data predictive superiority,
causal validity and empirical-paper replication have not been established.
Cross-language parity checks are now available in the [Python validation report](https://selimyaman.github.io/protectbayes-python/docs/validation.html):
34 parameter distributions across four scenarios; maximum discrepancies were
1.84 combined MCSE for means and 2.27 for standard deviations.
