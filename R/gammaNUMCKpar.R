#' gammaNUMCKpar
#'
#' Field comparisons for numeric variables. Three possible agreement patterns are considered:
#' 0 total disagreement, 1 partial agreement, 2 agreement.
#' The distance between numbers is calculated using their absolute distance.
#'
#' @usage gammaNUMCKpar(matAp, matBp, n.cores, cut.a, cut.p)
#'
#' @param matAp vector storing the comparison field in data set 1
#' @param matBp vector storing the comparison field in data set 2
#' @param n.cores Number of cores to parallelize over. Default is NULL.
#' @param cut.a Maximum absolute difference for a full match (inclusive). Default is 1
#' @param cut.p Maximum absolute difference for a partial match (inclusive). Default is 2
#'
#' @return \code{gammaNUMCKpar} returns a list with the indices corresponding to each
#' matching pattern, which can be fed directly into \code{tableCounts} and \code{matchesLink}.
#'
#' @author Ted Enamorado <ted.enamorado@gmail.com>, Ben Fifield <benfifield@gmail.com>, and Kosuke Imai
#'
#' @examples
#' \dontrun{
#' g1 <- gammaNUMCKpar(dfA$birthyear, dfB$birthyear)
#' }
#' @export
gammaNUMCKpar <- function(matAp, matBp, n.cores = NULL, cut.a = 1, cut.p = 2) {
    compare_numeric(matAp, matBp, n.cores, cut.a, cut.p)
}

numeric_field <- function(x, side) {
    if (inherits(x, c("tbl_df", "data.table"))) {
        x <- x[[1]]
    }
    x[x == ""] <- NA
    x <- as.numeric(x)
    values <- unique(x)
    if (length(values) <= 1L) {
        cat("WARNING: You have no variation in this variable, or all observations are missing in dataset ", side, ".\n", sep = "")
    }

    # Compare each distinct value once, retaining all original row numbers.
    rows <- split(seq_along(x), match(x, values))
    n <- length(values)
    blocks <- max(round(n / 10000), 1L)
    ends <- round(seq(0, n, length.out = blocks + 1L))
    slices <- lapply(seq_len(blocks), function(i) {
        seq_len(ends[i + 1L] - ends[i]) + ends[i]
    })
    list(values = values, rows = rows, slices = slices, nas = which(is.na(x)))
}

numeric_block <- function(block, a, b, cut.a, cut.p) {
    ai <- a$slices[[block$a]]
    bi <- b$slices[[block$b]]
    # calcPWDcpp puts B on rows and A on columns. Missing distances
    # propagate as NA and which() excludes them from both match types.
    distance <- calcPWDcpp(as.matrix(b$values[bi]), as.matrix(a$values[ai]))
    pairs <- function(mask) {
        idx <- which(mask, arr.ind = TRUE)
        cbind(ai[idx[, 2]], bi[idx[, 1]])
    }
    out <- list(matches2 = pairs(distance <= cut.a))
    if (!is.null(cut.p)) {
        out$matches1 <- pairs(distance > cut.a & distance <= cut.p)
    }
    out
}

compare_numeric <- function(matAp, matBp, n.cores, cut.a, cut.p = NULL) {
    a <- numeric_field(matAp, "A")
    b <- numeric_field(matBp, "B")
    grid <- expand.grid(b = seq_along(b$slices), a = seq_along(a$slices))
    blocks <- split(grid, seq_len(nrow(grid)))
    if (is.null(n.cores)) {
        n.cores <- max(1L, detectCores() - 1L, na.rm = TRUE)
    }
    workers <- min(n.cores, length(blocks))
    if (workers > 1L) {
        cl <- makeCluster(workers)
        on.exit(stopCluster(cl))
        results <- parallel::parLapply(cl, blocks, numeric_block, a, b, cut.a, cut.p)
    } else {
        results <- lapply(blocks, numeric_block, a, b, cut.a, cut.p)
    }

    collect <- function(key) {
        idx <- do.call(rbind, lapply(results, "[[", key))
        lapply(seq_len(nrow(idx)), function(i) {
            list(a$rows[[idx[i, 1]]], b$rows[[idx[i, 2]]])
        })
    }
    out <- list(matches2 = collect("matches2"))
    if (!is.null(cut.p)) {
        out$matches1 <- collect("matches1")
    }
    out$nas <- list(a$nas, b$nas)
    class(out) <- c("fastLink", if (is.null(cut.p)) "gammaNUMCK2par" else "gammaNUMCKpar")
    out
}
