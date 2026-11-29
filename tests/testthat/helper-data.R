example_data <- function(n = 40) {
  set.seed(7)
  d <- data.frame(a = rnorm(n, 5, 2), b = rnorm(n), c = rnorm(n))
  d$y <- 4 + 1.5*d$a - d$b + rnorm(n)
  d
}
quick <- list(draws = 35, warmup = 30, chains = 2)
