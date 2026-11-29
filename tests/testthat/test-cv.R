test_that("CV returns honest held-out predictions and fold-local transforms", {
  d<-example_data(24)
  ids<-rep(1:3,each=8)
  cv<-suppressWarnings(cv_protect(y~a+b,d,grid=data.frame(lasso=c(0.5,2),ridge=c(1,1)),
       fold_id=ids,draws=30,warmup=30,chains=2,seed=83))
  expect_equal(nrow(cv$scores),2)
  expect_equal(nrow(cv$fold_scores),6)
  expect_equal(cv$scores$mse[cv$best],mean((d$y-cv$predictions)^2))
  expect_equal(cv$fit$design$n,24)
  expect_equal(cv$fold_id,ids)
  seeds<-protectBayes:::.with_seed(83,sample.int(.Machine$integer.max,7))
  fit<-protect_elastic_net(y~a+b,d[ids!=1,],lasso=cv$scores$lasso[1],ridge=1,
                          draws=30,warmup=30,chains=2,seed=seeds[1])
  expect_equal(cv$fold_scores$mse[1],mean((d$y[ids==1]-predict(fit,d[ids==1,]))^2))
  expect_error(cv_protect(y~a+b,d,fold_id=rep(0,24)),"fold_id")
  expect_error(cv_protect(y~a+b,d,grid=data.frame(lasso=-1,ridge=1)),"nonnegative")
})
