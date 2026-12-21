test_that("zero string cutoffs include zero similarities without duplicating full matches", {
    a <- c("abc", "def")
    b <- c("abc", "xyz")
    all.pairs <- list(list(1L, 1L), list(2L, 1L), list(1L, 2L), list(2L, 2L))
    for (method in c("jw", "jaro", "lv", "dl")) {
        binary <- gammaCK2par(a, b, method = method, cut.a = 0, n.cores = 1)
        partial <- gammaCKpar(a, b, method = method, cut.a = 1, cut.p = 0, n.cores = 1)
        expect_equal(binary$matches2, all.pairs)
        expect_equal(partial$matches2, all.pairs[1])
        expect_equal(partial$matches1, all.pairs[-1])
    }
})

test_that("missing strings remain missing at a zero cutoff", {
    a <- c("abc", NA)
    b <- c("xyz", "abc", NA)
    binary <- gammaCK2par(a, b, cut.a = 0, n.cores = 1)
    partial <- gammaCKpar(a, b, cut.a = 1, cut.p = 0, n.cores = 1)
    expect_equal(binary$matches2, list(list(1L, 1L), list(1L, 2L)))
    expect_equal(partial$matches2, list(list(1L, 2L)))
    expect_equal(partial$matches1, list(list(1L, 1L)))
    expect_identical(binary$nas, list(2L, 3L))
    expect_identical(partial$nas, binary$nas)
})
