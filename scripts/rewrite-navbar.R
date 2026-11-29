#!/usr/bin/env Rscript

# Quarto supports one project-wide website navbar. This post-render step
# localizes one invariant global navbar and adds same-page language links.
# Brand, menu order and destinations stay consistent throughout the site.

if (!requireNamespace("xml2", quietly = TRUE)) {
  stop(
    "Navbar post-render step requires the R package 'xml2'. ",
    "Install it before rendering Ratiomera.",
    call. = FALSE
  )
}
if (!requireNamespace("yaml", quietly = TRUE)) {
  stop("Navbar localization requires the R package 'yaml'.", call. = FALSE)
}

project_dir <- Sys.getenv("QUARTO_PROJECT_DIR", unset = getwd())
output_list <- Sys.getenv("QUARTO_PROJECT_OUTPUT_FILES", unset = "")

if (!nzchar(output_list)) {
  quit(save = "no", status = 0)
}

# These two project styles are shared by every full HTML page. Quarto
# fingerprints its Bootstrap output, but emits stable URLs for our CSS.
style_files <- c("site.css", "dark-mode.css")
style_versions <- setNames(vapply(style_files, function(name) {
  substr(digest::digest(file = file.path(project_dir, "styles", name), algo = "sha256"), 1, 16)
}, character(1)), style_files)

version_style_links <- function(html, file) {
  end <- regexpr("</head>", html, fixed = TRUE)[[1]]
  if (end < 1L) stop("Missing head in ", file)
  head <- substr(html, 1L, end - 1L)
  for (name in style_files) {
    pattern <- paste0('(<link rel="stylesheet" href="(?:\\.\\.?/)*styles/',
                      sub(".", "[.]", name, fixed = TRUE), ')(?:\\?v=[0-9a-f]+)?(">)')
    matches <- gregexpr(pattern, head, perl = TRUE)[[1]]
    if (length(matches) != 1L || matches[[1]] < 0L)
      stop("Expected one project stylesheet link for ", name, " in ", file)
    head <- sub(pattern, paste0("\\1?v=", style_versions[[name]], "\\2"), head, perl = TRUE)
  }
  paste0(head, substr(html, end, nchar(html)))
}

public_variables_path <- file.path(project_dir, "_variables.yml")
if (!file.exists(public_variables_path)) stop("Missing public variables: ", public_variables_path, call. = FALSE)

public_variables <- yaml::read_yaml(public_variables_path)
linkedin_url <- trimws(as.character(public_variables$social$linkedin))
if (length(linkedin_url) != 1L ||
    !identical(linkedin_url, "https://www.linkedin.com/company/ratiomera/")) {
  stop("_variables.yml must define the canonical Ratiomera LinkedIn URL.", call. = FALSE)
}

xml_escape <- function(value, attribute = FALSE) {
  escaped <- gsub("&", "&amp;", as.character(value), fixed = TRUE)
  escaped <- gsub("<", "&lt;", escaped, fixed = TRUE)
  escaped <- gsub(">", "&gt;", escaped, fixed = TRUE)
  if (attribute) {
    escaped <- gsub('"', "&quot;", escaped, fixed = TRUE)
    escaped <- gsub("'", "&apos;", escaped, fixed = TRUE)
  }
  escaped
}

output_files <- strsplit(output_list, "\n", fixed = TRUE)[[1]]
output_files <- output_files[nzchar(output_files) & grepl("\\.html$", output_files)]
output_files <- vapply(
  output_files,
  function(path) {
    if (grepl("^/", path)) path else file.path(project_dir, path)
  },
  character(1)
)

paths <- list(
  root = list(
    home = c(
      en = "en/home-ratiomera-en.html",
      de = "de/home-ratiomera-de.html",
      sq = "sq/home-ratiomera-sq.html"
    ),
    about = c(
      en = "en/pages/about-ratiomera-en.html",
      de = "de/pages/about-ratiomera-de.html",
      sq = "sq/pages/about-ratiomera-sq.html"
    ),
    contact = c(
      en = "en/pages/contact-ratiomera-en.html",
      de = "de/pages/contact-ratiomera-de.html",
      sq = "sq/pages/contact-ratiomera-sq.html"
    ),
    support = c(
      en = "en/pages/support-ratiomera-en.html",
      de = "de/pages/support-ratiomera-de.html",
      sq = "sq/pages/support-ratiomera-sq.html"
    ),
    updates = c(
      en = "en/pages/updates-ratiomera-en.html",
      de = "de/pages/updates-ratiomera-de.html",
      sq = "sq/pages/updates-ratiomera-sq.html"
    ),
    legal = c(
      en = "en/pages/legal-ratiomera-en.html",
      de = "de/pages/legal-ratiomera-de.html",
      sq = "sq/pages/legal-ratiomera-sq.html"
    )
  ),
  statistics = list(
    home = c(
      en = "ratiomera-statistics/en/home-statistics-en.html",
      de = "ratiomera-statistics/de/home-statistics-de.html",
      sq = "ratiomera-statistics/sq/home-statistics-sq.html"
    ),
    course = c(
      en = "ratiomera-statistics/en/intro-stats/overview-intro-stats-en.html",
      de = "ratiomera-statistics/de/intro-stats/overview-intro-stats-de.html",
      sq = "ratiomera-statistics/sq/intro-stats/overview-intro-stats-sq.html"
    ),
    downloads = c(
      en = "ratiomera-statistics/en/downloads/overview-downloads-en.html",
      de = "ratiomera-statistics/de/downloads/overview-downloads-de.html",
      sq = "ratiomera-statistics/sq/downloads/overview-downloads-sq.html"
    )
  ),
  mathematics = list(
    home = c(
      en = "ratiomera-mathematics/en/home-mathematics-en.html",
      de = "ratiomera-mathematics/de/home-mathematics-de.html",
      sq = "ratiomera-mathematics/sq/home-mathematics-sq.html"
    )
  )
)

