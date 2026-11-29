# Use the existing terminology registry for the current page's heading label.
# Definitions remain in localized QMD. Other languages belong in their own pages.
glossary_terms <- yaml::read_yaml("../../../config/terminology.yml")$terms

glossary_labels <- function(key) {
  term <- glossary_terms[[key]]
  if (is.null(term)) stop("Unknown glossary terminology key: ", key)
  language_tag <- switch(
    glossary_locale,
    en = "en",
    de = "de-CH",
    sq = "sq",
    stop("Unsupported glossary locale")
  )
  marker <- if (identical(glossary_locale, "sq") &&
                identical(term$review_status, "needs_expert_review")) {
    '<sup aria-label="Termi shqip pret rishikim gjuhësor e lëndor">†</sup>'
  } else ""
  paste0(
    '<span class="glossary-term" data-term-key="', key, '" lang="',
    language_tag, '">', htmltools::htmlEscape(term[[glossary_locale]]), marker,
    '</span>'
  )
}
