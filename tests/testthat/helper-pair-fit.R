pair_fit <- function(p, counts = rep(1, length(p)), n.a = 1) {
    em <- list(zeta.j = p, patterns.w = cbind(gamma.1 = seq_along(p),
               gamma.2 = 0, counts = counts, weights = p))
    structure(list(EM = em, nobs.a = n.a, nobs.b = sum(counts) / n.a,
                   posterior = rep(p, counts)), class = c("fastLink", "confusionTable"))
}