labels <- list(
  en = c(
    about = "About", statistics = "Statistics", mathematics = "Mathematics",
    contact = "Contact", support = "Support", updates = "Updates", ratiomera = "Ratiomera",
    course = "Introduction to Statistics", downloads = "Downloads",
    home = "home", primary_nav = "Primary navigation",
    learning_nav = "Learning resources", project_nav = "About the project",
    page_tools = "Page tools", course_nav = "Learning-sequence navigation",
    breadcrumb = "Breadcrumb", toggle_nav = "Toggle navigation",
    toggle_sidebar = "Toggle learning-sequence navigation", legal = "Legal Notice",
    language_nav = "Language selection", dark_mode = "Dark mode",
    mode_dark = "Switch to dark mode", mode_light = "Switch to light mode",
    linkedin_aria = "Ratiomera on LinkedIn, opens in a new tab",
    copyright = "© 2025–2026 Ratiomera. Free education in mathematics and statistics."
  ),
  de = c(
    about = "Über uns", statistics = "Statistik", mathematics = "Mathematik",
    contact = "Kontakt", support = "Unterstützen", updates = "Aktuelles", ratiomera = "Ratiomera",
    course = "Einführung in die Statistik", downloads = "Downloads",
    home = "Startseite", primary_nav = "Hauptnavigation",
    learning_nav = "Lernangebote", project_nav = "Über das Projekt",
    page_tools = "Seitenwerkzeuge", course_nav = "Navigation der Lernsequenz",
    breadcrumb = "Pfadnavigation", toggle_nav = "Navigation ein- oder ausblenden",
    toggle_sidebar = "Navigation der Lernsequenz ein- oder ausblenden", legal = "Impressum",
    language_nav = "Sprachauswahl", dark_mode = "Dunkelmodus",
    mode_dark = "Dunkelmodus einschalten", mode_light = "Hellen Modus einschalten",
    linkedin_aria = "Ratiomera auf LinkedIn, öffnet sich in einem neuen Tab",
    copyright = "© 2025–2026 Ratiomera. Freie Bildung in Mathematik und Statistik."
  ),
  sq = c(
    about = "Rreth Nesh", statistics = "Statistikë", mathematics = "Matematikë",
    contact = "Kontakt", support = "Mbështetje", updates = "Të rejat", ratiomera = "Ratiomera",
    course = "Hyrje në Statistikë", downloads = "Shkarkime",
    home = "faqja kryesore", primary_nav = "Navigimi kryesor",
    learning_nav = "Materialet mësimore", project_nav = "Rreth projektit",
    page_tools = "Mjetet e faqes", course_nav = "Navigimi i renditjes mësimore",
    breadcrumb = "Gjurmë navigimi", toggle_nav = "Hap ose mbyll navigimin",
    toggle_sidebar = "Hap ose mbyll navigimin e renditjes mësimore", legal = "Njoftimi ligjor",
    language_nav = "Zgjedhja e gjuhës", dark_mode = "Pamja e errët",
    mode_dark = "Kalo në pamjen e errët", mode_light = "Kalo në pamjen e çelët",
    linkedin_aria = "Ratiomera në LinkedIn, hapet në një skedë të re",
    copyright = "© 2025–2026 Ratiomera. Arsim i lirë në matematikë dhe statistikë."
  )
)

missing_node <- function(node) inherits(node, "xml_missing")

required_node <- function(parent, xpath, description) {
  node <- xml2::xml_find_first(parent, xpath)
  if (missing_node(node)) stop("Missing ", description, call. = FALSE)
  node
}

nav_links <- function(header) {
  xml2::xml_find_all(
    header,
    ".//a[contains(concat(' ', normalize-space(@class), ' '), ' nav-link ')]"
  )
}

link_by_suffix <- function(header, suffix, description) {
  candidates <- nav_links(header)
  hrefs <- xml2::xml_attr(candidates, "href")
  hits <- candidates[!is.na(hrefs) & grepl(suffix, hrefs, fixed = TRUE)]
  if (length(hits) != 1L) {
    stop("Expected one ", description, " link; found ", length(hits), call. = FALSE)
  }
  hits[[1]]
}

set_label <- function(link, value) {
  text_node <- xml2::xml_find_first(
    link,
    ".//span[contains(concat(' ', normalize-space(@class), ' '), ' menu-text ')]"
  )
  if (missing_node(text_node)) {
    xml2::xml_set_text(link, value)
  } else {
    xml2::xml_set_text(text_node, value)
  }
}

remove_nav_item <- function(link) {
  item <- xml2::xml_find_first(
    link,
    "ancestor::li[contains(concat(' ', normalize-space(@class), ' '), ' nav-item ')][1]"
  )
  if (missing_node(item)) stop("Navbar link has no nav-item parent", call. = FALSE)
  xml2::xml_remove(item)
}

class_tokens <- function(node) {
  value <- xml2::xml_attr(node, "class")
  if (is.na(value) || !nzchar(trimws(value))) character() else strsplit(trimws(value), "\\s+")[[1]]
}

remove_class <- function(node, value) {
  xml2::xml_set_attr(node, "class", paste(setdiff(class_tokens(node), value), collapse = " "))
}

add_class <- function(node, value) {
  xml2::xml_set_attr(node, "class", paste(unique(c(class_tokens(node), value)), collapse = " "))
}

clear_current <- function(link) {
  remove_class(link, "active")
  xml2::xml_attr(link, "aria-current") <- NULL
}

preferred_home <- function(section, language) {
  homes <- paths[[section]]$home
  if (language %in% names(homes)) unname(homes[[language]]) else unname(homes[["en"]])
}

preferred_course <- function(language) {
  courses <- paths$statistics$course
  if (language %in% names(courses)) unname(courses[[language]]) else unname(courses[["en"]])
}

