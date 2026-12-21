#' Get confusion table for fastLink objects
#'
#' Estimate classification errors for all pairs scored by fastLink().
#'
#' @usage confusion(object, threshold = .85)
#'
#' @param object A 'fastLink' object or list of fastLink objects. Can only be run if 'return.all = TRUE' in 'fastLink().'
#' @param threshold Declare a match when the model probability is at least this value.
#'
#' @details Each fit contributes all pairs in its two input files before deduplication
#' and name reweighting. A pair with model probability \eqn{p} contributes
#' \eqn{p} expected matches and \eqn{1-p} expected nonmatches. For example,
#' rejecting a pair with probability 0.8 contributes 0.8 false negatives.
#' The table measures the model's threshold rule. Evaluating the final
#' one-to-one assignments against known links is a separate task.
#'
#' For a list, the function sums counts within blocks and excludes cross-block
#' pairs. Supply disjoint sets of pairs. Refit older objects if deduplication
#' removed their original counts. Rates with zero denominators are undefined.
#'
#' @return A list with \code{confusion.table}, a matrix of unrounded expected
#' counts, and \code{addition.info}, summary statistics rounded to two decimal
#' places. Use \code{round(result$confusion.table, 2)} for display.
#'
#' @author Ted Enamorado <ted.enamorado@gmail.com> and Ben Fifield <benfifield@gmail.com>
#'
#' @examples
#' \dontrun{
#'  out <- fastLink(
#'  dfA = dfA, dfB = dfB,
#'  varnames = c("firstname", "middlename", "lastname"),
#'  stringdist.match = c("firstname", "middlename", "lastname"),
#'  partial.match = c("firstname", "lastname"),
#'  return.all = TRUE)
#'
#'  ct <- confusion(out)
#' }
#' 
#' @export
confusion <- function(object, threshold = .85) {

    if (!is.numeric(threshold) || length(threshold) != 1L ||
        !is.finite(threshold) || threshold < 0 || threshold > 1) {
        stop("threshold must be one probability between 0 and 1.")
    }
    if (inherits(object, "confusionTable")) object <- list(object)
    if (!is.list(object) || !length(object) ||
        !all(vapply(object, inherits, logical(1), "confusionTable"))) {
        stop("Every object must be a fastLink fit with return.all = TRUE.")
    }

    cells <- lapply(object, function(fit) {
        counts <- model_counts(fit$EM, fit$nobs.a, fit$nobs.b)
        expected_cells(fit$EM$zeta.j, counts, threshold)
    })
    do.call(confusion_summary, as.list(Reduce("+", cells)))
}

model_counts <- function(em, n.a, n.b) {
    counts <- em$pair.counts
    if (is.null(counts)) counts <- em$patterns.w[, "counts"]
    if (!length(counts) || length(counts) != length(em$zeta.j) ||
        any(!is.finite(counts) | counts < 0) ||
        sum(counts) != as.double(n.a) * n.b) {
        stop("Incomplete model pair counts. Refit with fastLink().")
    }
    counts
}

expected_cells <- function(p, counts, threshold) {
    if (any(!is.finite(p) | p < 0 | p > 1)) {
        stop("Model probabilities must be finite and between 0 and 1.")
    }
    accept <- p >= threshold
    c(tp = sum(counts[accept] * p[accept]),
      fp = sum(counts[accept] * (1 - p[accept])),
      fn = sum(counts[!accept] * p[!accept]),
      tn = sum(counts[!accept] * (1 - p[!accept])))
}

confusion_summary <- function(tp, fp, fn, tn) {
    counts <- rbind(c(tp, fp), c(fn, tn))
    colnames(counts) <- c("'True' Matches", "'True' Non-Matches")
    rownames(counts) <- c("Declared Matches", "Declared Non-Matches")

    n <- tn + fp + fn + tp
    sensitivity <- 100 * tp / (fn + tp)
    precision <- 100 * tp / (fp + tp)
    metrics <- c(
        "Number of Pairs" = n,
        "Sensitivity (%)" = sensitivity,
        "Specificity (%)" = 100 * tn / (tn + fp),
        "Positive Predicted Value (%)" = precision,
        "Negative Predicted Value (%)" = 100 * tn / (tn + fn),
        "False Positive Rate (%)" = 100 * fp / (tn + fp),
        "False Negative Rate (%)" = 100 * fn / (fn + tp),
        "Correctly Classified (%)" = 100 * (tn + tp) / n,
        "F1 Score (%)" = 200 * tp / (2 * tp + fp + fn)
    )

    # Preserve the two-stage rounding used by both public functions.
    list(confusion.table = counts,
         addition.info = cbind(results = round(round(metrics, 4), 2)))
}
