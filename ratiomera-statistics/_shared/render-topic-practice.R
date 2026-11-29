# Read the real first task and full solution from the same trusted Markdown
# sources used by the downloadable exercise sheets. Keep IDs and values aligned.
practice_first_variants <- function(path) {
  lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
  headings <- grep("^#{1,3} ", lines)
  first <- grep("^### T[0-9]{2}-A[0-9]{2}-V01: ", lines)
  result <- list()
  for (position in first) {
    heading <- lines[[position]]
    id <- sub("^### (T[0-9]{2}-A[0-9]{2}-V01): .*$", "\\1", heading)
    group <- sub("^T[0-9]{2}-(A[0-9]{2})-V01$", "\\1", id)
    group_heading <- grep(paste0("^## ", group, ": "), lines)
    if (length(group_heading) != 1L) stop("Missing unique learning objective for ", id)
    next_heading <- headings[headings > position]
    end <- if (length(next_heading)) next_heading[[1]] - 1L else length(lines)
    body <- trimws(paste(lines[seq.int(position + 1L, end)], collapse = "\n"))
    if (!nzchar(body) || grepl("(?m)^#{1,6} ", body, perl = TRUE)) {
      stop("First-variant body must be nonempty without section headings: ", id)
    }
    if (!is.null(result[[id]])) stop("Duplicate first-variant ID: ", id)
    result[[id]] <- list(
      id = id, group = group,
      objective = sub(paste0("^## ", group, ": "), "", lines[[group_heading]]),
      title = sub("^### T[0-9]{2}-A[0-9]{2}-V01: ", "", heading),
      body = body
    )
  }
  if (!length(result)) stop("No first variants found in ", path)
  result
}

render_topic_practice <- function(metadata_path, locale, topic_number) {
  stopifnot(locale %in% c("en", "de", "sq"))
  metadata <- yaml::read_yaml(metadata_path)
  select_one <- function(items, predicate, description) {
    matches <- which(vapply(items, predicate, logical(1)))
    if (length(matches) != 1L) stop("Expected one ", description)
    items[[matches]]
  }
  topic <- select_one(metadata$courses[[1]]$topics,
    function(item) as.integer(item$number) == as.integer(topic_number), "topic")
  source_path <- function(category) {
    material <- select_one(topic$materials,
      function(item) identical(item$category, category), category)
    pdf <- select_one(material$files,
      function(item) identical(item$format, "PDF"), "PDF source")
    file.path(dirname(metadata_path), "download-sources", locale,
      sub("[.]pdf$", ".md", basename(pdf$paths[[locale]])))
  }
  tasks <- practice_first_variants(source_path("exercises"))
  solutions <- practice_first_variants(source_path("solutions"))
  if (!identical(names(tasks), names(solutions))) stop("Exercise/solution objective mismatch")
  copy <- switch(locale,
    en = list(
      heading = "Try one task at a time",
      intro = "Start with the first task below, or choose the idea you want to practice. Each task is the marked V01 from the exercise sheet. Try your own explanation before opening the worked solution.",
      choose = "Find a task by learning objective",
      solution = "Compare with the worked solution",
      after = "If you can explain the reasoning, move to another objective. For more practice, use V02–V10 from the downloadable sheet. You can return to an unused variant on another day.",
      files = "Download the full practice materials"
    ),
    de = list(
      heading = "Eine Aufgabe nach der anderen",
      intro = "Beginne mit der ersten Aufgabe unten oder wähle die Idee, die du üben möchtest. Jede Aufgabe ist der markierte Erstversuch V01 aus dem Übungsblatt. Versuche zuerst eine eigene Erklärung, bevor du die durchgerechnete Lösung öffnest.",
      choose = "Eine Aufgabe nach Lernziel finden",
      solution = "Mit der durchgerechneten Lösung vergleichen",
      after = "Wenn du den Gedankengang erklären kannst, gehe zu einem anderen Lernziel über. Für zusätzliche Übung findest du V02–V10 im herunterladbaren Blatt. Eine unbenutzte Variante kannst du an einem anderen Tag wieder aufgreifen.",
      files = "Die vollständigen Übungsmaterialien herunterladen"
    ),
    sq = list(
      heading = "Provo një ushtrim me radhë",
      intro = "Fillo me ushtrimin e parë më poshtë ose zgjidh idenë që dëshiron të ushtrosh. Çdo ushtrim është përpjekja e parë V01 e shënuar në fletën e ushtrimeve. Provo shpjegimin tënd para se të hapësh zgjidhjen hap pas hapi.",
      choose = "Gjej një ushtrim sipas objektivit mësimor",
      solution = "Krahasoje me zgjidhjen hap pas hapi",
      after = "Kur mund ta shpjegosh arsyetimin, kalo te një objektiv tjetër. Për ushtrim shtesë, përdor variantet V02–V10 në fletën që mund ta shkarkosh. Mund t'i kthehesh një varianti të papërdorur një ditë tjetër.",
      files = "Shkarko materialet e plota të ushtrimeve"
    )
  )
  escape <- function(value) as.character(htmltools::htmlEscape(value, attribute = TRUE))
  cat("\n:::: {.practice-route}\n\n### ", copy$heading, " {.unlisted}\n\n", copy$intro, "\n\n", sep = "")
  cat('<details class="practice-objectives"><summary>', escape(copy$choose), '</summary>\n\n<ol>\n', sep = "")
  for (task in tasks) {
    cat('<li><a href="#practice-', task$id, '">', escape(task$objective), '</a></li>\n', sep = "")
  }
  cat("</ol>\n\n</details>\n\n")
  for (i in seq_along(tasks)) {
    task <- tasks[[i]]
    solution <- solutions[[task$id]]
    cat('::: {.practice-task-frame}\n<details class="practice-task"', if (i == 1L) ' open' else '', '><summary>', escape(task$group), ': ', escape(task$objective), '</summary>\n\n', sep = "")
    cat('<p id="practice-', task$id, '" tabindex="-1"><strong>', escape(task$title), '</strong> <span class="practice-task-id">', escape(task$id), '</span></p>\n\n', sep = "")
    cat(task$body, "\n\n", sep = "")
    cat('<details class="practice-answer"><summary>', escape(copy$solution), '</summary>\n\n', solution$body, '\n\n</details>\n\n</details>\n:::\n\n', sep = "")
  }
  cat(copy$after, "\n\n::::\n\n### ", copy$files, " {.unlisted}\n\n", sep = "")
}
