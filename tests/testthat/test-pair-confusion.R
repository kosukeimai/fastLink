test_that("a rejected pair contributes its entire match probability", {
    fit <- pair_fit(c(.90, .80))
    result <- confusion(fit)
    expect_equal(unname(result$confusion.table), matrix(c(.9, .8, .1, .2), 2))
    expect_equal(result$addition.info["Sensitivity (%)", 1], 52.94)
    expect_equal(result$addition.info["False Negative Rate (%)", 1], 47.06)
    expect_equal(confusion(fit, .90), result)
    expect_equal(confusion(list(fit, fit))$confusion.table, 2 * result$confusion.table)
})

test_that("all scored pairs contribute, including those below the retrieval cutoff", {
    fit <- pair_fit(c(.9, .85, .0005), c(2, 1, 3), n.a = 2)
    fit$posterior <- c(.9, .9, .85)
    expected <- matrix(c(2.65, .0015, .35, 2.9985), 2)
    expect_equal(unname(confusion(fit)$confusion.table), expected)
    for (t in c(0, .0005, .85, .90, 1)) {
        result <- confusion(fit, t)
        expect_equal(sum(result$confusion.table), 6)
        expect_true(all(result$confusion.table >= 0))
        rates <- result$addition.info[-1, 1]
        expect_true(all(is.na(rates) | (rates >= 0 & rates <= 100)))
    }
    expect_true(is.na(confusion(fit, 1)$addition.info["Positive Predicted Value (%)", 1]))
    for (t in list(-1, 1.1, NA_real_, c(.5, .9))) {
        expect_error(confusion(fit, t), "threshold")
    }
})

test_that("deduplication does not change model-based errors", {
    set.seed(1)
    draw <- function() as.data.frame(replicate(4, sample.int(25, 300, replace = TRUE)))
    a <- draw()
    b <- draw()
    for (j in 1:4) {
        i <- which(runif(200) >= .2)
        b[i, j] <- a[i, j]
    }
    b <- b[sample.int(300), ]
    fit <- function(dedupe) {
        set.seed(404)
        fastLink(a, b, varnames = names(a), n.cores = 1, return.all = TRUE,
                 dedupe.matches = dedupe)
    }
    full <- fit(FALSE)
    reduced <- fit(TRUE)
    expect_gt(length(full$posterior), nrow(a))
    expect_lt(length(reduced$posterior), length(full$posterior))
    p <- rep(as.vector(full$EM$zeta.j), full$EM$patterns.w[, "counts"])
    expect_length(p, 90000)
    expected <- matrix(c(sum(p[p >= .85]), sum(p[p < .85]),
                         sum(1 - p[p >= .85]), sum(1 - p[p < .85])), 2)
    for (x in list(full, reduced)) {
        result <- confusion(x)
        expect_equal(unname(result$confusion.table), expected)
        tab <- summary(x, thresholds = c(.85, .95), digits = 2)
        expect_equal(tab[4, 2], paste0(result$addition.info["False Negative Rate (%)", 1], "%"))
        expect_equal(as.numeric(sub("%", "", tab[3, 2])),
                     round(100 * expected[1, 2] / sum(expected[1, ]), 2))
    }
})

test_that("ordinary summary error rates use uncapped pair counts", {
    fit <- pair_fit(c(.90, .85, .0005), c(2, 1, 3), n.a = 2)
    for (x in list(fit, aggregateEM(list(fit, fit)))) {
        tab <- summary(x, thresholds = .85)
        expect_equal(tab[3, 2], "11.667%")
        expect_equal(tab[4, 2], "0.057%")
    }
    fit$EM$patterns.w[1, "counts"] <- 1
    expect_error(confusion(fit), "Refit")
    expect_error(summary(fit), "Refit")
})

test_that("zero denominators leave rates undefined", {
    none <- confusion(pair_fit(0))
    expect_true(is.na(none$addition.info["Sensitivity (%)", 1]))
    expect_true(is.na(none$addition.info["F1 Score (%)", 1]))
    all <- confusion(pair_fit(1))
    expect_true(is.na(all$addition.info["Specificity (%)", 1]))
    expect_equal(all$addition.info["Sensitivity (%)", 1], 100)
})
