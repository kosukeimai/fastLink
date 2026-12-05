test_that("numeric comparisons restore indexes on the side that was split", {
    short <- c(14998.5, 15000)
    long <- seq_len(15000L)
    for (swap in c(FALSE, TRUE)) {
        a <- if (swap) long else short
        b <- if (swap) short else long
        pairs <- function(i, j) if (swap) list(j, i) else list(i, j)
        full <- list(pairs(2L, 15000L))
        partial <- list(pairs(1L, 14998L), pairs(1L, 14999L))
        compared <- gammaNUMCKpar(a, b, n.cores = 1, cut.a = .25, cut.p = .75)
        expect_equal(compared$matches2, full)
        expect_equal(compared$matches1, partial)
        expect_equal(gammaNUMCK2par(a, b, n.cores = 1, cut.a = .25)$matches2, full)
    }
})
