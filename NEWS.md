# protectBayes 0.1.0.9000 (development)

* Add four model visualization views through plot(): coefficient intervals,
  predictive uncertainty, chain traces, and convergence diagnostics.
  Coefficient and trace calls remain compatible with earlier versions.

* Add fixed formula and explicit offsets, Gaussian relative precision weights,
  and opt-in complete-case handling while preserving Gaussian defaults.
* Add Bernoulli-logistic and Poisson-log likelihoods with integer frequency
  weights, family-specific predictions and pointwise likelihoods.
* Cross-validation supports offsets, weights and complete cases. It scores
  MSE for Gaussian forecasts and negative log predictive density for
  discrete outcomes; omitted rows remain aligned in held-out predictions.

# protectBayes 0.1.0 (2026-12-26)

* First CRAN release, with Gaussian models.

* Improved second version of protectR, distributed as protectBayes, with all
  three original authors.
* Gaussian hierarchical BPL with corrected local/global conditionals and
  name-based protection; Gaussian fixed-penalty BPEN with Lasso/ridge limits.
* Formula factors and interactions, explicit errors for unsupported inputs,
  original-scale draws, intercept uncertainty and training-schema prediction.
* Multiple chains, scoped RNG, rank-normalized diagnostics, posterior
  predictive draws, log likelihood and fold-local cross-validation.
* Independent posterior integration tests, simulation validation, migration
  guidance, mathematical derivations, scholarly citations and agent-readable docs.
