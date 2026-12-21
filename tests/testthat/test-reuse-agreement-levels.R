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

test_that("training is invariant to pattern order across 720 record pairs", {
    patterns <- as.matrix(expand.grid(gamma.3 = c(0, 2), gamma.2 = c(0, 2),
                                      gamma.1 = c(0, 2)))[, 3:1]
    patterns <- cbind(patterns, counts = c(500, 30, 20, 10, 10, 20, 30, 100))
    train <- function(rows) {
        set.seed(42)
        emlinkMARmov(patterns[rows, ], 24, 30)
    }
    fit <- train(1:8)
    expect_identical(emlinkRS(fit, fit, 24, 30)$zeta.j, fit$zeta.j)
    expect_gt(fit$zeta.j[8], .99)
    expect_lt(fit$zeta.j[1], .01)
    set.seed(42)
    joint <- emlinklog(patterns, 24, 30)
    set.seed(42)
    joint.rev <- emlinklog(patterns[8:1, ], 24, 30)
    expect_equal(as.numeric(joint$zeta.j), rev(as.numeric(joint.rev$zeta.j)))
    expect_error(emlinkRS(joint, joint, 24, 30), "cond.indep")
    for (rows in list(8:1, c(3, 8, 6, 5, 7, 2, 1, 4))) {
        other <- train(rows)
        expect_equal(other$agreement.levels, fit$agreement.levels)
        expect_equal(other$zeta.j[order(rows)], as.vector(fit$zeta.j))
        expect_equal(other$p.gamma.k.m, fit$p.gamma.k.m)
        expect_equal(other$p.gamma.k.u, fit$p.gamma.k.u)
    }
})

test_that("new records are compared in the fitted field order", {
    data(samplematch)
    fields <- c("firstname", "lastname", "birthyear")
    set.seed(404)
    fit <- fastLink(dfA, dfB, varnames = fields, estimate.only = TRUE, n.cores = 1)
    score <- function(vars) {
        fastLink(dfA, dfB, varnames = vars, em.obj = fit, n.cores = 1,
                 threshold.match = .001, dedupe.matches = FALSE)
    }
    saved <- serialize(fit, NULL)
    original <- score(fields)
    reversed <- score(rev(fields))
    expect_identical(serialize(fit, NULL), saved)
    expect_identical(reversed$matches, original$matches)
    expect_equal(reversed$posterior, original$posterior)
    expect_error(score(c("firstname", "city", "birthyear")), "fields")
})

test_that("a saved fit with ambiguous agreement order must be refitted", {
    counts <- structure(cbind(gamma.1 = c(2, 0), counts = c(1, 3)),
                        class = c("fastLink", "tableCounts"))
    old <- structure(list(p.m = .5, patterns.w = counts,
                          p.gamma.k.m = list(c(.1, .9)), p.gamma.k.u = list(c(.9, .1))),
                     class = "fastLink.EM")
    expect_error(emlinkRS(counts, old, 2, 2), "Refit")
})

test_that("missing comparisons drop out of a hand-calculated two-field posterior", {
    fit <- structure(list(
        p.m = .2, agreement.levels = list(c(0, 2), 0:2),
        p.gamma.k.m = list(c(.1, .9), c(.1, .3, .6)),
        p.gamma.k.u = list(c(.8, .2), c(.6, .3, .1))
    ), class = "fastLink.EM")
    patterns <- structure(cbind(gamma.1 = c(2, NA, NA), gamma.2 = c(2, 2, NA),
                                counts = 1), class = c("fastLink", "tableCounts"))
    m <- .2 * c(.9 * .6, .6, 1)
    u <- .8 * c(.2 * .1, .1, 1)
    expect_equal(as.vector(emlinkRS(patterns, fit, 1, 3)$zeta.j), m / (m + u))
})
