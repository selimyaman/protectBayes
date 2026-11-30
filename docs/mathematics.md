# Statistical specification and derivation

The Gaussian model implements the two published partially protected priors
with the parameterizations below. Bernoulli-logistic and Poisson-log models
are separate extensions, not reinterpretations of the Gaussian samplers.
See the [migration guide](migration.md) for the updated interface.

## Data and intercept (Gaussian)

Let the raw design be W with n retained observations and p slope columns, o
a known additive offset, and w positive relative observation precisions.
By default o=0 and w=1. Missing training rows may be omitted explicitly;
nothing is imputed. Raw likelihood: `y_i ~ N(o_i + alpha_raw + W_i*b_raw, s/w_i)`.

With an intercept, set c to weighted training column means and a to the
weighted mean of y-o. Let h be training sample standard deviations
(unweighted), or h=1 if standardization is disabled. Without an intercept
use c=0 and a=0. In the Gaussian conditional formulas below, X denotes the
**whitened** matrix `X_ij = sqrt(w_i)*(W_ij-c_j)/h_j` and y_c the whitened
response `sqrt(w_i)*(y_i-o_i-a)`. The priors apply to scaled coefficients b;
raw slopes are b/h. Formula contrasts and training transformations are
retained for prediction.

With an intercept, `p(alpha) proportional to 1`. Integrating alpha yields
a likelihood proportional to
`s^(-(n-1)/2) exp(-||y_c-X*b||^2/(2s))`. Write m=n-1 with an intercept,
otherwise m=n. The shape depends on the number of independent observations,
**not** the sum of their precisions. Draw the centered intercept
`alpha_c ~ N(a,s/sum(w))` and return
`alpha_raw=alpha_c-sum(c*b/h)`. The known precision normalizing factors and
this integration do not change the prior hyperparameter meanings.

For both models, `s ~ InvGamma(a_s,b_s)` with density proportional to
`s^(-a_s-1) exp(-b_s/s)`. The API's `variance_prior=c(a_s,b_s)` uses **shape,
scale**, not the Gamma rate for s itself. Defaults (2,1) imply prior mean 1 in
squared response units. Specify a scientifically suitable prior and assess
sensitivity, especially when the outcome is not on a roughly unit scale.
Both parameters must be positive. The API intentionally excludes improper
variance priors so degenerate small samples remain well-defined.

## BPL: residual-scaled hierarchical Lasso

For all slopes, `b_j | v_j,s ~ N(0,s*v_j)`. Let U denote unprotected columns
and P protected columns:

```
v_j | lambda2 ~ Exp(lambda2/2),  j in U
v_j ~ Exp(r_P),                 j in P
lambda2 ~ Gamma(a_lambda,b_lambda)  # shape, rate
```

The default `r_P=1` is exactly Gamma(1,1) on **variance** v. Marginally,
protected coefficients have a Laplace prior with rate sqrt(2*r_P)/sqrt(s).
They remain shrunk; they are independent of the learned global Lasso penalty.
Changing other variables can still change their posterior through the
likelihood and residual variance. They need not shrink less than unprotected
ones for every lambda2. The all-protected case is this fixed-local-prior
model, not ordinary flat-prior linear regression. Unused lambda draws are not
reported when U is empty.

Let A=X'X+diag(1/v). The exact Gibbs conditionals are:

```
b | ... ~ N(A^-1 X'y_c, s*A^-1)
1/v_j | ... ~ InverseGaussian(mean=sqrt(k_j^2*s/b_j^2), shape=k_j^2)
k_j^2 = lambda2 for j in U; 2*r_P for j in P
s | ... ~ InvGamma(a_s+(m+p)/2,
                   b_s+(||y_c-X*b||^2+sum(b_j^2/v_j))/2)
lambda2 | ... ~ Gamma(a_lambda+|U|, b_lambda+sum(v_U)/2)
```

The InverseGaussian here has density proportional to
`z^(-3/2) exp[-shape*(z-mean)^2/(2*mean^2*z)]`; it is not inverse-gamma.
For exactly b_j=0, `v_j ~ Gamma(1/2,rate=k_j^2/2)`.
The implementation uses a stable reciprocal-root construction with this exact
limit; it never clips coefficients to an arbitrary epsilon. Protected v_j are
excluded from both the shape and rate of the global update.

These updates follow directly from the joint normal-exponential hierarchy.
They correct the variance/precision confusion and dimensionally invalid
printed beta conditional. They do **not** implement a Gamma prior on precision
or the bounded uniform residual-variance prior in one section of the earlier
paper. Those are different models.

## BPEN: fixed normal-Laplace prior

For j in U, the normalized density is proportional to
`exp(-l*abs(b_j)-r*b_j^2/2)`, with l=`lasso` >=0, r=`ridge` >=0 and at least
one strictly positive. For j in P, `b_j ~ N(0,protected_sd^2)`, independently
of s. This follows Appendix 2 of the JAS paper. Its Laplace scale lambda1 maps
to `lasso=1/lambda1`; lambda2 maps to `ridge=lambda2`. Its protected variance
10,000 maps to `protected_sd=100`.

For r>0 the integral of the unnormalized density is
`sqrt(2*pi/r) * exp(l^2/(2*r)) * erfc(l/sqrt(2*r))`. For r=0,l>0 it is 2/l.
The normalizer matters if l or r are sampled. This implementation holds them
fixed (or chooses them using CV), so the normalizer is constant in every
sampled parameter and cancels from the conditionals. There is no hidden
learning of these penalties and no unsupported Gamma update for BPEN.

