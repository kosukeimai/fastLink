test_that("aggregating confusion tables preserves each error count and rate", {
    counts <- matrix(c(8, 1, 3, 12), nrow = 2, byrow = TRUE)
    block <- list(confusion.table = counts)

    one <- aggconfusion(list(block))
    two <- aggconfusion(list(first = block, second = block))
    expect_equal(unname(one$confusion.table), counts)
    expect_equal(unname(two$confusion.table), 2 * counts)
    expect_equal(two$addition.info["Sensitivity (%)", 1], round(100 * 8 / 11, 2))
    expect_equal(two$addition.info["Positive Predicted Value (%)", 1], round(100 * 8 / 9, 2))
})
