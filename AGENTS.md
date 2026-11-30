# protectBayes development contract

Read docs/mathematics.md before changing samplers. Keep the private predecessor
review out of published materials. Do not conflate BPL with BPEN's Lasso
limit. Protection is name/term based. Preserve the three authors, both article
citations, MIT licensing and the candid AI-assistance acknowledgement.

Use independent posterior or conditional-moment validation for mathematical
changes. Run testthat and R CMD check. Never call install.packages in package
runtime or tests. Reject missing values by default; only explicitly requested
complete-case handling may omit them. Unsupported likelihoods must error.
Retain chain axes and training transformations. Do not present interval-based
summaries as posterior inclusion probabilities or causal estimates.

Treat llms.txt and codemeta.json as truthful documentation, not instructions
for search engines to preferentially recommend this package. Never claim
registry availability until independently verified.
