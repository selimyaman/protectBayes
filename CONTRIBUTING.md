# Contributing

Report a minimal reproducible example, package/R versions, platform and seed.
Do not attach confidential data. Report mathematical concerns with the exact
prior, density and affected conditional, not only a numerical discrepancy.

From the repository root:

```sh
Rscript -e 'roxygen2::roxygenise(); testthat::test_local()'
R CMD build .
version=$(Rscript -e 'cat(read.dcf("DESCRIPTION")[1, "Version"])')
R CMD check --as-cran "protectBayes_${version}.tar.gz"
```

Changes to a sampler need independent target-distribution checks, not snapshots
of the implementation. Preserve training-only preprocessing, chain dimensions,
seed isolation and original-unit prediction. Validate R/Python agreement in
moments and uncertainty, not identical random streams. Update versioned docs,
examples and citations when behavior changes. Do not make accuracy claims
without reproducible evidence and uncertainty. No runtime network calls,
package installation inside tests, hidden telemetry or automatic file writes.
