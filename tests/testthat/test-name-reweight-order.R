test_that("name-adjusted probabilities follow the input pairs through both merges", {
    data(samplematch)
    fields <- c("firstname", "lastname", "birthyear")
    gammas <- lapply(fields, function(field) {
        gammaKpar(dfA[[field]], dfB[[field]], n.cores = 1)
    })

    for (dedupe in c(FALSE, TRUE)) {
        set.seed(404)
        fit <- fastLink(dfA, dfB, varnames = fields, threshold.match = .001,
                        dedupe.matches = dedupe, reweight.names = TRUE,
                        firstname.field = "firstname", n.cores = 1)
        expect_gt(length(unique(fit$posterior)), 1L)
        expect_equal(is.na(fit$posterior), fit$patterns$gamma.1 != 2)

        # A record can occur in several pairs, so permute the pairs together.
        i <- sample.int(length(fit$posterior))
        pairs <- list(inds.a = fit$matches$inds.a[i], inds.b = fit$matches$inds.b[i])
        shuffled <- nameReweight(dfA, dfB, fit$EM, gammas, pairs, fields,
                                 fields == "firstname", fit$patterns[i, , drop = FALSE],
                                 threshold.match = .001, n.cores = 1)
        expect_equal(shuffled, fit$posterior[i])
    }
})
