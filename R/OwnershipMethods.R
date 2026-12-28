#' @title Methods for Manipulating Ownership Matrices
#' @name Ownership-methods
#' @docType methods
#' @aliases ownerToMatrix ownerToVec
#' @author Charles Taragin \email{ctaragin+antitrustr@gmail.com}
#' @examples showMethods(classes="Antitrust") # show all methods defined for the class
#'
#' @param object An instance of the Antitrust class.
#' @param pre Use the state immediately before the selected step (TRUE, the default)
#'   or its outcome (FALSE).
#'
#' @description
#' \code{ownerToMatrix} converts an ownership vector (or factor) to a k x k matrix of
#' 1s and 0s.
#'
#' \code{ownerToVec} converts a k x k  ownership matrix to a length-k
#' vector whose values identify an owner.
#'
#' @return \code{ownerToMatrix()} returns a square matrix. Element
#'   \eqn{(i,j)} is the interest of the owner of product i in product j's
#'   profits (plants take the place of products in general Cournot).
#'   Owner labels give ones for common ownership and zeros elsewhere.
#'   \code{ownerToVec()} returns one numeric owner identifier per product
#'   or plant. For a matrix it selects an owner with an interest of at
#'   least one half, returning zero if none qualifies. For an ownership
#'   vector it calls \code{as.numeric()}. Character bidder IDs such as
#'   \code{"A"} then give \code{NA} with a warning. Use the original
#'   labels for reporting and the matrix for fractional interests.
#' @include CournotClasses.R
#' @keywords methods
NULL


setGeneric (
  name= "ownerToMatrix",
  def=function(object,...){standardGeneric("ownerToMatrix")}
)
setGeneric (
  name= "ownerToVec",
  def=function(object,...){standardGeneric("ownerToVec")}
)

# Invalid IDs can erase a product's own profit weight or create a spurious
# common owner. Check before factorization or conversion to character.
.check_owner_ids <- function(ids) {
    if (!is.null(dim(ids)) ||
        !(is.character(ids) || is.numeric(ids) || is.factor(ids)) ||
        anyNA(ids) || (is.numeric(ids) && any(!is.finite(ids))) ||
        any(!nzchar(trimws(as.character(ids), whitespace = "[\\h\\v]"), keepNA = FALSE))) {
        stop("'ownership' must supply a valid firm identifier for each product or plant. ",
             "Use nonblank labels or finite numbers.")
    }
}

.ownership_matches_ids <- function(owner, ids) {
    is.matrix(owner) && !is.null(ids) && !is.matrix(ids) &&
        all(dim(owner) == length(ids)) && isTRUE(all(owner == outer(ids, ids, "==")))
}

.model_owner_ids <- function(model, pre = TRUE) {
    owner <- if (pre) model@ownerPre else model@ownerPost
    if (!is.matrix(owner)) return(as.character(owner))
    attribute <- if (pre) "antitrust_owner_pre" else "antitrust_owner_post"
    ids <- attr(model, attribute, exact = TRUE)
    if (.ownership_matches_ids(owner, ids)) ids
}


## create ownership matrix
#'@rdname Ownership-methods
#'@export
setMethod(
  f= "ownerToMatrix",
  signature= "Antitrust",
  definition=function(object,pre=TRUE){


    thisOwner <- if (pre) object@ownerPre else object@ownerPost
    # General Cournot uses plants, not markets, as ownership units.
    nprod <- if (is.list(object@labels)) length(object@labels[[1]]) else length(object@labels)
    if (is.matrix(thisOwner)) {
      if (!(is.numeric(thisOwner) || is.logical(thisOwner)) ||
          any(!is.finite(thisOwner)) || any(thisOwner < 0))
        stop("'ownership' matrix entries must be finite nonnegative profit interests")
      if (any(dim(thisOwner) != nprod))
        stop("'ownership' matrix must be ", nprod, " x ", nprod,
             "; got ", nrow(thisOwner), " x ", ncol(thisOwner))
    } else {
      # Logical row/column indices otherwise silently recycle short vectors.
      if (length(thisOwner) != nprod)
        stop("'ownership' must supply one owner per product or plant (expected ",
             nprod, ", got ", length(thisOwner), "). Use named updates in counterfactual() for partial transfers.")
      .check_owner_ids(thisOwner)
      owners <- as.numeric(factor(thisOwner, levels= unique(thisOwner)))
      thisOwner <- matrix(0,ncol=nprod,nrow=nprod)


      for( o in unique(owners)){
        thisOwner [owners == o, owners == o] = 1
      }


    }


    return(thisOwner)

  }
)


## create ownership matrix

## convert ownership matrix to vector
#'@rdname Ownership-methods
#'@export
setMethod(
  f= "ownerToVec",
  signature= "Antitrust",
  definition=function(object,pre=TRUE){


    ## transform ownerPre/ownerPost matrix into an ownership vector

    if(pre) {thisOwner <- object@ownerPre}
    else{         thisOwner <- object@ownerPost}

    if(is.matrix(thisOwner)){

      thisOwner <- unique(thisOwner)
      mode(thisOwner) <- "numeric"
      thisOwner <- (thisOwner>=0.5) * (1: nrow(thisOwner))
      thisOwner <- apply(thisOwner,2,max)

    }


    return(as.numeric(thisOwner))
  }

)
