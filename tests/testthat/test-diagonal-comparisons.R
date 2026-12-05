test_that("numeric cutoffs classify full and partial diagonal matches", {
    a <- c(0, 10, 20)
    b <- c(0.5, 11.5, 24)
    first <- list(1L, 1L)
    second <- list(2L, 2L)

    # Adding a distant fourth value turns the diagonal matrix into a rectangular one.
    for (values in list(b, c(b, 100))) {
        binary <- gammaNUMCK2par(a, values, cut.a = 2, n.cores = 1)
        partial <- gammaNUMCKpar(a, values, cut.a = 1, cut.p = 2, n.cores = 1)
        expect_equal(binary$matches2, list(first, second))
        expect_equal(partial$matches2, list(first))
        expect_equal(partial$matches1, list(second))
    }
})

test_that("string cutoffs classify full and partial diagonal matches", {
    a <- c("abcdef", "uvwxyz", "123456")
    b <- c("abcxef", "uvwxzz", "123456")
    # The diagonal similarities are 5/6, 5/6 and 1.
    pairs <- lapply(1:3, function(i) list(i, i))
    binary <- gammaCK2par(a, b, method = "lv", cut.a = .8, n.cores = 1)
    partial <- gammaCKpar(a, b, method = "lv", cut.a = .9, cut.p = .8, n.cores = 1)

    expect_equal(binary$matches2, pairs)
    expect_equal(partial$matches2, pairs[3])
    expect_equal(partial$matches1, pairs[1:2])
})

test_that("zero numeric cutoffs preserve exact agreement", {
    values <- c(0, 10, 20)
    pairs <- lapply(seq_along(values), function(i) list(i, i))
    binary <- gammaNUMCK2par(values, values, n.cores = 1, cut.a = 0)
    partial <- gammaNUMCKpar(values, values, n.cores = 1, cut.a = 0, cut.p = 0)
    expect_equal(binary$matches2, pairs)
    expect_equal(partial$matches2, pairs)
    expect_length(partial$matches1, 0)
})
