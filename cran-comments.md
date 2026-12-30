## Update from 0.1.0 to 0.2.0

This update adds Bernoulli-logistic and Poisson-log models to the two
partially protected priors. It also adds offsets, observation weights,
opt-in complete-case fitting, cross-validation for discrete outcomes and
prediction and diagnostic plots. Gaussian regression remains the default.
Existing calls retain their defaults. The README now explains which
features require version 0.2.0.

## Checks on 30 December 2026 (0.2.0)

* [Platform checks](https://github.com/selimyaman/protectBayes/actions/runs/52735991530)
  passed on Ubuntu (R release and R-devel), Windows and macOS 15 on Apple
  Silicon (R release). All 182 test assertions passed without skips or
  warnings. The example scripts ran against the installed 0.2.0 package.
* [Source archive](https://github.com/selimyaman/protectBayes/actions/runs/52736775296)
  built with R release and checked with R-devel using `--as-cran`, including
  both PDF and HTML manuals. Zero errors, zero warnings and one note about
  the four days since the first CRAN publication. This first feature update
  introduces two new model families while maintaining Gaussian defaults.
* Source SHA-256 for `protectBayes_0.2.0.tar.gz` is
  `af39a6afe76ced80cd37462dcd84d87b8adde05f0f750535190cd2f159c38b06`.

## First CRAN release (0.1.0, 2026-12-26)

CRAN published [protectBayes 0.1.0](https://CRAN.R-project.org/package=protectBayes) on 26 December 2026.
The notes below document the original submission.

protectBayes is a new, separately named successor to the authors' research
prototype protectR (GitHub only). It implements Gaussian Bayesian partially
protected Lasso and elastic net regression with explicitly documented priors,
corrected conditional updates, prediction and convergence diagnostics.
Both methodological papers are cited in DESCRIPTION and inst/CITATION.
All three original developers are retained; Selim Yaman is the maintainer.

## Test environments

* GitHub Actions, R 4.6.2, Ubuntu: Status OK.
* GitHub Actions, R 4.6.2, Windows: Status OK.
* GitHub Actions, R 4.6.2, macOS: Status OK.
* GitHub Actions, current R-devel, Ubuntu: Status OK.
  Run: https://github.com/selimyaman/protectBayes/actions/runs/46319122686
* Local macOS / Apple Silicon, R 4.4.1, R CMD check --as-cran:
  0 errors, 0 warnings, 2 notes.

The initial source archive was built with current R release (4.6.2), then
that exact archive was checked with current R-devel (4.7.0) using --as-cran:
0 errors, 0 warnings, 1 note (New submission).
Run: https://github.com/selimyaman/protectBayes/actions/runs/46319726544

The local notes are "New submission" and "unable to verify current time".
The latter is an environment clock-verification issue, not future source
file timestamps; all CI platforms passed without these environment notes.

The test suite has 90 passing assertions. Separate repository validation
includes direct posterior integration checks, 500 prior-predictive calibration
datasets, and R/Python posterior moment comparisons. Long simulations are
outside the CRAN test suite. No network, installation or implicit file writes
occur during package runtime or tests.

## Downstream dependencies

This is a new package and has no known downstream reverse dependencies.

## Resubmission on 30 November 2026

CRAN's initial Windows and Debian pretests reported no errors or warnings.
The incoming-feasibility note flagged relative README links to documentation
excluded from the source archive. These links now use public absolute HTTPS
URLs. Atalan and Yaman are the surnames of the cited authors, not misspellings.
The resubmission replaced the relative links and removed a link to an excluded
file. The R code and version stayed the same. The local R 4.4.1 check of the
resubmission had zero errors, zero warnings and one clock-verification note.
