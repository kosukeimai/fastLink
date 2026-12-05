test_that("clusterMatch uses every selected principal component", {
    set.seed(115)
    words <- replicate(200, paste(sample(letters, 8, replace = TRUE), collapse = ""))
    fit <- clusterMatch(words[1:100], words[101:200], nclusters = 3,
                        word.embed = TRUE, min.var = .04)

    expect_gt(length(fit$dims.pca), 1L)
    expect_equal(colnames(fit$kmeans$centers), colnames(fit$pca$x)[fit$dims.pca])
})
