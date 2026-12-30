# Release status

[protectBayes 0.1.0](https://CRAN.R-project.org/package=protectBayes) was published on CRAN on 26 December 2026.
It fits Gaussian Bayesian partially protected Lasso and elastic net models in R 4.1 or later.

The README bundled with CRAN 0.1.0 was written before acceptance.
Its instruction to install from GitHub while waiting for CRAN is outdated.
For the stable release, run this in R.

```r
install.packages("protectBayes")
```

## Install version 0.2.0

The GitHub source for 0.2.0 includes logistic and Poisson regression. Check the
version reported by `packageVersion("protectBayes")` in a fresh R session.
If CRAN still supplies 0.1.0, install the GitHub source for the new features.

```r
install.packages("remotes")
remotes::install_url("https://github.com/selimyaman/protectBayes/archive/refs/heads/main.tar.gz", upgrade = "never")
stopifnot(packageVersion("protectBayes") >= "0.2.0")
```

## Which version should I use?

| Feature | CRAN 0.1.0 | GitHub 0.2.0 |
|---|---|---|
| Gaussian regression, posterior prediction and cross-validation | Yes | Yes |
| Coefficient intervals, chain traces and numerical diagnostics | Yes | Yes |
| Bernoulli-logistic and Poisson-log regression | No | Yes |
| Offsets, observation weights and opt-in complete-case fitting | No | Yes |
| Prediction and diagnostic plots | No | Yes |

See the [installation instructions](https://selimyaman.github.io/protectBayes/#install) to switch versions.
The [R API reference](https://selimyaman.github.io/protectBayes/reference/index.html) follows the GitHub source.
For the installed version, run `help(package = "protectBayes")`.

## Release history and checks

* **30 December 2026.** Prepared 0.2.0 on GitHub. The [CRAN source check](https://github.com/selimyaman/protectBayes/actions/workflows/source-release.yaml) builds a source archive with R release and checks that archive with R-devel.
* **26 December 2026.** CRAN published the [first release](https://CRAN.R-project.org/package=protectBayes).
  See the [CRAN check results](https://cran.r-project.org/web/checks/check_results_protectBayes.html)
  and [publication metadata](https://github.com/cran/protectBayes/blob/master/DESCRIPTION).
* **30 November 2026.** We resubmitted 0.1.0 with public URLs in the README after the
  initial CRAN pretests flagged relative links. The R code and version were unchanged.

The initial archive (SHA-256 `d04d9387ef075f44d47c0fbc54c633d661619a53e53533811a1c1763862793cb`) predates the README corrections.
The [pre-submission source check](https://github.com/selimyaman/protectBayes/actions/runs/46319726544)
on R-devel recorded zero errors, zero warnings and one new-submission note.
The [four-platform check](https://github.com/selimyaman/protectBayes/actions/runs/46319122686)
also passed. Local checks on R 4.4.1 recorded two notes about the new submission
and the system clock. See the [validation guide](validation.md) for simulation results and limitations.

The [GitHub release archive](https://github.com/selimyaman/protectBayes/releases/tag/v0.1.0) and the CRAN source
package have separate build histories. For the published R package, use CRAN.
[GitHub Actions](https://github.com/selimyaman/protectBayes/actions/workflows/R-CMD-check.yaml) checks the
current checkout on Linux, Windows and macOS and runs the worked examples with that same checkout.

## Other channels

* **Python.** See [protectbayes on PyPI](https://pypi.org/project/protectbayes/) for the current Python release and [installation instructions](https://selimyaman.github.io/protectbayes-python/#install).
* **R-universe.** The [public registry](https://github.com/selimyaman/selimyaman.r-universe.dev) lists the R package.
