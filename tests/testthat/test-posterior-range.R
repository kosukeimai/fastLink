test_that("inspection and plotting use the same inclusive posterior range", {
    em <- structure(list(
        patterns.w = cbind(gamma.1 = c(2, 0, 1, 2, 1, 0), gamma.2 = 0, counts = 1:6),
        zeta.j = c(.9, .79999, .8, .90001, .9, NA),
        p.gamma.k.m = list(c(.1, .2, .7), c(.1, .9))
    ), class = c("fastLink", "fastLink.EM"))

    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off(), add = TRUE)
    check <- function(bounds, expected) {
        result <- inspectEM(em, bounds)
        expect_equal(result$match.patterns$counts, expected)
        drawn <- plot(em, posterior.range = bounds)
        expect_equal(drawn$counts, expected)
    }
    check(c(.8, .9), c(3, 1, 5))
    check(c(.9, .9), c(1, 5))
    check(.9, c(1, 5, 4))
    check(c(.2, .3), numeric())
    expect_equal(inspectEM(em, c(.2, .3))$num.matches, 0)
    for (bounds in list(numeric(), NA_real_, c(.8, .7), c(0, .5, 1), -.1, 1.1, "0.5")) {
        expect_error(inspectEM(em, bounds), "posterior.range")
        expect_error(plot(em, posterior.range = bounds), "posterior.range")
    }
})
