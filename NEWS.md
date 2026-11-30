# protectBayes (development)

* Add fixed formula and explicit offsets, Gaussian relative precision weights,
  and opt-in complete-case handling while preserving Gaussian defaults.
* Add Bernoulli-logistic and Poisson-log likelihoods with integer frequency
  weights, family-specific predictions and pointwise likelihoods.
* Gaussian cross-validation can use offsets, precision weights and complete
  cases; omitted rows remain aligned in its held-out prediction vector.

# protectBayes 0.1.0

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
