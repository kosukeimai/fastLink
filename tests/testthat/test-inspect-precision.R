test_that("display precision does not change expected matches", {
    em <- structure(list(
        patterns.w = cbind(gamma.1 = c(0, 2), counts = c(10000, 5)),
        zeta.j = c(.00049, .9), p.gamma.k.m = list(c(.1, .9))
    ), class = c("fastLink", "fastLink.EM"))

    for (digits in c(0, 3, 4, 6)) {
        result <- inspectEM(em, c(0, 1), digits)
        expect_equal(result$num.matches, 9.4)
        expect_equal(result$match.patterns$zeta.j, round(em$zeta.j, digits))
    }
    expect_equal(inspectEM(em, .85, digits = 0)$num.matches, 4.5)
})