preferred_path <- function(localized_paths, language) {
  if (language %in% names(localized_paths)) {
    unname(localized_paths[[language]])
  } else {
    unname(localized_paths[["en"]])
  }
}

localized_output_path <- function(relative_file, target_language) {
  path <- sub("^docs/", "", relative_file)

  # Mathematics is information on About, not a separate navigation entry.
  # Retired-route language controls also lead directly to the live project
  # counterpart rather than exposing another obsolete Mathematics page.
  retired_math <- regexec(
    "^ratiomera-mathematics/(?:en|de|sq)/(?:home-mathematics-(?:en|de|sq)|pages/(about|contact|support)-mathematics-(?:en|de|sq))[.]html$",
    path, perl = TRUE
  )
  retired_parts <- regmatches(path, retired_math)[[1]]
  if (length(retired_parts)) {
    purpose <- if (length(retired_parts) >= 2L && nzchar(retired_parts[[2]])) retired_parts[[2]] else "about"
    return(paste0(
      preferred_path(paths$root[[purpose]], target_language),
      if (identical(purpose, "about")) "#mathematics" else ""
    ))
  }

  fixed_routes <- c(
    "index.html" = preferred_home("root", target_language),
    "en/index.html" = preferred_home("root", target_language),
    "about.html" = preferred_path(paths$root$about, target_language),
    "contact.html" = preferred_path(paths$root$contact, target_language),
    "support.html" = preferred_path(paths$root$support, target_language),
    "legal.html" = preferred_path(paths$root$legal, target_language),
    "ratiomera-statistics/index.html" = preferred_home("statistics", target_language),
    "ratiomera-mathematics/index.html" = paste0(preferred_path(paths$root$about, target_language), "#mathematics")
  )
  if (path %in% names(fixed_routes)) return(unname(fixed_routes[[path]]))

  path <- sub(
    "(^|/)(en|de|sq)/",
    paste0("\\1", target_language, "/"),
    path,
    perl = TRUE
  )
  sub(
    "-(en|de|sq)(\\.html)$",
    paste0("-", target_language, "\\2"),
    path,
    perl = TRUE
  )
}

sidebar_topic_title_cache <- new.env(parent = emptyenv())

# Sidebar wording can be concise without losing the canonical chapter title.
# Read that title from the existing localized page metadata, not a second
# translation dictionary. Only the sidebar subtree is serialized afterward.
with_sidebar_topic_titles <- function(html, document, output_file) {
  sidebar <- xml2::xml_find_first(document, "//*[@id='quarto-sidebar']")
  if (missing_node(sidebar)) return(html)
  links <- xml2::xml_find_all(sidebar, ".//a[@href]")
  changed <- 0L
  for (link in links) {
    href <- xml2::xml_attr(link, "href")
    matched <- regexec(
      "(?:^|/)(ratiomera-statistics/(?:en|de|sq)/intro-stats/t0[1-8]_[a-z0-9_-]+)[.]html(?:[?#].*)?$",
      href, perl = TRUE
    )
    parts <- regmatches(href, matched)[[1]]
    if (length(parts) != 2L) next
    source_relative <- paste0(parts[[2]], ".qmd")
    if (!exists(source_relative, envir = sidebar_topic_title_cache, inherits = FALSE)) {
      source_path <- file.path(project_dir, source_relative)
      if (!file.exists(source_path)) stop("Missing canonical sidebar chapter source: ", source_relative, call. = FALSE)
      lines <- readLines(source_path, n = 80L, warn = FALSE, encoding = "UTF-8")
      bounds <- which(trimws(lines) == "---")
      if (length(bounds) < 2L || bounds[[1]] != 1L) stop("Missing chapter metadata: ", source_relative, call. = FALSE)
      metadata <- yaml::yaml.load(paste(lines[2L:(bounds[[2]] - 1L)], collapse = "\n"), eval.expr = FALSE)
      title <- trimws(as.character(metadata$title))
      if (length(title) != 1L || !nzchar(title)) stop("Missing full sidebar chapter title: ", source_relative, call. = FALSE)
      assign(source_relative, title, envir = sidebar_topic_title_cache)
    }
    title <- get(source_relative, envir = sidebar_topic_title_cache, inherits = FALSE)
    visible <- gsub("[[:space:]]+", " ", trimws(xml2::xml_text(link)))
    short_title <- sub("^[0-9]+[.][[:space:]]*", "", visible)
    accessible <- if (identical(tolower(short_title), tolower(title))) visible else paste(visible, title, sep = ". ")
    xml2::xml_set_attr(link, "title", title)
    # Start with the visible words so speech-input users can name the link.
    xml2::xml_set_attr(link, "aria-label", accessible)
    add_class(link, "sidebar-topic-link")
    changed <- changed + 1L
  }
  if (!changed) return(html)
  if (length(xml2::xml_find_all(sidebar, ".//nav"))) stop("Unexpected nested sidebar navigation in ", output_file, call. = FALSE)
  opening <- regexpr('<nav id="quarto-sidebar"', html, fixed = TRUE)[[1]]
  if (opening < 1L) stop("Missing original sidebar opening in ", output_file, call. = FALSE)
  remainder <- substr(html, opening, nchar(html))
  closing_relative <- regexpr("</nav>", remainder, fixed = TRUE)[[1]]
  if (closing_relative < 1L) stop("Missing original sidebar closing in ", output_file, call. = FALSE)
  closing <- opening + closing_relative + nchar("</nav>") - 2L
  paste0(
    if (opening > 1L) substr(html, 1L, opening - 1L) else "",
    as.character(sidebar),
    if (closing < nchar(html)) substr(html, closing + 1L, nchar(html)) else ""
  )
}

