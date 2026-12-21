#' emlinkMARmov
#'
#' Expectation-Maximization algorithm for Record Linkage under the
#' Missing at Random (MAR) assumption.
#'
#' @usage emlinkMARmov(patterns, nobs.a, nobs.b, p.m, iter.max,
#' tol, p.gamma.k.m, p.gamma.k.u, prior.lambda, w.lambda,
#' prior.pi, w.pi, address.field, gender.field, varnames)
#'
#' @param patterns table that holds the counts for each unique agreement
#' pattern. This object is produced by the function: tableCounts.
#' @param nobs.a Number of observations in dataset A
#' @param nobs.b Number of observations in dataset B
#' @param p.m probability of finding a match. Default is 0.1
#' @param iter.max Max number of iterations. Default is 5000
#' @param tol Convergence tolerance. Default is 1e-05
#' @param p.gamma.k.m Initial match probabilities by field, in ascending order of the observed agreement codes.
#' @param p.gamma.k.u Initial nonmatch probabilities by field, in ascending order of the observed agreement codes.
#' @param prior.lambda The prior probability of finding a match, derived from auxiliary data.
#' @param w.lambda How much weight to give the prior on lambda versus the data. Must range between 0 (no weight on prior) and 1 (weight fully on prior)
#' @param prior.pi The prior probability of the address field not matching, conditional on being in the matched set. To be used when the
#' share of movers in the population is known with some certainty.
#' @param w.pi How much weight to give the prior on pi versus the data. Must range between 0 (no weight on prior) and 1 (weight fully on prior)
#' @param address.field Boolean indicators for whether a given field is an address field. Default is NULL (FALSE for all fields).
#' Address fields should be set to TRUE while non-address fields are set to FALSE if provided.
#' @param gender.field Boolean indicators for whether a given field is for gender. If so, exact match is conducted on gender.
#' Default is NULL (FALSE for all fields). The one gender field should be set to TRUE while all other fields are set to FALSE if provided.
#' @param varnames The vector of variable names used for matching. Automatically provided if using \code{fastLink()} wrapper. Used for
#' clean visualization of EM results in summary functions.
#'
#' @return \code{emlinkMARmov} returns a list with the following components:
#' \item{zeta.j}{The posterior match probabilities for each unique pattern.}
#' \item{p.m}{The probability of a pair matching.}
#' \item{p.u}{The probability of a pair not matching.}
#' \item{p.gamma.k.m}{The matching probability for a specific matching field.}
#' \item{p.gamma.k.u}{The non-matching probability for a specific matching field.}
#' \item{agreement.levels}{The observed nonmissing codes for each field, in ascending order.}
#' \item{p.gamma.j.m}{The probability that a pair is in the matched set given a particular agreement pattern.}
#' \item{p.gamma.j.u}{The probability that a pair is in the unmatched set given a particular agreement pattern.}
#' \item{patterns.w}{Counts of the agreement patterns observed, along with the Felligi-Sunter Weights.}
#' \item{iter.converge}{The number of iterations it took the EM algorithm to converge.}
#' \item{nobs.a}{The number of observations in dataset A.}
#' \item{nobs.b}{The number of observations in dataset B.}
#'
#' @author Ted Enamorado <ted.enamorado@gmail.com> and Kosuke Imai
#'
#' @examples
#' \dontrun{
#' ## Calculate gammas
#' g1 <- gammaCKpar(dfA$firstname, dfB$firstname)
#' g2 <- gammaCKpar(dfA$middlename, dfB$middlename)
#' g3 <- gammaCKpar(dfA$lastname, dfB$lastname)
#' g4 <- gammaKpar(dfA$birthyear, dfB$birthyear)
#'
#' ## Run tableCounts
#' tc <- tableCounts(list(g1, g2, g3, g4), nobs.a = nrow(dfA), nobs.b = nrow(dfB))
#'
#' ## Run EM
#' em <- emlinkMARmov(tc, nobs.a = nrow(dfA), nobs.b = nrow(dfB))
#' }
#'
#' @export
#' @importFrom gtools rdirichlet
emlinkMARmov <- function(patterns, nobs.a, nobs.b,
                         p.m = 0.1, iter.max = 5000, tol = 1e-5, p.gamma.k.m = NULL, p.gamma.k.u = NULL,
                         prior.lambda = NULL, w.lambda = NULL, 
                         prior.pi = NULL, w.pi = NULL, address.field = NULL,
                         gender.field = NULL, varnames = NULL) {


    ## EM Algorithm for a Fellegi-Sunter model that accounts for missing data (under MAR)
    ##
    ## Args:
    ##   patterns:
    ##   p.m:
    ##   p.gamma.k.m:
    ##   p.gamma.k.u:
    ##   tol:
    ##
    ## Returns:
    ##   The p.m, p.gamma.k.m, p.gamma.k.u, p.gamma.k.m, p.gamma.k.m, p.gamma.k.m, that
    ##   maximize the observed data log-likelihood of the agreement patterns

    ## Edge case
    if(is.null(nrow(patterns))){
        patterns <- as.data.frame(t(as.matrix(patterns)))
    }
    
    ## Number of fields
    nfeatures <- ncol(patterns) - 1

    ## Patterns:
    gamma.j.k <- as.matrix(patterns[, seq_len(nfeatures), drop = FALSE])

    ## Patterns counts:
    n.j <- as.matrix(patterns[, (nfeatures + 1)]) # Counts

    agreement.levels <- fittedAgreementLevels(gamma.j.k)

    ## Starting values if not provided by the user
    ## mu, psi
    if(!is.null(prior.lambda)){
        if(is.null(w.lambda)){
            stop("If providing a prior for lambda, please specify the weight using `w.lambda`.")
        }
        if(w.lambda < 0 | w.lambda > 1){
            stop("w.lambda must be between 0 and 1.")
        }
        if(w.lambda == 1){
            w.lambda <- 1 - 1e-05
        }
        c.lambda <- w.lambda / (1 - w.lambda)

        ## Optimal hyperparameters for lambda
        mu <- prior.lambda * c.lambda * nobs.a * nobs.b + 1
        psi <- (1 - prior.lambda) * mu / prior.lambda
        
        if(w.lambda == 0){
            psi <- 1
            mu <- 1
        }
    }else{
        psi <- 1
        mu <- 1
    }

    ## alpha0, alpha1
    if(!is.null(prior.pi)){
        if(is.null(prior.lambda)){
            stop("If providing a prior on pi, you must specify a prior for lambda as well.") 
        }
        if(is.null(w.pi)){
            stop("If providing a prior for pi, please specify the weight using `w.pi`.")
        }
        if(w.pi < 0 | w.pi > 1){
            stop("w.pi must be between 0 and 1.")
        }
        if(w.pi == 1){
            w.pi <- 1 - 1e-05
        }
        c.pi <- w.pi / (1 - w.pi)
        exp.match <- prior.lambda * nobs.a * nobs.b

        ## Optimal hyperparameters for pi
        alpha0 <- c.pi * prior.pi * exp.match + 1
        alpha1 <- alpha0 * (1 - prior.pi) / prior.pi

        if(w.pi == 0){
            alpha0 <- 1
            alpha1 <- 1
        }
    }else{
        alpha0 <- 1
        alpha1 <- 1
        address.field <- rep(FALSE, nfeatures)
    }

    ## Gender match
    if(!is.null(gender.field) & sum(gender.field) == 0){
        gender.field <- NULL
    }
    if(!is.null(gender.field)){
        if(is.null(prior.lambda)){
            stop("If exact-matching on gender, you must specify a prior for lambda.") 
        }
        prior.gen <- 1 - 1e-05
        w.gen <- 1 - 1e-05
        c.gen <- w.gen / (1 - w.gen)
        exp.match <- prior.lambda * nobs.a * nobs.b

        ## Optimal hyperparameters for pi.gender
        alpha1g <- c.gen * prior.gen * exp.match + 1
        alpha0g <- alpha1g * (1 - prior.gen) / (prior.gen)
        
    }else{
        alpha1g <- 1
        alpha0g <- 1
        gender.field <- rep(FALSE, nfeatures)
    }

    p.u <- 1 - p.m
    if (is.null(p.gamma.k.m)) p.gamma.k.m <- initialAgreementProbabilities(agreement.levels)
    if (is.null(p.gamma.k.u)) p.gamma.k.u <- initialAgreementProbabilities(agreement.levels, TRUE)
    index <- agreementIndex(gamma.j.k, agreement.levels, p.gamma.k.m, p.gamma.k.u)

    delta <- 1
    count <- 1
    warn.once <- 1

    ## The EM Algorithm presented in the paper starts here:
    while (abs(delta) >= tol) {

        if((count %% 100) == 0) {
            cat("Iteration number", count, "\n")
            cat("Maximum difference in log-likelihood =", round(delta, 4), "\n")
        }

        ## Old parameters
        p.old <- c(p.m, p.u, unlist(p.gamma.k.m), unlist(p.gamma.k.u))

        zeta.j <- scorePatterns(index, p.m, p.gamma.k.m, p.gamma.k.u)$posterior

        ## --------
        ## M-step :
        ## --------
        num.prod <- n.j * zeta.j
        l.p.m <- log(sum(num.prod) + mu - 1) - log(psi - mu + sum(n.j))
        p.m <- exp(l.p.m)
        p.u <- 1 - p.m

        nonmatches <- n.j - num.prod
        for (i in 1:nfeatures) {
            codes <- agreement.levels[[i]]
            observed <- !is.na(index[[i]])
            prior <- address.field[i] * (c(alpha0, rep(alpha1, length(codes) - 1)) - 1) +
                gender.field[i] * (c(rep(alpha0g, length(codes) - 1), alpha1g) - 1)
            total.m <- sum(num.prod[observed]) + sum(prior)
            total.u <- sum(nonmatches[observed])
            for (l in seq_along(codes)) {
                rows <- observed & index[[i]] == l
                p.gamma.k.m[[i]][l] <- (sum(num.prod[rows]) + prior[l]) / total.m
                p.gamma.k.u[[i]][l] <- sum(nonmatches[rows]) / total.u
            }
        }

        for (i in 1:nfeatures) {
            p.gamma.k.m[[i]] <- sort(p.gamma.k.m[[i]], decreasing = FALSE)
            p.gamma.k.u[[i]] <- sort(p.gamma.k.u[[i]], decreasing = TRUE)
        }

        ## Updated parameters:
        p.new <- c(p.m, p.u, unlist(p.gamma.k.m), unlist(p.gamma.k.u))
		
		if(p.m < 1e-13 & warn.once == 1) {
			warning("The overall probability of finding a match is too small. Increasing the amount of overlap between the datasets might help, see e.g., clusterMatch()")
			warn.once <- 0
		}
		
        ## Max difference between the updated and old parameters:
        delta <- max(abs(p.new - p.old))
        count <- count + 1

        if(count > iter.max) {
            warning("The EM algorithm has run for the specified number of iterations but has not converged yet.")
            break
        }
    }

    if (is.null(varnames)) varnames <- paste0("gamma.", seq_len(nfeatures))
    model <- list(p.m = p.m, p.gamma.k.m = p.gamma.k.m, p.gamma.k.u = p.gamma.k.u,
                  agreement.levels = agreement.levels, iter.converge = count,
                  varnames = varnames)
    # The last M-step changed the parameters after the last posterior calculation.
    scoredEM(patterns, index, model, nobs.a, nobs.b)
}

