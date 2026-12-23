#' aggconfusion
#'
#' Aggregate confusion tables from separate runs of fastLink() (UNDER DEVELOPMENT)
#'
#' @usage aggconfusion(object)
#'
#' @param object A non-empty list of results from \code{confusion()}. Each
#' result must contain a numeric 2 x 2 matrix named \code{confusion.table}.
#'
#' @return A list with \code{confusion.table}, a matrix of unrounded expected
#' counts, and \code{addition.info}, summary statistics rounded to two decimal
#' places. Use \code{round(result$confusion.table, 2)} for display.
#'
#' @author Ted Enamorado <ted.enamorado@gmail.com> and Ben Fifield <benfifield@gmail.com>
#'
#' @export
aggconfusion <- function(object) {
  if (!is.list(object) || !length(object)) {
    stop("object must be a non-empty list of confusion results.")
  }
  tables <- lapply(object, function(block) {
    counts <- if (is.list(block)) block[["confusion.table"]]
    if (!is.numeric(counts) || !identical(dim(counts), c(2L, 2L))) {
      stop("Each confusion.table must be a numeric 2 x 2 matrix.")
    }
    counts
  })
  total <- Reduce("+", tables, init = matrix(0, 2, 2))
  D <- total[1, 1]
  B <- total[1, 2]
  C <- total[2, 1]
  A <- total[2, 2]
  
  confusion_summary(tp = D, fp = B, fn = C, tn = A)
}
