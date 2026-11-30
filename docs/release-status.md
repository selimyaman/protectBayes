# Release status

Verified on 30 November 2026, version 0.1.0.

| Channel | Status |
|---|---|
| R source and local package | Implemented; 90 assertions passed; 500-dataset calibration completed |
| GitHub | Published at [selimyaman/protectBayes](https://github.com/selimyaman/protectBayes) |
| Documentation | Published at [GitHub Pages](https://selimyaman.github.io/protectBayes/) |
| CRAN | Submitted and confirmed; automated Windows/Debian pretests completed; manual review pending |
| Python | Published at [selimyaman/protectbayes-python](https://github.com/selimyaman/protectbayes-python); 29 tests and cross-platform CI passed |
| PyPI | [Python distributions on PyPI](https://pypi.org/project/protectbayes/#history); first published as 0.1.0.dev1 |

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

The published articles describe the methodology; they do not certify this new
implementation. See validation.md for observed results and limitations. Registry
submission and acceptance are distinct from GitHub publication.
