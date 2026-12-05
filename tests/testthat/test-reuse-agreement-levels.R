test_that("a fitted model scores each agreement level independently of the batch", {
    counts <- function(x) {
        structure(cbind(gamma.1 = x, counts = rep(1, length(x))),
                  class = c("fastLink", "tableCounts"))
    }
    # The probability vectors have the layout of a saved emlinkMARmov fit.
    fit <- structure(list(p.m = .5, p.gamma.k.m = list(c(.05, .15, .80)),
                          p.gamma.k.u = list(c(.80, .15, .05)),
                          patterns.w = counts(0:2)), class = c("fastLink", "fastLink.EM"))
    score <- function(x, model = fit) emlinkRS(counts(x), model, 3, 3)
    exact <- .80 / (.80 + .05)
    expect_equal(as.numeric(score(0:2)$zeta.j[3]), exact)
    expect_equal(as.numeric(score(c(0, 2))$zeta.j[2]), exact)
    subset <- score(c(2, NA, 0))
    expect_equal(as.numeric(subset$zeta.j), c(exact, .5, 1 - exact))
    expect_equal(as.numeric(score(1, subset)$zeta.j), .5)

    # A binary field can have codes 0 and 2, with only two fitted probabilities.
    fit$patterns.w <- counts(c(0, 2))
    fit$p.gamma.k.m <- list(c(.10, .90))
    fit$p.gamma.k.u <- list(c(.90, .10))
    expect_equal(as.numeric(score(2)$zeta.j), .9)
    expect_error(score(1), "not observed during training")
})

test_that("fastLink keeps exact matches when no partial agreements occur at prediction", {
    records <- function(names) data.frame(name = names, id = seq_along(names))
    link <- function(a, b, ...) {
        fastLink(records(a), records(b), varnames = "name", stringdist.match = "name",
                 partial.match = "name", n.cores = 1, ...)
    }
    set.seed(19)
    fit <- link(c("ABCD", "AND_NOW_FOR", "ABCDEFG"),
                c("ABCD", "SOMETHING_COMPLETELY_DIFFERENT", "ABCDEFG"),
                estimate.only = TRUE)
    expect_warning(
        matches <- link(c("ABCD", "THIS_SHOULD_NOT_MATTER"),
                        c("ABCD", "NEITHER_SHOULD_THIS"), em.obj = fit)$matches,
        "There are no partial matches"
    )
    expect_equal(matches$inds.a, 1L)
    expect_equal(matches$inds.b, 1L)
})