splice_header <- function(
  output_file, original, header, footer, alternate_links, sidebar_label
) {
  opening <- regexpr('<header id="quarto-header"', original, fixed = TRUE)[1]
  if (opening < 1L) stop("Could not locate original Quarto header in ", output_file, call. = FALSE)

  remainder <- substring(original, opening)
  closing_relative <- regexpr("</header>", remainder, fixed = TRUE)[1]
  if (closing_relative < 1L) stop("Could not locate header closing tag in ", output_file, call. = FALSE)

  closing <- opening + closing_relative + nchar("</header>") - 2L
  replacement <- paste0(
    if (opening > 1L) substr(original, 1L, opening - 1L) else "",
    as.character(header),
    if (closing < nchar(original)) substr(original, closing + 1L, nchar(original)) else ""
  )

  sidebar_marker <- '<nav id="quarto-sidebar"'
  if (grepl(sidebar_marker, replacement, fixed = TRUE)) {
    replacement <- sub(
      sidebar_marker,
      paste0(sidebar_marker, ' aria-label="', sidebar_label, '"'),
      replacement,
      fixed = TRUE
    )
    replacement <- sub(
      'class="sidebar-logo-link"',
      'class="sidebar-logo-link" aria-hidden="true" tabindex="-1"',
      replacement,
      fixed = TRUE
    )
    replacement <- gsub(
      'role="navigation" aria-expanded=',
      'role="button" aria-expanded=',
      replacement,
      fixed = TRUE
    )
  }

  footer_opening <- regexpr('<footer class="footer"', replacement, fixed = TRUE)[1]
  if (footer_opening < 1L) stop("Could not locate page footer in ", output_file, call. = FALSE)

  # substring() defaults its final index to one million characters. Fully
  # interactive teaching pages can legitimately exceed that size, which used
  # to make an otherwise intact footer appear absent. Always slice through the
  # actual end of the rendered document.
  footer_remainder <- substr(replacement, footer_opening, nchar(replacement))
  footer_closing_relative <- regexpr("</footer>", footer_remainder, fixed = TRUE)[1]
  if (footer_closing_relative < 1L) stop("Could not locate footer closing tag in ", output_file, call. = FALSE)

  footer_closing <- footer_opening + footer_closing_relative + nchar("</footer>") - 2L
  replacement <- paste0(
    if (footer_opening > 1L) substr(replacement, 1L, footer_opening - 1L) else "",
    as.character(footer),
    if (footer_closing < nchar(replacement)) substr(replacement, footer_closing + 1L, nchar(replacement)) else ""
  )

  head_closing <- regexpr("</head>", replacement, fixed = TRUE)[1]
  if (head_closing < 1L) stop("Could not locate document head in ", output_file, call. = FALSE)
  replacement <- paste0(
    if (head_closing > 1L) substr(replacement, 1L, head_closing - 1L) else "",
    paste0(alternate_links, collapse = "\n"),
    "\n",
    substr(replacement, head_closing, nchar(replacement))
  )

  connection <- file(output_file, open = "wb")
  on.exit(close(connection), add = TRUE)
  writeChar(replacement, connection, eos = NULL, useBytes = TRUE)
}

# Keep Quarto's stylesheet switching, but guard its theme-only storage access.
# This deliberately checks the pinned template shape; a future Quarto update
# must be reviewed instead of silently reintroducing unguarded storage calls.
guard_theme_storage <- function(html) {
  # Quarto 1.8 emits three duplicate IDs per stylesheet family. Give each
  # native stylesheet a unique ID and adjust its initializer consistently.
  for (id in c("quarto-bootstrap", "quarto-text-highlighting-styles")) {
    links <- gregexpr(paste0('<link[^>]*id="', id, '"[^>]*>'), html, perl = TRUE)
    tags <- regmatches(html, links)[[1]]
    if (length(tags) != 3L) stop("Quarto theme stylesheet structure changed.", call. = FALSE)
    corrected <- vapply(tags, function(tag) {
      suffix <- if (grepl("quarto-color-alternate", tag, fixed = TRUE)) "-dark"
        else if (grepl("quarto-color-scheme-extra", tag, fixed = TRUE)) "-extra" else ""
      sub(paste0('id="', id, '"'), paste0('id="', id, suffix, '"'), tag, fixed = TRUE)
    }, character(1))
    regmatches(html, links) <- list(corrected)
  }
  pattern <- '(?s)<script id\\s*=\\s*["\']quarto-html-before-body["\'][^>]*>.*?</script>'
  match <- regexpr(pattern, html, perl = TRUE)
  if (match[[1]] < 0L) stop("Missing native Quarto theme initializer.", call. = FALSE)
  script <- regmatches(html, match)
  calls <- gregexpr("window.localStorage", script, fixed = TRUE)[[1]]
  if (length(calls) != 3L || calls[[1]] < 0L ||
      !grepl('id="ratiomera-theme-storage"', html, fixed = TRUE)) {
    stop("Quarto theme template changed; review the guarded storage adapter.", call. = FALSE)
  }
  safe <- gsub("window.localStorage", "window.ratiomeraThemeStorage", script, fixed = TRUE)
  if (!grepl('sheetNode.id === "quarto-bootstrap"', safe, fixed = TRUE)) {
    stop("Quarto alternate stylesheet activation changed.", call. = FALSE)
  }
  safe <- sub('sheetNode.id === "quarto-bootstrap"', 'sheetNode.id === "quarto-bootstrap-dark"', safe, fixed = TRUE)
  for (id in c("quarto-bootstrap", "quarto-text-highlighting-styles")) {
    safe <- gsub(paste0("link#", id, ".quarto-color-scheme-extra"),
      paste0("link#", id, "-extra.quarto-color-scheme-extra"), safe, fixed = TRUE)
  }
  # Keep Quarto's Safari scrollbar refresh without jumping a reader to the
  # beginning of a lesson when the appearance button is used mid-page.
  for (statement in c("window.scrollTo(0, 1);", "window.scrollTo(0, 0);")) {
    if (!grepl(statement, safe, fixed = TRUE)) stop("Quarto Safari theme refresh changed.", call. = FALSE)
  }
  safe <- sub("window.scrollTo(0, 1);",
    "const oldScrollX = window.scrollX, oldScrollY = window.scrollY; window.scrollTo(oldScrollX, oldScrollY > 0 ? oldScrollY - 1 : 1);", safe, fixed = TRUE)
  safe <- sub("window.scrollTo(0, 0);", "window.scrollTo(oldScrollX, oldScrollY);", safe, fixed = TRUE)
  regmatches(html, match) <- safe
  html
}

