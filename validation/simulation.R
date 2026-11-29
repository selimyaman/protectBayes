# Run from the protectBayes repository root. No downloaded datasets.
# Prior-predictive calibration is a diagnostic experiment, not a proof.
library(protectBayes)
args <- commandArgs(trailingOnly=TRUE)
reps <- if (length(args)) as.integer(args[1]) else 50L
if (is.na(reps) || reps < 2) stop('reps must be >=2')
rows <- list(); timing <- proc.time()[3]
for (method in c('lasso','elastic_net')) for (r in seq_len(reps)) {
  set.seed(70000+r)
  X <- matrix(rnorm(40*3),40,3)
  X[,2] <- 0.6*X[,1]+0.8*X[,2]
  colnames(X)<-c('theory','explore1','explore2')
  s <- 1/rgamma(1,2,rate=1)
  if (method=='lasso') {
    l2 <- rgamma(1,1,rate=0.1)
    v <- rexp(3,rate=c(1,l2/2,l2/2))
    beta <- rnorm(3,sd=sqrt(s*v))
  } else {
    beta <- c(rnorm(1,sd=2),0,0)
    for(j in 2:3) repeat {
      z<-sample(c(-1,1),1)*rexp(1)
      if (runif(1)<exp(-0.7*z^2/2)) { beta[j]<-z; break }
    }
  }
  y <- drop(X%*%beta+rnorm(40,sd=sqrt(s)))
  common<-list(x=X,y=y,protected='theory',intercept=FALSE,standardize=FALSE,
               variance_prior=c(2,1),draws=1000,warmup=500,chains=4,seed=90000+r)
  f<-if(method=='lasso') do.call(protect_lasso,common) else
    do.call(protect_elastic_net,c(common,list(lasso=1,ridge=0.7,protected_sd=2)))
  dg<-diagnostics(f)
  for(j in seq_len(3)) {
    b<-as.vector(f$beta[,,j]); q<-quantile(b,c(.05,.95))
    rows[[length(rows)+1L]]<-data.frame(method=method,replicate=r,parameter=colnames(X)[j],
      truth=beta[j],mean=mean(b),lower=q[1],upper=q[2],covered=beta[j]>=q[1] && beta[j]<=q[2],
      rank_fraction=mean(b<beta[j]),rhat=dg$rhat[j],ess_bulk=dg$ess_bulk[j])
  }
  b<-as.vector(f$sigma); q<-quantile(b,c(.05,.95)); j<-4
  rows[[length(rows)+1L]]<-data.frame(method=method,replicate=r,parameter='sigma',
    truth=sqrt(s),mean=mean(b),lower=q[1],upper=q[2],covered=sqrt(s)>=q[1] && sqrt(s)<=q[2],
    rank_fraction=mean(b<sqrt(s)),rhat=dg$rhat[j],ess_bulk=dg$ess_bulk[j])
  if(r%%10==0) cat(method,r,'/',reps,'\n')
}
result<-do.call(rbind,rows)
write.csv(result,'validation/simulation-draw-summary.csv',row.names=FALSE)
coverage<-do.call(rbind,lapply(split(result,list(result$method,result$parameter)),function(d){
  ci<-binom.test(sum(d$covered),nrow(d),conf.level=.95)$conf.int
  data.frame(method=d$method[1],parameter=d$parameter[1],datasets=nrow(d),
    coverage=mean(d$covered),ci_lower=ci[1],ci_upper=ci[2],
    mean_rank=mean(d$rank_fraction),max_rhat=max(d$rhat),min_ess_bulk=min(d$ess_bulk))
}))
write.csv(coverage,'validation/simulation-coverage.csv',row.names=FALSE)
print(coverage,row.names=FALSE)
cat('Elapsed seconds:',proc.time()[3]-timing,'\n')
sessionInfo()
