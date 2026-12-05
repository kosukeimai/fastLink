test_that("a posterior interval returns exactly the pairs in that interval", {
    data(samplematch)
    fit <- function(threshold) {
        set.seed(404)
        fastLink(dfA, dfB, varnames = c("firstname", "lastname", "birthyear"),
                 threshold.match = threshold, dedupe.matches = FALSE, n.cores = 1)
    }

    reference <- fit(.001)
    levels <- sort(unique(reference$posterior))
    expect_gte(length(levels), 3L)
    bounds <- levels[c(1, 3)]
    keep <- reference$posterior >= bounds[1] & reference$posterior < bounds[2]
    observed <- fit(bounds)
    expect_identical(observed$matches$inds.a, reference$matches$inds.a[keep])
    expect_identical(observed$matches$inds.b, reference$matches$inds.b[keep])
    expect_identical(observed$posterior, reference$posterior[keep])

    empty <- fit(c(.3, .4))
    expect_length(empty$matches$inds.a, 0L)
    expect_length(empty$matches$inds.b, 0L)
})