guard_meta_refresh <- function(html) {
  if (grepl('id="ratiomera-compatibility-redirect"', html, fixed = TRUE) ||
      !grepl('http-equiv=["\x27]refresh["\x27]', html, ignore.case = TRUE, perl = TRUE)) {
    return(html)
  }
  document <- xml2::read_html(html, options = c("RECOVER", "NOERROR", "NOWARNING", "NONET"))
  metas <- xml2::xml_find_all(document, '//meta[translate(@http-equiv,"ABCDEFGHIJKLMNOPQRSTUVWXYZ","abcdefghijklmnopqrstuvwxyz")="refresh"]')
  if (length(metas) != 1L) stop("Expected one compatibility meta refresh.", call. = FALSE)
  content <- xml2::xml_attr(metas[[1]], "content")
  matched <- regexec("^0[[:space:]]*;[[:space:]]*url[[:space:]]*=[[:space:]]*(.+)$", content, ignore.case = TRUE, perl = TRUE)
  parts <- regmatches(content, matched)[[1]]
  if (length(parts) != 2L) stop("Unexpected compatibility meta-refresh target.", call. = FALSE)
  target <- trimws(parts[[2]])
  if (grepl("\\", target, fixed = TRUE) || grepl("[<>\\r\\n]", target, perl = TRUE) ||
      grepl("^([[:alpha:]][[:alnum:]+.-]*:|//)", target)) {
    stop("Compatibility refresh must target a local route.", call. = FALSE)
  }
  # Old Mathematics anchors belonged to the retired placeholder. Keep the
  # declared real informational anchor even when an old URL carries a fragment.
  keep_target_fragment <- grepl(
    "(?:^|/)(?:en|de|sq)/pages/about-ratiomera-(?:en|de|sq)[.]html#mathematics$",
    target, perl = TRUE
  )
  replacement <- paste0(
    '<script id="ratiomera-compatibility-redirect">\n',
    '(() => {\n',
    '  const destination = new URL(', encodeString(target, quote = '"'), ', window.location.href);\n',
    '  if (window.location.search) {\n',
    "    destination.search = destination.search ? destination.search + '&' + window.location.search.slice(1) : window.location.search;\n",
    '  }\n',
    if (!keep_target_fragment) '  if (window.location.hash) destination.hash = window.location.hash;\n' else '',
    '  window.location.replace(destination.href);\n',
    '})();\n</script>\n<noscript>',
    as.character(metas[[1]]), '</noscript>'
  )
  pattern <- '<meta\\b[^>]*http-equiv=["\x27]refresh["\x27][^>]*>'
  match <- regexpr(pattern, html, ignore.case = TRUE, perl = TRUE)
  if (match[[1]] < 0L) stop("Missing compatibility meta-refresh element.", call. = FALSE)
  regmatches(html, match) <- replacement
  html
}

