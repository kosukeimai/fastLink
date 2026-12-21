#' inspectEM
#'
#' Inspect EM objects to analyze successfully and
#' unsuccessfully matched patterns.
#'
#' @usage inspectEM(object, posterior.range, digits)
#' @param object The output from either \code{fastLink} or \code{emlinkMARmov}.
#' @param posterior.range One lower bound or two inclusive bounds in nondecreasing order.
#' Default is c(0.85, 1).
#' @param digits How many digits to include in inspectEM dataframe. Default is 3.
#'
#' @return A list with the selected patterns and model summaries. An empty
#' selection returns zero rows and zero expected matches.
#'
#' @author Ben Fifield <bfifield@princeton.edu>
#' @export
inspectEM <- function(object, posterior.range = c(0.85, 1), digits = 3){

    ## Extract EM object
    if("fastLink.EM" %in% class(object)){
        em <- object
    }else if(length(class(object)) == 1 & "fastLink" %in% class(object)){
        em <- object$EM
    }else if(!("fastLink" %in% class(object))){
        stop("inspectEM() is not compatible with the input object.")
    }

    selection <- posterior_patterns(em, posterior.range)
    em.ins <- selection$patterns
    posterior.range <- selection$range

    ## Clean up outputted object
    inds.gamma <- grep("gamma.[[:digit:]]", colnames(em.ins))
    em.ins[inds.gamma] <- lapply(em.ins[inds.gamma], function(code) {
        c("NM", "PM", "M")[code + 1L]
    })
    em.ins[,(max(inds.gamma)+1):ncol(em.ins)] <- round(em.ins[,(max(inds.gamma)+1):ncol(em.ins)], digits)
    if(is.null(em$varnames)){
        varnames <- paste0("gamma.", 1:max(inds.gamma))
    }else{
        varnames <- em$varnames
    }
    colnames(em.ins)[inds.gamma] <- varnames

    ## ------------------------
    ## Output other information
    ## ------------------------
    ## Number of matches
    num.matches <- sum(em.ins$counts * em.ins$zeta.j)

    ## Gammas
    gammaprob <- em$p.gamma.k.m
    names(gammaprob) <- varnames
    gammaprob <- lapply(gammaprob, function(x){round(x, digits)})
    out <- list(match.patterns = em.ins, matchprob.by.variable = gammaprob,
                num.matches = num.matches, posterior.range = posterior.range,
                nobs.a = em$nobs.a, nobs.b = em$nobs.b, iter.converge = em$iter.converge,
                lambda = em$p.m)
    class(out) <- c("fastLink", "inspectEM")
    
    return(out)
    
}


posterior_patterns <- function(em, posterior.range) {
    if (!is.numeric(posterior.range) || !length(posterior.range) %in% 1:2 ||
        any(!is.finite(posterior.range)) || any(posterior.range < 0 | posterior.range > 1) ||
        is.unsorted(posterior.range)) {
        stop("posterior.range must contain one or two ordered probabilities between 0 and 1.")
    }
    if (length(posterior.range) == 1L) posterior.range <- c(posterior.range, 1)

    p <- as.vector(em$zeta.j)
    rows <- which(p >= posterior.range[1] & p <= posterior.range[2])
    rows <- rows[order(p[rows])]
    patterns <- data.frame(em$patterns.w[rows, , drop = FALSE])
    patterns$zeta.j <- p[rows]
    list(patterns = patterns, range = posterior.range)
}