fittedFields <- function(fields, model) {
    fitted <- model$varnames
    # tableCounts supplies positional labels when the original names are unavailable.
    if (is.null(fitted) || identical(fitted, paste0("gamma.", seq_along(fitted)))) {
        return(fields)
    }
    if (anyDuplicated(fields) || anyDuplicated(fitted) || !setequal(fields, fitted)) {
        stop("Use the same comparison fields as the fitted model.")
    }
    fitted
}

fittedAgreementLevels <- function(patterns, legacy = FALSE) {
    lapply(seq_len(ncol(patterns)), function(i) {
        values <- patterns[, i]
        codes <- unique(values[!is.na(values)])
        if (!length(codes)) stop("No observed agreement levels for field ", i, ".")
        # Older fits assigned sorted probabilities in first-seen order.
        if (legacy && is.unsorted(codes)) {
            stop("Ambiguous agreement order for field ", i, ". Refit the model.")
        }
        sort(codes)
    })
}

initialAgreementProbabilities <- function(levels, decreasing = FALSE) {
    lapply(levels, function(codes) {
        alpha <- seq(1, by = 50, length.out = length(codes))
        sort(rdirichlet(1, alpha), decreasing = decreasing)
    })
}

agreementIndex <- function(patterns, levels, m, u) {
    n <- ncol(patterns)
    if (length(levels) != n || length(m) != n || length(u) != n) {
        stop("Expected fitted probabilities for each comparison field.")
    }
    lapply(seq_len(n), function(i) {
        codes <- levels[[i]]
        if (length(codes) != length(m[[i]]) || length(codes) != length(u[[i]]) ||
            is.unsorted(codes, strictly = TRUE)) {
            stop("Invalid agreement levels for field ", i, ". Refit the model.")
        }
        values <- patterns[, i]
        index <- match(values, codes)
        unseen <- !is.na(values) & is.na(index)
        if (any(unseen)) {
            stop("Agreement level ", values[which(unseen)[1]], " in field ", i,
                 " was not observed during training.")
        }
        index
    })
}

