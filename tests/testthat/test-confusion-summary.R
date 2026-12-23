test_that("confusion summaries preserve the caller's printing precision", {
    old <- options(digits = 11)
    on.exit(options(old), add = TRUE)
    fit <- structure(list(nobs.a = 10, nobs.b = 10, posterior = c(.896, .774)),
                     class = c("fastLink", "confusionTable"))

    single <- confusion(fit)
    expect_identical(getOption("digits"), 11L)
    expect_equal(as.vector(single$addition.info),
                 c(10, 99.03, 98.86, 89.60, 99.90, 1.14, 0.97, 98.87, 94.08))

    options(digits = 11)
    block <- list(confusion.table = matrix(c(8, 2, 2, 12), 2))
    combined <- aggconfusion(list(block))
    expect_identical(getOption("digits"), 11L)
    expect_identical(rownames(combined$addition.info), rownames(single$addition.info))
    expect_equal(as.vector(combined$addition.info),
                 c(24, 80, 85.71, 80, 85.71, 14.29, 20, 83.33, 80))
})

test_that("confusion retains fractional counts through repeated aggregation", {
    fit <- structure(list(nobs.a = 10, nobs.b = 10, posterior = c(.896, .774)),
                     class = c("fastLink", "confusionTable"))
    result <- confusion(fit)
    expect_equal(unname(result$confusion.table),
                 matrix(c(.896, .104, .008774, 8.991226), 2, byrow = TRUE))

    block <- list(confusion.table = matrix(c(.896, .104, .104, .896), 2))
    ten <- aggconfusion(rep(list(block), 10))
    expect_equal(unname(ten$confusion.table), 10 * block$confusion.table)
    nested <- aggconfusion(rep(list(aggconfusion(list(block))), 10))
    expect_equal(nested, ten)
})

test_that("rates are rounded only once", {
    block <- list(confusion.table = matrix(c(50, 51, 51, 50), 2))
    rates <- aggconfusion(list(block))$addition.info
    expect_equal(rates["Sensitivity (%)", 1], round(100 * 50 / 101, 2))
})
