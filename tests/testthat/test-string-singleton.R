test_that("edit scores retain both dimensions when a field has one unique value", {
    for (method in c("lv", "dl")) {
        for (swap in c(FALSE, TRUE)) {
            many <- c("anna", "ann", "zhou")
            one <- c("anna", "anna")
            a <- if (swap) one else many
            b <- if (swap) many else one
            pair <- function(i) if (swap) list(1:2, i) else list(i, 1:2)
            binary <- gammaCK2par(a, b, method = method, cut.a = .9, n.cores = 1)
            partial <- gammaCKpar(a, b, method = method, cut.a = .9, cut.p = .75, n.cores = 1)
            expect_equal(binary$matches2, list(pair(1L)))
            expect_equal(partial$matches2, list(pair(1L)))
            expect_equal(partial$matches1, list(pair(2L)))
        }
    }
})
