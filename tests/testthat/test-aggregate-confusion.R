test_that("aggregating confusion tables preserves each error count and rate", {
    counts <- matrix(c(8, 1, 3, 12), nrow = 2, byrow = TRUE)
    block <- list(confusion.table = counts)

    one <- aggconfusion(list(block))
    second <- list(confusion.table = matrix(c(2, 4, 1, 3), 2, byrow = TRUE))
    two <- aggconfusion(list(first = block, second = second))
    expect_equal(unname(one$confusion.table), counts)
    expect_equal(unname(two$confusion.table), matrix(c(10, 5, 4, 15), 2, byrow = TRUE))
    expect_equal(as.vector(two$addition.info),
                 c(34, 71.43, 75, 66.67, 78.95, 25, 28.57, 73.53, 68.97))
})

test_that("aggregation rejects malformed counts before matrix addition", {
    valid <- list(confusion.table = matrix(1:4, 2))
    for (bad in list(1, 1:4, matrix(1:4, 1), matrix("1", 2, 2), NULL)) {
        expect_error(aggconfusion(list(valid, list(confusion.table = bad))),
                     "numeric 2 x 2 matrix", fixed = TRUE)
    }
    expect_error(aggconfusion(list()), "non-empty list")
})
