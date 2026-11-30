# Release status

On 30 November 2026 the R development version is `0.1.0.9000`. The Gaussian-only `0.1.0` archive is under CRAN review.

| Channel | Status |
|---|---|
| R development version | [Public source](https://github.com/selimyaman/protectBayes). All 182 test assertions passed. [R checks on Linux, Windows and macOS, including a separate job for the published examples](https://github.com/selimyaman/protectBayes/actions/runs/46426129608). |
| Documentation | [Worked examples and installation](https://selimyaman.github.io/protectBayes/) |
| CRAN | Windows and Debian pretests completed. Manual review is pending. |
| Python | [Development release 0.1.0.dev2 on PyPI](https://pypi.org/project/protectbayes/0.1.0.dev2/). The release passed 47 tests. |
| R-universe | The [public registry](https://github.com/selimyaman/selimyaman.r-universe.dev) lists this package. Use the R development installation instructions above until a built package appears in the registry. |

## Submitted CRAN archive

The CRAN form confirmed: "The package has been uploaded successfully to CRAN
submission team." This is submission confirmation, not acceptance or a CRAN
release. Install from GitHub until CRAN availability is confirmed.

CRAN's own Windows and Debian pretests completed on 30 November 2026 with
zero errors, zero warnings, and one incoming-feasibility note. That note
includes new-submission status, author surnames flagged by spell-check, and
relative README links to files omitted from the source archive. The repository
now uses public absolute URLs for those links. The corrected documentation is
prepared for the review process; the pending submission has not been duplicated.

The submitted archive was built with R 4.6.2 and that exact archive passed
`R CMD check --as-cran --no-manual` on R-devel 4.7.0: zero errors, zero
warnings, and one expected "New submission" note.
[Source build and check](https://github.com/selimyaman/protectBayes/actions/runs/46319726544).
SHA-256: `d04d9387ef075f44d47c0fbc54c633d661619a53e53533811a1c1763862793cb`.

The [four-platform check](https://github.com/selimyaman/protectBayes/actions/runs/46319122686)
also passed. Local R 4.4.1 checks had zero errors/warnings and two notes:
new submission and unable to verify current time. The latter was absent from
the current-R CI check. See `validation/r-current-source-check.txt` for the
recorded archive check.

The [validation guide](validation.md) reports the simulation checks and their scope.
