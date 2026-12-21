#' aggconfusion
#'
#' Aggregate confusion tables from separate runs of fastLink() (UNDER DEVELOPMENT)
#'
#' @usage aggconfusion(object)
#'
#' @param object A list of confusion tables. 
#'
#' @return 'aggconfusion()' returns two tables - one calculating the confusion table, and another
#' calculating a series of additional summary statistics.
#'
#' @author Ted Enamorado <ted.enamorado@gmail.com> and Ben Fifield <benfifield@gmail.com>
#'
#' @export
aggconfusion <- function(object) {
  y <- unlist(object)
  
  D <- sum(y[grep("confusion.table1", names(y))])
  B <- sum(y[grep("confusion.table2", names(y))])
  C <- sum(y[grep("confusion.table3", names(y))])
  A <- sum(y[grep("confusion.table4", names(y))])
  
  confusion_summary(tp = D, fp = B, fn = C, tn = A)
}
