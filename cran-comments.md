## New submission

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

The submitted source archive was built with current R release (4.6.2), then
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

## Documentation correction prepared after initial pretest

CRAN's initial Windows and Debian pretests reported no errors or warnings.
The incoming-feasibility note flagged relative README links to documentation
excluded from the source archive. These links now use public absolute HTTPS
URLs. Atalan and Yaman are the surnames of the cited authors, not misspellings.
This correction is prepared for the ongoing review; no duplicate submission
has been made while the first submission awaits manual inspection.