rewrite_navbar <- function(file) {
  original <- readChar(file, nchars = file.info(file)$size, useBytes = TRUE)
  original <- version_style_links(original, file)
  original <- guard_meta_refresh(original)
  original <- guard_theme_storage(original)
  document <- xml2::read_html(file, options = c("RECOVER", "NOERROR", "NOWARNING"))
  original <- with_sidebar_topic_titles(original, document, file)
  header <- required_node(document, "//*[@id='quarto-header']", "Quarto header")

  relative_file <- gsub("\\\\", "/", substring(file, nchar(project_dir) + 2L))
  section <- if (grepl("(^|/)ratiomera-statistics/", relative_file)) {
    "statistics"
  } else if (grepl("(^|/)ratiomera-mathematics/", relative_file)) {
    "mathematics"
  } else {
    "root"
  }
  language <- if (grepl("(^|/)de/", relative_file)) {
    "de"
  } else if (grepl("(^|/)sq/", relative_file)) {
    "sq"
  } else {
    "en"
  }
  text <- labels[[language]]
  brand_name <- "Ratiomera"

  primary_nav <- required_node(
    header,
    ".//nav[contains(concat(' ', normalize-space(@class), ' '), ' navbar ')]",
    "primary navigation"
  )
  xml2::xml_set_attr(primary_nav, "aria-label", text[["primary_nav"]])
  xml2::xml_set_attr(primary_nav, "data-bs-theme", "light")

  secondary_nav <- xml2::xml_find_first(
    header,
    ".//nav[contains(concat(' ', normalize-space(@class), ' '), ' quarto-secondary-nav ')]"
  )
  if (!missing_node(secondary_nav)) {
    xml2::xml_set_attr(secondary_nav, "aria-label", text[["page_tools"]])
  }

  breadcrumb_nav <- xml2::xml_find_first(
    header,
    ".//nav[contains(concat(' ', normalize-space(@class), ' '), ' quarto-page-breadcrumbs ')]"
  )
  if (!missing_node(breadcrumb_nav)) {
    xml2::xml_set_attr(breadcrumb_nav, "aria-label", text[["breadcrumb"]])
    # The current-page label provides orientation, not another reload target.
    # Keep the course-menu button beside it available on narrow screens.
    for (crumb in xml2::xml_find_all(breadcrumb_nav, ".//a[@href]")) {
      href <- xml2::xml_attr(crumb, "href")
      if (grepl("^(#|[a-z]+:)", href, ignore.case = TRUE)) next
      target <- normalizePath(
        file.path(dirname(file), sub("[?#].*$", "", href)),
        winslash = "/", mustWork = FALSE
      )
      if (identical(target, normalizePath(file, winslash = "/", mustWork = TRUE))) {
        xml2::xml_name(crumb) <- "span"
        xml2::xml_attr(crumb, "href") <- NULL
        xml2::xml_set_attr(crumb, "aria-current", "page")
      }
    }
  }

  navbar_toggle <- xml2::xml_find_first(
    header,
    ".//button[contains(concat(' ', normalize-space(@class), ' '), ' navbar-toggler ')]"
  )
  if (!missing_node(navbar_toggle)) {
    xml2::xml_set_attr(navbar_toggle, "aria-label", text[["toggle_nav"]])
    xml2::xml_attr(navbar_toggle, "role") <- NULL
  }

  sidebar_toggles <- xml2::xml_find_all(header, ".//*[@aria-controls='quarto-sidebar']")
  invisible(lapply(
    sidebar_toggles,
    xml2::xml_set_attr,
    attr = "aria-label",
    value = text[["toggle_sidebar"]]
  ))
  sidebar_toggle_links <- xml2::xml_find_all(
    header,
    ".//a[@aria-controls='quarto-sidebar']"
  )
  invisible(lapply(
    sidebar_toggle_links,
    xml2::xml_set_attr,
    attr = "role",
    value = "button"
  ))

  links <- list(
    statistics = link_by_suffix(header, paths$statistics$course[["en"]], "Statistics"),
    downloads = link_by_suffix(header, paths$statistics$downloads[["en"]], "Downloads"),
    about = link_by_suffix(header, paths$root$about[["en"]], "About"),
    contact = link_by_suffix(header, paths$root$contact[["en"]], "Contact"),
    support = link_by_suffix(header, paths$root$support[["en"]], "Support"),
    updates = link_by_suffix(header, paths$root$updates[["en"]], "Updates")
  )

  # Preserve Quarto's two native lists and collapsed-menu behavior. Identify
  # every item by its configured route rather than fragile positional selectors.
  group_list <- function(keys, class_name, label) {
    lists <- lapply(keys, function(key) required_node(
      links[[key]], "ancestor::ul[1]", paste0(key, " navigation list")
    ))
    list_paths <- vapply(lists, xml2::xml_path, character(1))
    if (length(unique(list_paths)) != 1L) {
      stop("Navigation group is split across lists: ", class_name, call. = FALSE)
    }
    node <- lists[[1]]
    required_node(node, "ancestor::*[@id='navbarCollapse']", "responsive navigation container")
    add_class(node, class_name)
    xml2::xml_set_attr(node, "aria-label", label)
    node
  }
  learning_list <- group_list(
    c("statistics", "downloads"),
    "ratiomera-learning-nav", text[["learning_nav"]]
  )
  project_list <- group_list(
    c("about", "contact", "support", "updates"),
    "ratiomera-project-nav", text[["project_nav"]]
  )
  if (identical(xml2::xml_path(learning_list), xml2::xml_path(project_list))) {
    stop("Learning and project navigation require separate lists.", call. = FALSE)
  }

  about_href <- xml2::xml_attr(links$about, "href")
  suffix_position <- regexpr(paths$root$about[["en"]], about_href, fixed = TRUE)[1]
  if (suffix_position < 1L) stop("Could not derive project-root href prefix", call. = FALSE)
  root_prefix <- if (suffix_position == 1L) "" else substr(about_href, 1L, suffix_position - 1L)

  brand_links <- xml2::xml_find_all(
    header,
    ".//a[contains(concat(' ', normalize-space(@class), ' '), ' navbar-brand ')]"
  )
  if (!length(brand_links)) stop("Missing navbar brand links", call. = FALSE)
  brand_title <- required_node(header, ".//*[contains(concat(' ', normalize-space(@class), ' '), ' navbar-title ')]", "navbar title")
  brand_images <- xml2::xml_find_all(
    header,
    ".//img[contains(concat(' ', normalize-space(@class), ' '), ' navbar-logo ')]"
  )
  if (!length(brand_images)) stop("Missing navbar logo images", call. = FALSE)
  brand_logo_link <- required_node(
    header,
    ".//a[contains(concat(' ', normalize-space(@class), ' '), ' navbar-brand-logo ')]",
    "navbar logo link"
  )
  xml2::xml_set_attr(
    brand_logo_link,
    "aria-label",
    paste(brand_name, text[["home"]])
  )

  invisible(lapply(nav_links(header), clear_current))

  brand_target <- paste0(root_prefix, preferred_home("root", language))
  xml2::xml_set_text(brand_title, brand_name)
  destinations <- c(
    statistics = preferred_course(language),
    downloads = preferred_path(paths$statistics$downloads, language),
    about = preferred_path(paths$root$about, language),
    contact = preferred_path(paths$root$contact, language),
    support = preferred_path(paths$root$support, language),
    updates = preferred_path(paths$root$updates, language)
  )
  for (name in names(destinations)) {
    set_label(links[[name]], text[[name]])
    xml2::xml_set_attr(links[[name]], "href", paste0(root_prefix, destinations[[name]]))
  }
  expected <- unname(text[names(destinations)])

  invisible(lapply(brand_links, xml2::xml_set_attr, attr = "href", value = brand_target))
  brand_mark <- "assets/brand/ratiomera-mark.svg"
  invisible(lapply(brand_images, xml2::xml_set_attr, attr = "src", value = paste0(root_prefix, brand_mark)))
  invisible(lapply(brand_images, xml2::xml_set_attr, attr = "alt", value = ""))

  current_file <- normalizePath(file, winslash = "/", mustWork = TRUE)
  for (link in nav_links(header)) {
    href <- xml2::xml_attr(link, "href")
    if (is.na(href) || grepl("^(#|[a-z]+:)", href, ignore.case = TRUE)) next
    href_path <- sub("[?#].*$", "", href)
    target_file <- normalizePath(file.path(dirname(file), href_path), winslash = "/", mustWork = FALSE)
    if (identical(target_file, current_file)) {
      add_class(link, "active")
      xml2::xml_set_attr(link, "aria-current", "page")
    }
  }

  if (section == "statistics" && !grepl("/downloads/", relative_file, fixed = TRUE)) {
    course_link <- link_by_suffix(header, preferred_course(language), "course")
    add_class(course_link, "active")
    if (is.na(xml2::xml_attr(course_link, "aria-current"))) xml2::xml_set_attr(course_link, "aria-current", "location")
  }

  if (section == "statistics" && grepl("/downloads/", relative_file, fixed = TRUE)) {
    downloads_link <- link_by_suffix(header, preferred_path(paths$statistics$downloads, language), "Downloads")
    add_class(downloads_link, "active")
  }

  actual <- trimws(xml2::xml_text(nav_links(header)))
  if (!identical(actual, unname(expected))) {
    stop(
      "Unexpected final navbar for ", relative_file, ": ",
      paste(actual, collapse = " | "),
      call. = FALSE
    )
  }

  footer <- required_node(
    document,
    "//footer[contains(concat(' ', normalize-space(@class), ' '), ' footer ')]",
    "page footer"
  )
  footer_left <- required_node(
    footer,
    ".//*[contains(concat(' ', normalize-space(@class), ' '), ' nav-footer-left ')]//p",
    "footer copyright"
  )
  xml2::xml_set_text(footer_left, text[["copyright"]])

  footer_right_link <- required_node(
    footer,
    ".//*[contains(concat(' ', normalize-space(@class), ' '), ' nav-footer-right ')]//a",
    "footer legal link"
  )
  xml2::xml_set_attr(
    footer_right_link,
    "href",
    paste0(root_prefix, preferred_path(paths$root$legal, language))
  )
  footer_right_text <- xml2::xml_find_first(footer_right_link, ".//p")
  if (missing_node(footer_right_text)) {
    xml2::xml_set_text(footer_right_link, text[["legal"]])
  } else {
    xml2::xml_set_text(footer_right_text, text[["legal"]])
  }

  footer_right_items <- required_node(
    footer,
    ".//*[contains(concat(' ', normalize-space(@class), ' '), ' nav-footer-right ')]//ul",
    "footer right item list"
  )
  existing_linkedin_items <- xml2::xml_find_all(
    footer,
    ".//*[contains(concat(' ', normalize-space(@class), ' '), ' footer-linkedin-item ')]"
  )
  if (length(existing_linkedin_items)) {
    stop("Footer already contains a LinkedIn item: ", relative_file, call. = FALSE)
  }
  linkedin_markup <- xml2::read_xml(paste0(
    '<li class="nav-item footer-linkedin-item">',
    '<a class="nav-link" href="', xml_escape(linkedin_url, attribute = TRUE), '"',
    ' target="_blank" rel="noopener noreferrer"',
    ' aria-label="', xml_escape(text[["linkedin_aria"]], attribute = TRUE), '">',
    '<p>LinkedIn</p></a></li>'
  ))
  xml2::xml_add_child(footer_right_items, linkedin_markup)

  footer_center <- required_node(
    footer,
    ".//*[contains(concat(' ', normalize-space(@class), ' '), ' nav-footer-center ')]",
    "footer center"
  )
  xml2::xml_remove(xml2::xml_contents(footer_center))
  language_codes <- c(en = "EN", de = "DE", sq = "SQ")
  language_names <- c(en = "English", de = "Deutsch", sq = "Shqip")
  alternate_links <- mapply(
    function(target_language) {
      target <- paste0(root_prefix, localized_output_path(relative_file, target_language))
      paste0(
        '<link rel="alternate" hreflang="', target_language,
        '" href="', target, '">'
      )
    },
    names(language_codes),
    USE.NAMES = FALSE
  )
  alternate_links <- c(
    alternate_links,
    paste0(
      '<link rel="alternate" hreflang="x-default" href="',
      root_prefix,
      localized_output_path(relative_file, "en"),
      '">'
    )
  )
  language_items <- mapply(
    function(target_language, label) {
      target <- paste0(root_prefix, localized_output_path(relative_file, target_language))
      name <- language_names[[target_language]]
      content <- paste0('<span class="language-name">', name,
                        '</span><span class="language-code" aria-hidden="true" data-code="', label, '"></span>')
      if (identical(target_language, language)) {
        paste0('<span class="language-option active" lang="', target_language, '" aria-current="page">', content, "</span>")
      } else {
        paste0('<a class="language-option" href="', target, '" lang="', target_language, '" hreflang="', target_language, '" aria-label="', name, ' (', label, ')">', content, "</a>")
      }
    },
    names(language_codes),
    unname(language_codes),
    USE.NAMES = FALSE
  )
  language_nav <- xml2::read_xml(paste0(
    '<nav class="header-language-selector" aria-label="', text[["language_nav"]], '">',
    paste0(language_items, collapse = " "),
    "</nav>"
  ), options = character()) # Preserve actual spaces for the unstyled navigation.
  if (missing_node(navbar_toggle)) stop("Missing navbar toggle for header language control", call. = FALSE)
  xml2::xml_add_sibling(navbar_toggle, language_nav, .where = "before")

  # One real button outside the mobile collapse. Remove Quarto's default
  # anchor so there are no duplicate or inaccessible appearance controls.
  xml2::xml_remove(xml2::xml_find_all(header,
    ".//*[contains(concat(' ', normalize-space(@class), ' '), ' quarto-color-scheme-toggle ')]"))
  theme_button <- xml2::read_xml(paste0(
    '<button id="ratiomera-theme-toggle" class="quarto-color-scheme-toggle ratiomera-theme-toggle" type="button" aria-pressed="false" aria-label="',
    xml_escape(text[["dark_mode"]], TRUE), '" title="', xml_escape(text[["mode_dark"]], TRUE),
    '" data-label-dark="', xml_escape(text[["mode_dark"]], TRUE),
    '" data-label-light="', xml_escape(text[["mode_light"]], TRUE), '">',
    '<svg class="theme-icon-moon" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M20.4 13.4A8.7 8.7 0 0 1 10.6 3.6 8.8 8.8 0 1 0 20.4 13.4Z"/></svg>',
    '<svg class="theme-icon-sun" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M4.9 4.9l1.4 1.4m11.4 11.4 1.4 1.4M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/></svg>',
    '</button>'
  ))
  xml2::xml_add_sibling(navbar_toggle, theme_button, .where = "before")

  splice_header(
    file,
    original,
    header,
    footer,
    alternate_links,
    text[["course_nav"]]
  )
}

