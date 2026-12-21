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

test_that("missing numeric values never count as matches", {
    a <- c(1, 3, NA)
    b <- c(1, 2, NA)
    for (g in list(gammaNUMCKpar(a, b, n.cores = 1, cut.a = 1, cut.p = 2),
                   gammaNUMCK2par(a, b, n.cores = 1, cut.a = 1))) {
        counts <- tableCounts(list(g), 3, 3, n.cores = 1)
        expect_equal(sum(counts[, "counts"]), 9)
        expect_equal(unname(counts[is.na(counts[, "gamma.1"]), "counts"]), 5)
    }
})

test_that("numeric matches agree with direct comparisons of every pair", {
    a <- c(3, -1, 3, NA, 7, 10)
    b <- c(NA, 1, 2, 2, 7, 10)
    distance <- abs(outer(a, b, "-"))
    for (partial in c(FALSE, TRUE)) {
        if (partial) {
            g <- gammaNUMCKpar(a, b, n.cores = 1, cut.a = 1, cut.p = 2)
            expect_s3_class(g, "gammaNUMCKpar")
        } else {
            g <- gammaNUMCK2par(a, b, n.cores = 1, cut.a = 1)
            expect_s3_class(g, "gammaNUMCK2par")
            expect_null(g$matches1)
        }
        expect_identical(g$nas, list(which(is.na(a)), which(is.na(b))))
        for (level in 1:2) {
            observed <- matrix(0L, length(a), length(b))
            for (pair in g[[paste0("matches", level)]]) {
                observed[pair[[1]], pair[[2]]] <- observed[pair[[1]], pair[[2]]] + 1L
            }
            expected <- if (level == 2) distance <= 1 else partial & distance > 1 & distance <= 2
            expect_equal(observed, 1L * (!is.na(distance) & expected))
        }
    }
})