patternLogProbability <- function(index, probabilities) {
    # Missing comparisons contribute a factor of one.
    log.p <- numeric(length(index[[1]]))
    for (i in seq_along(index)) {
        field <- log(probabilities[[i]])[index[[i]]]
        field[is.na(index[[i]])] <- 0
        log.p <- log.p + field
    }
    as.matrix(log.p)
}

scorePatterns <- function(index, prior, m, u) {
    log.m <- patternLogProbability(index, m)
    log.u <- patternLogProbability(index, u)
    weights <- log.m - log.u
    list(posterior = stats::plogis(stats::qlogis(prior) + weights),
         weights = weights, log.m = log.m, log.u = log.u)
}

scoredEM <- function(patterns, index, model, nobs.a, nobs.b) {
    scores <- scorePatterns(index, model$p.m, model$p.gamma.k.m, model$p.gamma.k.u)
    normalize <- function(x) {
        if (all(x == -Inf)) return(exp(x))
        p <- exp(x - max(x))
        p / sum(p)
    }
    m <- normalize(scores$log.m)
    u <- normalize(scores$log.u)
    weights <- scores$weights
    weights[weights == Inf] <- 150
    weights[weights == -Inf] <- -150
    data.w <- cbind(patterns, weights, m, u)
    colnames(data.w)[ncol(data.w) - (3:0)] <- c("counts", "weights", "p.gamma.j.m", "p.gamma.j.u")
    output <- list(zeta.j = scores$posterior, p.m = model$p.m, p.u = 1 - model$p.m,
                   p.gamma.k.m = model$p.gamma.k.m, p.gamma.k.u = model$p.gamma.k.u,
                   p.gamma.j.m = m, p.gamma.j.u = u, patterns.w = data.w,
                   iter.converge = model$iter.converge, nobs.a = nobs.a, nobs.b = nobs.b,
                   varnames = model$varnames, agreement.levels = model$agreement.levels)
    class(output) <- c("fastLink", "fastLink.EM")
    output
}

