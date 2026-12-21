test_that("literal identifiers remain distinct from missing strings", {
    a <- c("1234MF", "9876ES", NA, "")
    b <- c("9876ES", NA, "1234MF", "1234MG")
    exact <- gammaKpar(a, b, n.cores = 1)
    binary <- gammaCK2par(a, b, method = "lv", cut.a = .9, n.cores = 1)
    partial <- gammaCKpar(a, b, method = "lv", cut.a = .9, cut.p = .8, n.cores = 1)
    for (g in list(exact, binary, partial)) {
        expect_identical(g$nas, list(3:4, 2L))
        expect_setequal(g$matches2, list(list(1L, 3L), list(2L, 1L)))
        counts <- tableCounts(list(g), length(a), length(b), n.cores = 1)
        expect_equal(unname(counts[is.na(counts[, 1]), "counts"]), 10)
        expect_equal(sum(counts[, "counts"]), 16)
    }
    expect_equal(partial$matches1, list(list(1L, 4L)))
})
