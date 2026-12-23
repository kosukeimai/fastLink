test_that("deduplication changes retained links but leaves the fit intact", {
    data(samplematch)
    run <- function(dedupe, cutoff = .001) {
        set.seed(404)
        fastLink(dfA, dfB, varnames = c("firstname", "lastname", "birthyear"),
                 threshold.match = cutoff, dedupe.matches = dedupe, n.cores = 1)
    }
    full <- run(FALSE)
    reduced <- run(TRUE)
    expect_identical(reduced$EM, full$EM)
    inspect <- function(x) inspectEM(x$EM, c(0, 1), digits = 12)$num.matches
    expect_equal(inspect(reduced), inspect(full))
    expect_equal(sum(reduced$EM$patterns.w[, "counts"]), nrow(dfA) * nrow(dfB))

    # Count the actual returned pairs independently, including empty patterns.
    key <- function(x) apply(x[, 1:3], 1, paste, collapse = "")
    ids <- key(full$EM$patterns.w)
    expected <- as.integer(table(factor(key(reduced$patterns), levels = ids)))
    expect_equal(reduced$retained.counts, expected)
    expect_equal(sum(reduced$retained.counts), length(reduced$matches$inds.a))
    expect_true(any(ids %in% key(full$patterns) & expected == 0))
    totals <- summarize.em(reduced, .001)
    expect_equal(totals$tpc.0.1, length(reduced$matches$inds.a))
    expect_equal(totals$tmc.0.1, sum(reduced$posterior))

    geo <- function(fit) {
        blocks <- aggregateEM(list(fit, fit), c(TRUE, FALSE))
        summary(blocks, thresholds = .001, digits = 8)
    }
    expect_equal(geo(reduced)[7:12, 3], geo(full)[7:12, 3])
    expect_equal(geo(reduced$EM)[7:12, 3], geo(full)[7:12, 3])
    expect_false(geo(reduced)[10, 3] == "0%")

    expect_warning(empty <- run(TRUE, 1), "No matches found")
    expect_identical(empty$EM, full$EM)
    expect_equal(empty$retained.counts, integer(length(ids)))
})

test_that("both assignment methods count retained patterns in model order", {
    em <- list(patterns.w = cbind(gamma.1 = c(2, 0), counts = c(2, 2)),
               zeta.j = c(.9, .1))
    pairs <- expand.grid(inds.a = 1:2, inds.b = 1:2)
    patterns <- data.frame(gamma.1 = c(2, 0, 0, 2))
    records <- data.frame(value = 1:4, .pattern.id = 10:13)
    for (method in c(FALSE, TRUE)) {
        result <- dedupeMatches(records, records, em, pairs, patterns, linprog = method)
        expect_identical(result$EM, em)
        expect_equal(result$retained.counts, c(2, 0))
        expect_equal(result$matchesA$.pattern.id, c(10, 13))
    }
})
