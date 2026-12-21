# ============================================================ #
# Tool:         validation
# Description:  uq_validate(): structural and scientific checks on a quantity
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

#' Validate an uncertain quantity
#'
#' Runs structural checks (finite loadings, unique source names, consistent
#' lengths) and scientific checks (a lognormal quantity is positive, estimates
#' lie within their physical bounds). It does not repair anything.
#'
#' @param x A [uq_quantity()].
#' @return A data frame with `check`, `passed`, `detail`. `attr(, "valid")` is
#'   `TRUE` when every check passed.
#' @examples
#' uq_validate(uq_quantity(c(1, 2), u = 0.1, id = "x"))
#' @export
uq_validate <- function(x) {
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  ok <- !is.na(x@estimate)
  L <- x@loadings
  checks <- list(
    list("loadings finite where estimate present", all(is.finite(L[ok, , drop = FALSE])), ""),
    list("independent amplitudes finite where estimate present",
         all(vapply(x@independent, function(a) all(is.finite(a[ok])), logical(1))), ""),
    list("source names unique across shared and element-level",
         !anyDuplicated(c(colnames(L), names(x@independent))), ""),
    list("estimates within physical bounds",
         all(x@estimate[ok] >= x@bounds[1L] & x@estimate[ok] <= x@bounds[2L]),
         sprintf("bounds [%g, %g]", x@bounds[1L], x@bounds[2L])),
    list("lognormal estimates positive", x@distribution != "lognormal" || all(x@estimate[ok] > 0), ""),
    list("standard uncertainty non-negative and finite where estimate present",
         all(is.finite(sqrt(.variance(x))[ok])), ""))
  out <- data.frame(check = vapply(checks, `[[`, "", 1L), passed = vapply(checks, `[[`, TRUE, 2L),
                    detail = vapply(checks, `[[`, "", 3L), stringsAsFactors = FALSE)
  attr(out, "valid") <- all(out$passed)
  out
}