for (output_file in output_files) {
  tryCatch(
    rewrite_navbar(output_file),
    error = function(error) {
      stop("Navbar rewrite failed for ", output_file, ": ", conditionMessage(error), call. = FALSE)
    }
  )
}

# Quarto's `aliases` feature emits minimal JavaScript redirect documents that
# do not inherit the canonical page's `lang` metadata. Keep those legacy
# routes accessible and standards-compliant without turning them into full
# pages. The redirect target determines the language; the
# current aliases all target canonical English routes, while the general
# mapping also handles future German or Albanian aliases honestly.
guard_alias_redirect <- function(html) {
  original_selector <- '    var redirect = redirects[hash] || redirects[""] || "/";'
  guarded_selector <- paste0(
    "    var mappedHash = Object.prototype.hasOwnProperty.call(redirects, hash) && typeof redirects[hash] === 'string' && redirects[hash].length > 0;\n",
    '    var redirect = mappedHash ? redirects[hash] : (redirects[""] || "/");'
  )
  if (grepl(original_selector, html, fixed = TRUE)) {
    html <- sub(original_selector, guarded_selector, html, fixed = TRUE)
  } else if (!grepl(guarded_selector, html, fixed = TRUE)) {
    stop("Unexpected Quarto alias selector; review the hash lookup guard.", call. = FALSE)
  }
  original <- paste0(
    "    if (!redirects[hash]) {\n",
    "      redirect = redirect + window.location.hash;\n",
    "    }\n",
    "    redirect = redirect + window.location.search;\n",
    "    window.location.replace(redirect);"
  )
  guarded <- paste0(
    "    // Preserve query parameters before the fragment, including mapped destinations.\n",
    "    var destination = new URL(redirect, window.location.href);\n",
    "    if (window.location.search) {\n",
    "      destination.search = destination.search ? destination.search + '&' + window.location.search.slice(1) : window.location.search;\n",
    "    }\n",
    "    if (!mappedHash) destination.hash = window.location.hash;\n",
    "    window.location.replace(destination.href);"
  )
  if (grepl(guarded, html, fixed = TRUE)) return(html)
  if (!grepl(original, html, fixed = TRUE)) {
    stop("Unexpected Quarto alias redirect structure; review the query/fragment guard.", call. = FALSE)
  }
  sub(original, guarded, html, fixed = TRUE)
}

