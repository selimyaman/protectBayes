# Visualizations

<div class="viz-hero">
<p class="viz-kicker">PROTECTBAYES / MODEL TOOLKIT</p>
<h2>See what the model learned.</h2>
<p>Inspect which coefficients you protected, separate two kinds of predictive uncertainty, and diagnose whether your chains agree.</p>
<div class="viz-index" aria-label="On this page">
<a href="#coefficients"><span>01</span> Coefficients</a>
<a href="#predictions"><span>02</span> Predictions</a>
<a href="#diagnostics"><span>03</span> Diagnostics</a>
</div>
</div>

These figures come from fitted protectBayes models, using a simulated daily energy dataset. They illustrate how to read the plots, not how either model performs on real energy demand.

<div class="viz-section" id="coefficients">
<p class="viz-kicker">01 / COEFFICIENTS</p>
<h2>Distinguish protected and exploratory terms</h2>
<figure>
<a href="figures/coefficients.svg"><img src="figures/coefficients.svg" alt="Posterior coefficient intervals from a partially protected Lasso fit, highlighting protected predictors separately from exploratory predictors."></a>
<figcaption>Gaussian Lasso fit. Intercept omitted so the slopes are legible; the zero line gives every slope a common reference. Coefficients are in original predictor units, so magnitude is not a ranking of feature importance. Protection is assigned before fitting; it does not establish significance, absence of shrinkage, or causality.</figcaption>
</figure>
</div>

<div class="viz-section" id="predictions">
<p class="viz-kicker">02 / PREDICTIVE UNCERTAINTY</p>
<h2>Separate the mean from individual outcomes</h2>
<figure>
<a href="figures/predictions.svg"><img src="figures/predictions.svg" alt="Elastic net prediction along a temperature grid, with separate uncertainty bands for the expected response and for a new observation."></a>
<figcaption>Gaussian elastic net fit. Temperature varies along a new-data grid, its squared term is recomputed, the other predictors are held fixed, and points show simulated held-out observations generated at those same settings.</figcaption>
</figure>
</div>

<div class="viz-section" id="diagnostics">
<p class="viz-kicker">03 / SAMPLER DIAGNOSTICS</p>
<h2>Check the chains behind the intervals</h2>
<figure>
<a href="figures/diagnostics.svg"><img src="figures/diagnostics.svg" alt="Sampler diagnostic visualization for a multi-chain elastic net fit."></a>
<figcaption>Gaussian elastic net fit. Check convergence diagnostics before interpreting intervals, and use trace plots to investigate suspect parameters. No single plot proves convergence.</figcaption>
</figure>
<figure class="viz-secondary">
<a href="figures/trace.svg"><img src="figures/trace.svg" alt="Trace plot of four chains for the squared temperature coefficient over retained posterior draws."></a>
<figcaption>Trace of the protected squared temperature coefficient from the same elastic net fit. Look for chains that overlap and explore the same range rather than drifting or getting stuck.</figcaption>
</figure>
</div>

## Reproduce these figures

CRAN 0.1.0 supports coefficient intervals and trace plots. To reproduce the full gallery, including prediction and diagnostic plots, use [protectBayes 0.2.0 or later](release-status.md).

From the root of the [GitHub repository](https://github.com/selimyaman/protectBayes),
install the package from that same checkout, then run:

```sh
R CMD INSTALL .
Rscript tools/render_gallery.R
```

The [gallery script](https://github.com/selimyaman/protectBayes/blob/main/tools/render_gallery.R) includes the seed, simulated data, model settings, and plotting calls. Each figure above links to its full-size vector version.
