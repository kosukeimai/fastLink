test_that("sparse counts agree with direct comparisons, including missing values", {
    a <- c("x", "x", "y", NA)
    b <- c("x", "z", "y")
    x <- c(1, 2, 2, 3)
    y <- c(2, 3, 3)
    fields <- list(gammaKpar(a, b, n.cores = 1), gammaKpar(x, y, n.cores = 1))
    observed <- tableCounts(fields, length(a), length(b), n.cores = 1)

    expected <- table(outer(a, b, "=="), outer(x, y, "=="), useNA = "ifany")
    expect_equal(sum(observed[, "counts"]), length(a) * length(b))
    expect_equal(nrow(observed), sum(expected > 0))
    expect_identical(anyDuplicated(observed[, 1:2]), 0L)
    row <- match(observed[, "gamma.1"], c(0, 2, NA))
    col <- match(observed[, "gamma.2"], c(0, 2))
    expect_equal(observed[, "counts"], as.numeric(expected[cbind(row, col)]))
})

test_that("sparse counts handle empty and full agreement matrices", {
    for (value in c("x", "y")) {
        g <- gammaKpar(rep("x", 3), rep(value, 2), n.cores = 1)
        observed <- tableCounts(list(g), 3, 2, n.cores = 1)
        expect_identical(unclass(observed), c(gamma.1 = 2 * (value == "x"), counts = 6))
    }
})
