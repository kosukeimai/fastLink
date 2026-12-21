test_that("getMatches keeps column names and aligns rows in both result formats", {
    a <- data.frame(name = c("Alice", "Bob"), a_id = 1:2)
    b <- data.frame(name = c("Bob", "Alice"), b_id = c(102L, 101L))
    indices <- structure(list(inds.a = 1:2, inds.b = 2:1), class = "matchesLink")
    fit <- structure(list(matches = indices, patterns = data.frame(gamma = c(2, 2)),
                          posterior = c(.99, .80)), class = "fastLink")

    for (result in list(indices, fit)) {
        expected <- data.frame(name = a$name, a_id = 1:2, b_id = 101:102)
        if (inherits(result, "fastLink")) {
            expected <- data.frame(expected[1, ], gamma = 2, posterior = .99)
        }

        expect_identical(getMatches(a, b, result), expected)
        expect_identical(getMatches(a["name"], b, result), expected[names(expected) != "a_id"])
        expect_identical(getMatches(a, b["b_id"], result), expected)
        expect_identical(getMatches(a, b["name"], result), expected[names(expected) != "b_id"])

        separate <- getMatches(a["name"], b["b_id"], result, combine.dfs = FALSE)
        expect_s3_class(separate$dfA.match, "data.frame")
        expect_s3_class(separate$dfB.match, "data.frame")
        expect_identical(separate$dfA.match$name, expected$name)
        expect_identical(separate$dfB.match$b_id, expected$b_id)
    }
})
