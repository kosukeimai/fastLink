test_that("geographic error rates use scored pairs even after assignment", {
    block <- pair_fit(c(.9, .1), c(1, 3), n.a = 2)
    block$retained.counts <- c(1, 0)
    fit <- aggregateEM(list(block, block), c(TRUE, FALSE))
    # Each block misses .3 of 1.2 expected matches and declares one pair.
    tab <- summary(fit, thresholds = .85)
    expect_equal(tab[7:12, 3], c("10%", "5%", "5%", "25%", "12.5%", "12.5%"))
    expect_equal(summary(fit, thresholds = .85, weighted = FALSE)[11:12, 3],
                 c("25%", "25%"))
})

test_that("across-area comparisons scale both missed and expected matches", {
    a <- pair_fit(c(.9, .1), c(1, 3), n.a = 2)
    b <- pair_fit(c(.8, .2), c(2, 2), n.a = 2)
    b$retained.counts <- c(1, 0)
    fit <- aggregateEM(list(a, b), c(TRUE, FALSE))
    tab <- summary(fit, thresholds = c(.75, .85), num.comparisons = 2)
    # Expected matches = 1.2 + 2/2. Missed = .3 + .4/2 or .3 + 2/2.
    tab <- matrix(as.character(unlist(tab)), nrow = nrow(tab))
    expect_equal(tab[10, 3], "22.727%")
    expect_equal(tab[10, 4], "59.091%")
    expect_equal(tab[7, 3], "16.667%")
    expect_equal(tab[1, 3], "2")
    expect_error(summary(fit, num.comparisons = 0), "num.comparisons")
})