normalize_alias_redirects <- function(site_output_dir) {
  alias_redirect_count <- 0L
  alias_files <- if (dir.exists(site_output_dir)) {
    list.files(site_output_dir, pattern = "\\.html$", recursive = TRUE, full.names = TRUE)
  } else {
    character()
  }

  for (alias_file in alias_files) {
    alias_text <- paste(readLines(alias_file, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    if (!grepl("var redirects =", alias_text, fixed = TRUE)) {
      next
    }

    original_alias_text <- alias_text
    alias_text <- guard_alias_redirect(alias_text)
    if (grepl("<html[^>]*[[:space:]]lang=", alias_text, perl = TRUE)) {
      if (!identical(alias_text, original_alias_text)) {
        writeLines(alias_text, alias_file, useBytes = TRUE)
        alias_redirect_count <- alias_redirect_count + 1L
      }
      next
    }

    target_match <- regexec(
      'var redirects = \\{\"\":\"([^\"]+)\"\\};',
      alias_text,
      perl = TRUE
    )
    target_parts <- regmatches(alias_text, target_match)[[1]]
    target <- if (length(target_parts) >= 2L) target_parts[[2]] else ""
    target_segments <- strsplit(gsub("\\\\", "/", target), "/", fixed = TRUE)[[1]]
    alias_language <- if ("sq" %in% target_segments) {
      "sq"
    } else if ("de" %in% target_segments) {
      "de-CH"
    } else {
      "en"
    }

    html_tag <- '<html xmlns="http://www.w3.org/1999/xhtml">'
    if (!grepl(html_tag, alias_text, fixed = TRUE)) {
      stop("Unexpected Quarto alias redirect structure: ", alias_file, call. = FALSE)
    }
    alias_text <- sub(
      html_tag,
      paste0('<html xmlns="http://www.w3.org/1999/xhtml" lang="', alias_language, '">'),
      alias_text,
      fixed = TRUE
    )
    writeLines(alias_text, alias_file, useBytes = TRUE)
    alias_redirect_count <- alias_redirect_count + 1L
  }

  alias_redirect_count
}

alias_redirect_count <- if (length(output_files)) {
  normalize_alias_redirects(file.path(project_dir, "docs"))
} else {
  0L
}

message(
  "Rewrote static section navigation in ", length(output_files),
  " HTML file(s); normalized ", alias_redirect_count,
  " Quarto alias redirect(s)."
)
