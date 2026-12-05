test_that("inspectEM accepts a fitted object with a confusion table", {
    data(samplematch)
    set.seed(404)
    fit <- fastLink(dfA, dfB, varnames = c("firstname", "lastname", "birthyear"),
                    return.all = TRUE, n.cores = 1)

    expect_s3_class(fit, "confusionTable")
    expect_identical(inspectEM(fit), inspectEM(fit$EM))
    expect_error(inspectEM(list()), "not compatible")
})