#' emlinkRS
#'
#' Calculates Felligi-Sunter weights and posterior zeta probabilities
#' for matching patterns observed in a larger population that are
#' not present in a sub-sample used to estimate the EM.
#'
#' @usage emlinkRS(patterns.out, em.out, nobs.a, nobs.b)
#'
#' @param patterns.out The output from `tableCounts()` or `emlinkMARmov()` (run on full dataset),
#' containing all observed matching patterns in the full sample and the number of times that pattern
#' is observed.
#' @param em.out The output from `emlinkMARmov()`, an EM object estimated
#' on a smaller random sample to apply to counts from a larger sample. Each nonmissing
#' agreement code in the new data must have been observed for that field during training.
#' Use the training field order for positional tables. Refit older models if their
#' saved training patterns first encountered the codes out of order.
#' @param nobs.a Total number of observations in dataset A
#' @param nobs.b Total number of observations in dataset B
#'
#' @return \code{emlinkMARmov} returns a list with the following components:
#' \item{zeta.j}{The posterior match probabilities for each unique pattern.}
#' \item{p.m}{The posterior probability of a pair matching.}
#' \item{p.u}{The posterior probability of a pair not matching.}
#' \item{p.gamma.k.m}{The posterior of the matching probability for a specific matching field.}
#' \item{p.gamma.k.u}{The posterior of the non-matching probability for a specific matching field.}
#' \item{agreement.levels}{The observed nonmissing codes for each field, in ascending order.}
#' \item{p.gamma.j.m}{The posterior probability that a pair is in the matched set given a particular agreement pattern.}
#' \item{p.gamma.j.u}{The posterior probability that a pair is in the unmatched set given a particular agreement pattern.}
#' \item{patterns.w}{Counts of the agreement patterns observed, along with the Felligi-Sunter Weights.}
#' \item{iter.converge}{The number of iterations it took the EM algorithm to converge.}
#' \item{nobs.a}{The number of observations in dataset A.}
#' \item{nobs.b}{The number of observations in dataset B.}
#'
#' @author Ted Enamorado <ted.enamorado@gmail.com> and Ben Fifield <benfifield@gmail.com>
#'
#' @examples
#' \dontrun{
#' ## -------------
#' ## Run on subset
#' ## -------------
#' dfA.s <- dfA[sample(1:nrow(dfA), 50),]; dfB.s <- dfB[sample(1:nrow(dfB), 50),]
#' 
#' ## Calculate gammas
#' g1 <- gammaCKpar(dfA.s$firstname, dfB.s$firstname)
#' g2 <- gammaCKpar(dfA.s$middlename, dfB.s$middlename)
#' g3 <- gammaCKpar(dfA.s$lastname, dfB.s$lastname)
#' g4 <- gammaKpar(dfA.s$birthyear, dfB.s$birthyear)
#'
#' ## Run tableCounts
#' tc <- tableCounts(list(g1, g2, g3, g4), nobs.a = nrow(dfA.s), nobs.b = nrow(dfB.s))
#'
#' ## Run EM
#' em <- emlinkMAR(tc, nobs.a = nrow(dfA.s), nobs.b = nrow(dfB.s))
#'
#' ## ------------------
#' ## Apply to full data
#' ## ------------------
#'
#' ## Calculate gammas
#' g1 <- gammaCKpar(dfA$firstname, dfB$firstname)
#' g2 <- gammaCKpar(dfA$middlename, dfB$middlename)
#' g3 <- gammaCKpar(dfA$lastname, dfB$lastname)
#' g4 <- gammaKpar(dfA$birthyear, dfB$birthyear)
#'
#' ## Run tableCounts
#' tc <- tableCounts(list(g1, g2, g3, g4), nobs.a = nrow(dfA), nobs.b = nrow(dfB))
#'
#' em.full <- emlinkRS(tc, em, nrow(dfA), nrow(dfB))
#' }
#'
#' @export
emlinkRS <- function(patterns.out, em.out, nobs.a, nobs.b){
    if (!inherits(em.out, "fastLink.EM") || isTRUE(em.out$loglinear)) {
        stop("Scoring new data requires an emlinkMARmov fit (cond.indep = TRUE).")
    }
    if (inherits(patterns.out, "fastLink.EM")) {
        data <- patterns.out$patterns.w
        fields <- patterns.out$varnames
        if (is.null(fields)) {
            columns <- grep("^gamma[.][0-9]+$", colnames(data))
        } else {
            columns <- match(fittedFields(fields, em.out), fields)
        }
        patterns.out <- data[, c(columns, match("counts", colnames(data))), drop = FALSE]
        colnames(patterns.out) <- c(paste0("gamma.", seq_along(columns)), "counts")
    } else if (!inherits(patterns.out, "tableCounts")) {
        stop("Your `patterns.out` object is not a valid tableCounts or emlinkMARmov object.")
    }

    ## Edge case
    if(is.null(nrow(patterns.out))){
        patterns.out <- as.data.frame(t(as.matrix(patterns.out)))
    }
    nfeatures <- ncol(patterns.out) - 1
    gamma.j.k <- as.matrix(patterns.out[, seq_len(nfeatures), drop = FALSE])

    if (is.null(em.out$agreement.levels)) {
        if (length(em.out$p.gamma.k.m) != nfeatures) {
            stop("Expected fitted probabilities for each comparison field.")
        }
        training <- em.out$patterns.w[, seq_len(nfeatures), drop = FALSE]
        em.out$agreement.levels <- fittedAgreementLevels(training, legacy = TRUE)
    }
    index <- agreementIndex(gamma.j.k, em.out$agreement.levels,
                            em.out$p.gamma.k.m, em.out$p.gamma.k.u)
    scoredEM(patterns.out, index, em.out, nobs.a, nobs.b)
}
