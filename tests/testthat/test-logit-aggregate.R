# A. Counting products instead of independent owners distorts merger effects.
test_that("portfolio counts satisfy each product FOC and outside normalization", {
    n <- rbind(empty=c(A=0,B=0),single=c(A=1,B=0),rivals=c(A=2,B=3))
    owners <- c(x="A",y="A",z="B")
    v <- c(x=.8,y=1.5,z=.6)
    costs <- c(x=.1,y=.7,z=1.1)
    for (alpha in c(-2,2)) {
        z <- logitAggregate(v,rev(costs),rev(owners),alpha,n[,2:1],30,.5)
        expect_equal(unname(z$outside[1]),1)
        expect_true(all(is.na(z$price[1,])))
        expect_equal(unname(z$profit[1,]),c(0,0))
        for (j in 2:3) {
            p <- z$price[j,]
            active <- n[j,owners] > 0
            w <- exp(v + alpha*(p-.5))
            w[!active] <- 0
            den <- 1 + sum(n[j,owners]*w)
            q <- w/den
            expect_equal(z$productShare[j,], q, tolerance=1e-10)
            expect_equal(unname(z$surplus[j]), 30*log(den)/abs(alpha), tolerance=1e-10)
            spread <- -sign(alpha)*(p-costs)
            spread[!active] <- 0
            for (i in which(active)) {
                # d profit / d price for a single copy of this product.
                own <- owners == owners[i]
                deriv <- alpha*q*((seq_along(q)==i)-q[i])
                foc <- -sign(alpha)*q[i] + sum(deriv[own]*spread[own])
                expect_lt(abs(foc),1e-10)
                expect_equal(unname(z$profit[j,owners[i]]),
                             30*sum(spread[own]*q[own]),tolerance=1e-10)
            }
        }
    }
})

# A. Independent price solver checks signs and product mapping after a merger.
test_that("the new aggregate path matches nonlinear pricing with outside prices", {
    for (input in c(FALSE,TRUE)) {
        p <- if (input) c(.021,.024,.022,.025) else c(2.1,2.4,2.2,2.5)
        alpha <- if (input) 125 else -2
        s <- c(.35,.25,.15,.05)
        own <- LETTERS[1:4]
        fit <- calibrate("logit","bertrand",prices=p,shares=s,
            margins=1/(abs(alpha)*p*(1-s)),ownerPre=own,output=!input,
            priceOutside=if(input) .01 else .3,insideSize=800)
        deal <- simulate(fit,c("A","A","C","D"))
        for (pre in c(TRUE,FALSE)) {
            expect_equal(calcPricesAG(deal,pre),calcPrices(deal,pre),tolerance=1e-6)
        }
    }
})

# A. Loss of tiny outside-option differences biases money-metric welfare.
test_that("extreme utilities retain small surplus and reject unresolved odds", {
    tiny <- logitAggregate(-40,0,"A",-1,marketSize=1e18)
    expect_equal(unname(tiny$surplus),1e18*exp(-41),tolerance=1e-10)
    expect_error(logitAggregate(1e18,0,"A",-1),"precision")
    expect_error(logitAggregate(c(1,2),c(0,0),c(1,1+1e-15),-1),"owner")
    expect_error(logitAggregate(1,1,"A",-1,cbind(B=1)),"counts")
    expect_error(logitAggregate(1,1,"A",-1,cbind(A=1.2)),"counts")
    expect_error(logitAggregate(c(x=1),c(y=1),"A",-1),"product IDs")
    huge <- logitAggregate(c(5000,5000),c(0,0),c("A","B"),-1)
    expect_equal(unname(huge$price[1,]),c(2,2),tolerance=1e-10)
})