For l>0 introduce v for unprotected coefficients via the unnormalized joint
`N(b_j|0,v_j) Exp(v_j|l^2/2) exp(-r*b_j^2/2)`.
Its integral over v gives exactly the desired prior kernel. It would be wrong
to replace this expression with a normalized `N(0,1/(1/v+r))` while keeping
an unchanged exponential mixing density: that changes the joint model.
The correct conditionals used here are:

```
Q = X'X/s + diag(d)
d_j = 1/v_j+r for unprotected; 1/protected_sd^2 for protected
b | ... ~ N(Q^-1 X'y_c/s, Q^-1)
1/v_j | ... ~ InverseGaussian(mean=l/abs(b_j), shape=l^2), j in U
s | ... ~ InvGamma(a_s+m/2, b_s+||y_c-X*b||^2/2)
```

At b_j=0 use `v_j ~ Gamma(1/2,rate=l^2/2)`.
For l=0,r>0, omit latent v and use d_j=r. For r=0,l>0, this is a
residual-independent Bayesian Lasso, different from BPL above. In the
all-protected case it is Gaussian regression with proper weak normal slope
priors. The proper priors also permit collinear designs, though weak
identification still requires careful posterior interpretation.

## Discrete likelihood extensions

For each retained row set `eta_i = alpha_c + X_i*b + o_i`, with X the
**unwhitened** standardized predictors in this section. A row follows either
Bernoulli with probability `logit^-1(eta_i)`, or Poisson with mean `exp(eta_i)`.
An offset is fixed on the link scale. A positive integer frequency w raises
that row's likelihood contribution to power w, equivalent to exact row
replication conditional on the same training scaling. The package does not
weight the discrete scaling by frequency. Grouped frequency log likelihoods
are not individual-replicate LOO contributions.

There is no residual variance. If included, the intercept has an independent
normal prior with mean zero and SD `intercept_sd` at the training predictor
centres; reported coefficients use the original, unscaled predictors and the
intercept is transformed back accordingly. BPL uses `b_j | v_j ~ N(0,v_j)`
with the same fixed protected and learned unprotected mixing distributions.
BPEN uses the same fixed normal-Laplace prior on unprotected slopes (and a
proper normal prior for protected slopes), with L1 latent scales and the
ridge precision added to the unprotected Gaussian conditional. The BPEN
protected SD defaults to 2.5 for discrete outcomes; consider what a plausible
coefficient looks like on the scale of log-odds or log-counts.

Conditional on the local scales, sweep the coefficients with univariate
[slice sampling](https://doi.org/10.1214/aos/1056562461) (Neal, 2003). Each
coordinate targets its log likelihood minus the conditional normal log-prior
penalty. A training-information scale plus conditional prior precision
sets the bracket width independently of the coordinate being updated.
The finite stepping-out budget is randomly split between the two ends,
then the bracket shrinks around the slice. Update latent scales
and the global rate with the corresponding Gibbs conditionals above, with
s fixed at 1 where it appears. This extension is not a claim that the
original papers validated these samplers. Very informative likelihoods,
large designs, or overly broad priors can mix slowly; inspect chain diagnostics.

## Computation

For p<=n, Cholesky factorization Q=U'U yields the mean via triangular solves
and a covariance draw U^-1*z, z~N(0,I). No explicit matrix inverse or eigensolve
is used. For p>n, with D=diag(1/d), draw u~N(0,D), delta~N(0,sI), solve
`(X D X'+sI)w=y_c-Xu-delta`, and set `b=u+D X'w`. Its mean and covariance
match Q^-1 X'y_c/s and Q^-1; this is an exact auxiliary Gaussian draw.
The BPL call uses d_j=1/(s*v_j). This smaller solve costs roughly
O(n^2*p+n^3) instead of O(p^3), but dense design and posterior storage still
limit very large problems. Benchmark actual data; the package does not claim
arbitrary-scale performance or sparse-matrix support.

Initialization, chain seeds and predictive draws have explicit RNG control.
The complete fit records settings, chain seeds and R version. A fixed seed is
reproducible in a fixed environment; exact bitwise agreement across BLAS,
platforms, R versions or R and Python is not promised. Independent chains use
separate recorded seeds. Default thinning is one; thinning is a storage option,
not a convergence remedy.

## Interpretation and checks

Continuous priors almost surely produce nonzero draws. Interval exclusion of
zero is a descriptive rule, not a posterior inclusion probability. Protection
does not guarantee statistical significance, good calibration, causality or
improved prediction. Choose protected variables before examining outcomes,
document the substantive rationale, and compare sensitivity to protection and
prior scales. Check rank-normalized split R-hat, bulk and tail ESS, MCSE,
traces and posterior predictive behavior. None alone proves convergence.

`posterior_epred()` returns draws of the conditional mean. `posterior_predict()`
adds Gaussian residual noise using each draw's sigma and the observation
precision, or samples from the chosen discrete family. `log_lik()` returns
observation-level log likelihoods. CV uses Gaussian original-response-unit
MSE (relative-precision weighted when weights are supplied). For discrete
models it uses negative log posterior predictive density, with each held-out
density averaged across draws before frequency-weighting the scores. Both
use training-fold preprocessing. Its selected score is optimistic after tuning; assess final
performance on untouched data or through nested CV.
