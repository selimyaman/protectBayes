test_that("predictions use training transformations and original units", {
  d <- example_data()
  f <- protect_elastic_net(y~a+b+c,d,draws=50,warmup=50,chains=2)
  new <- d[1:3,c("a","b","c")]
  manual <- cbind(1,as.matrix(new)) %*% coef(f)
  expect_equal(unname(predict(f,new)),drop(unname(manual)),tolerance=1e-10)
  expect_equal(predict(f,new[1,,drop=FALSE]),predict(f,new)[1],tolerance=1e-12)
  new$y <- -9999
  expect_equal(predict(f,new),predict(f,new[c("a","b","c")]))
  expect_equal(unname(fitted(f)+residuals(f)),d$y,tolerance=1e-10)
  q <- predict(f,new,interval="credible")
  expect_equal(dim(q),c(3,3))
  expect_true(all(q[,"upper"]>=q[,"lower"]))
  expect_equal(dim(log_lik(f)),c(100,40))
  expect_error(log_lik(f,new),"Supply y")
  expect_error(predict(f,new,level=1),"below 1")
})
test_that("matrix predictions align named columns", {
  d <- example_data(); x<-as.matrix(d[c("a","b","c")])
  f <- protect_lasso(x=x,y=d$y,draws=20,warmup=20,chains=1)
  expect_equal(predict(f,x),predict(f,x[,c("c","a","b")]))
  expect_error(predict(f,x[,1:2]),"match")
  expect_error(predict(f,matrix(NA_real_,2,3)),"finite")
})
test_that("predictive draws include observation and coefficient uncertainty", {
  d<-example_data(); f<-protect_elastic_net(y~a+b,d,draws=1000,warmup=200,chains=2)
  mu<-posterior_epred(f,d[1,,drop=FALSE]); yp<-posterior_predict(f,d[1,,drop=FALSE],seed=7)
  expect_identical(yp,posterior_predict(f,d[1,,drop=FALSE],seed=7))
  expect_equal(mean((yp-mu)^2),mean(f$sigma^2),tolerance=0.1)
  expect_gt(stats::var(as.vector(yp)),stats::var(as.vector(mu)))
})
test_that("diagnostics include every sampled variable without naming collisions", {
  d<-example_data(); names(d)[1]<-"sigma"
  f<-protect_lasso(y~sigma+b,d,draws=100,warmup=50,chains=2)
  a<-as_draws(f); expect_equal(dim(a),c(100,2,5))
  dg<-diagnostics(f); expect_true(all(c("rhat","ess_bulk","ess_tail","mcse_mean")%in%names(dg)))
  expect_equal(nrow(summary(f)),3)
  expect_equal(length(unique(dg$variable)),5)
})
