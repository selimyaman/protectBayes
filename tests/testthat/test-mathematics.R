test_that("precision-normal sampler has correct correlated covariance", {
  set.seed(6)
  Q<-matrix(c(2,0.7,0.7,1),2); h<-c(1,-2)
  b<-replicate(15000,protectBayes:::.normal_precision(Q,h))
  expect_equal(rowMeans(b),drop(solve(Q,h)),tolerance=0.035)
  expect_equal(unname(cov(t(b))),solve(Q),tolerance=0.035)
})
test_that("local variance kernel matches numerical GIG moments including zero", {
  set.seed(8)
  for (b in c(0,0.1,2)) {
    rate<-1.3
    v<-protectBayes:::.local_variance(rep(b,40000),rate)
    # GIG(1/2,b^2,rate^2): E[v]=abs(b)/rate+1/rate^2.
    expect_equal(mean(v),abs(b)/rate+1/rate^2,tolerance=0.035)
    if (b>0) expect_equal(mean(1/v),rate/abs(b),tolerance=0.04)
  }
})
test_that("BPEN agrees with independent one-dimensional posterior integration", {
  x<-c(-1,-0.5,0.2,0.7,1.2,1.8)
  y<-c(-0.3,-0.4,0.7,1.0,0.8,2.1)
  lasso<-1.2; ridge<-0.7; a<-2; b<-1
  # Integrate sigma^2 analytically under its IG prior; no latent scales.
  target<-function(beta) vapply(beta,function(z)
    exp(-lasso*abs(z)-ridge*z^2/2)*(b+sum((y-x*z)^2)/2)^(-a-length(y)/2),numeric(1))
  norm<-integrate(target,-Inf,Inf,rel.tol=1e-9)$value
  mean_exact<-integrate(function(z)z*target(z),-Inf,Inf,rel.tol=1e-9)$value/norm
  second<-integrate(function(z)z^2*target(z),-Inf,Inf,rel.tol=1e-9)$value/norm
  f<-protect_elastic_net(x=matrix(x,ncol=1),y=y,intercept=FALSE,standardize=FALSE,
      lasso=lasso,ridge=ridge,variance_prior=c(a,b),draws=3000,warmup=600,chains=4,seed=719)
  dg<-diagnostics(f)
  expect_lt(abs(coef(f)-mean_exact),max(0.015,6*dg$mcse_mean[1]))
  variance_mcse <- posterior::mcse_mean(matrix((f$beta-mean_exact)^2, nrow=3000))
  expect_lt(abs(mean((f$beta-mean_exact)^2)-(second-mean_exact^2)), 6*variance_mcse)
  expect_lt(max(dg$rhat),1.02)
})
test_that("ridge limit agrees with its independently integrated posterior", {
  x<-c(-1,0,1,2); y<-c(-0.5,0.3,1.1,1.9)
  target<-function(z) vapply(z,function(t) exp(-2*t^2/2)*(1+sum((y-x*t)^2)/2)^(-4),numeric(1))
  norm<-integrate(target,-Inf,Inf)$value
  exact<-integrate(function(z)z*target(z),-Inf,Inf)$value/norm
  f<-protect_elastic_net(x=matrix(x,ncol=1),y=y,intercept=FALSE,standardize=FALSE,
      lasso=0,ridge=2,draws=2500,warmup=500,chains=2)
  expect_equal(unname(coef(f)),exact,tolerance=0.025)
})
test_that("BPL all-protected prior agrees with two-dimensional integration", {
  x<-c(-1,0,1,2); y<-c(-0.5,0.3,1.1,1.9)
  # Marginalize local variance analytically: beta|s ~ Laplace(rate=sqrt(2/s)).
  # Numerically integrate log(s), including its Jacobian. Independent of Gibbs.
  marginal<-function(z) vapply(z,function(beta) integrate(function(t) {
    s<-exp(t)
    exp(-(2+length(y)/2+0.5)*t-(1+sum((y-x*beta)^2)/2)/s-sqrt(2)*abs(beta)/sqrt(s))
  },-15,15,rel.tol=1e-7)$value,numeric(1))
  norm<-integrate(marginal,-8,8,rel.tol=1e-5)$value
  exact<-integrate(function(z)z*marginal(z),-8,8,rel.tol=1e-5)$value/norm
  f<-protect_lasso(x=matrix(x,ncol=1,dimnames=list(NULL,"x")),y=y,protected="x",
      intercept=FALSE,standardize=FALSE,draws=3000,warmup=500,chains=3)
  expect_equal(unname(coef(f)),exact,tolerance=0.025)
})
test_that("high-dimensional auxiliary sampler agrees with exact Gaussian moments", {
  set.seed(89)
  X<-matrix(rnorm(15),3,5); y<-c(0.2,1,-0.5); s<-0.8; pr<-seq(1,2,length.out=5)
  Q<-crossprod(X)/s+diag(pr); exact<-solve(Q,drop(crossprod(X,y))/s)
  b<-replicate(10000,protectBayes:::.normal_regression(X,NULL,drop(crossprod(X,y)),y,s,pr))
  expect_lt(max(abs(rowMeans(b)-exact)),0.04)
  expect_lt(max(abs(cov(t(b))-solve(Q))),0.04)
  f<-protect_lasso(x=X,y=y,draws=20,warmup=20,chains=1)
  expect_true(all(is.finite(f$beta)))
})
