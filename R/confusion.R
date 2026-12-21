#' Get confusion table for fastLink objects
#'
#' Calculate confusion table after running fastLink().
#'
#' @usage confusion(object, threshold)
#'
#' @param object A 'fastLink' object or list of fastLink objects. Can only be run if 'return.all = TRUE' in 'fastLink().'
#' @param threshold The matching threshold above which a pair is a true match. Default is .85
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
#'  partial.match = c("firstname", "lastname", "streetname"),
#'  return.all = TRUE)
#'
#'  ct <- confusion(out)
#' }
#' 
#' @export
confusion <- function(object, threshold = .85) {

    ## Check classes
    if(inherits(object, "list")){
        classcheck_list <- unlist(lapply(object, function(x){inherits(x, "confusionTable")}))
        if(sum(classcheck_list) < length(classcheck_list)){
            stop("You can only run 'confusion()' if every fastLink object was run with 'return.all = TRUE' in 'fastLink()'.")
        }
    }else if(!inherits(object, "confusionTable")){
        stop("You can only run 'confusion()' if 'return.all = TRUE' in 'fastLink()'.")
    }

    ## Format things
    if(inherits(object, "list")){
        nobs.a <- sum(unlist(lapply(object, "[[", "nobs.a")))
        nobs.b <- sum(unlist(lapply(object, "[[", "nobs.b")))
        posterior <- unlist(lapply(object, "[[", "posterior"))
    }else{
        nobs.a <- object$nobs.a
        nobs.b <- object$nobs.b
        posterior <- object$posterior
    }

    ## TM
    D <- sum(posterior * ifelse(posterior >= threshold, 1, 0))
    ## FP
    B <- sum(ifelse(posterior >= threshold, 1, 0)) - D
    ## TNM
    A.1 <- sum((1 - posterior) * ifelse(posterior < threshold, 1, 0))
    A <- A.1 + (min(nobs.a, nobs.b) - D - B - A.1) * (1 - 0.001)
    ## FN
    C <- (min(nobs.a, nobs.b) - D - B) - A

    confusion_summary(tp = D, fp = B, fn = C, tn = A)
}

confusion_summary <- function(tp, fp, fn, tn) {
    counts <- rbind(c(tp, fp), c(fn, tn))
    colnames(counts) <- c("'True' Matches", "'True' Non-Matches")
    rownames(counts) <- c("Declared Matches", "Declared Non-Matches")

    n <- tn + fp + fn + tp
    sensitivity <- 100 * tp / (fn + tp)
    precision <- 100 * tp / (fp + tp)
    metrics <- c(
        "Max Number of Obs to be Matched" = n,
        "Sensitivity (%)" = sensitivity,
        "Specificity (%)" = 100 * tn / (tn + fp),
        "Positive Predicted Value (%)" = precision,
        "Negative Predicted Value (%)" = 100 * tn / (tn + fn),
        "False Positive Rate (%)" = 100 * fp / (tn + fp),
        "False Negative Rate (%)" = 100 * fn / (fn + tp),
        "Correctly Classified (%)" = 100 * (tn + tp) / n,
        "F1 Score (%)" = 2 * precision * sensitivity / (precision + sensitivity)
    )

    # Preserve the two-stage rounding used by both public functions.
    list(confusion.table = counts,
         addition.info = cbind(results = round(round(metrics, 4), 2)))
}
