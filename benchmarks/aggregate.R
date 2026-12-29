library(antitrust)
set.seed(123)
mk <- function(n,input) {
  idx <- seq_len(n)
  p <- if(input) .018+.015*idx/n else 1.8+.45*idx/n
  a <- if(input) 120 else -2
  shares <- runif(n,.1,.6)
  shares <- shares/sum(shares)*runif(1,.55,.92)
  owners <- paste0("A",rep(seq_len(ceiling(n/2)),each=2)[idx])
  S <- tapply(shares,owners,sum)[owners]
  margins <- as.numeric(1/abs(a)/(1-S)/p)
  fit <- calibrate("logit","bertrand",prices=p,shares=shares,margins=margins,
     ownerPre=owners,output=!input,insideSize=1000,priceOutside=if(input) .015 else .5)
  o <- owners;o[o==owners[1]]<-tail(owners,1)
  post <- simulate(fit,o)
  old <- function() calcPrices(post,FALSE)
  new <- function() calcPricesAG(post,FALSE)
  boot <- function() calcPrices(post,TRUE)
  agboot <- function() calcPricesAG(post,TRUE)
  cmp <- max(abs(old()-new()))
  bench <- function(f,nreps=10L) {
    invisible(f())
    median(replicate(3L,{
      start <- proc.time()[3]
      for (i in 1:nreps) f()
      1000*(proc.time()[3]-start)/nreps
    }))
  }
  cat(n,input,cmp,bench(boot),bench(agboot),bench(old),bench(new),"\n")
}
cat(as.character(packageVersion("antitrust")),"n input maxDiff FOCbase AGbase FOCpost AGpost\n")
for(input in c(TRUE,FALSE)) for (n in c(5,10,25)) mk(n,input)

# Repeated copies are independent firms. Solve 400 states at once.
if ("logitAggregate" %in% getNamespaceExports("antitrust")) {
    counts <- as.matrix(expand.grid(A=0:1, B=0:1, C=0:9, D=0:9))
    solve_states <- function(n) logitAggregate(log(c(.9,1.3,1.7,2.1))-3,
        rep(.03,4), LETTERS[1:4], 100, n, marketSize=900)
    batch <- function() solve_states(counts)
    single <- function() lapply(seq_len(nrow(counts)),
        function(i) solve_states(counts[i,,drop=FALSE]))
    z <- batch()
    w <- single()
    stopifnot(max(abs(z$profit-do.call(rbind,lapply(w,"[[","profit")))) < 1e-9)
    ms <- function(f) median(replicate(5,{
        t <- proc.time()[3]
        f()
        1000*(proc.time()[3]-t)
    }))
    cat("400 markets, milliseconds, batch and serial",ms(batch),ms(single),"\n")
}
