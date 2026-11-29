# A static topic list first; local filtering is an optional browser enhancement.
# No request, storage, analytics or dependency is needed to find a topic.
.topic_finder_project_root <- function(start = getwd()) {
  directory <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(directory, "_quarto.yml")) &&
        file.exists(file.path(directory, "config", "terminology.yml"))) return(directory)
    parent <- dirname(directory)
    if (identical(parent, directory)) stop("Cannot locate the Ratiomera project configuration.")
    directory <- parent
  }
}
# knitr can source this helper without a source-frame `ofile`. Locate the real
# project from the page's working directory instead of depending on that frame.
.topic_finder_root <- .topic_finder_project_root()

# These destinations are also checked against the glossary's lesson links.
# Stable shared anchors are preferred; localized headings retain their real IDs.
topic_concept_routes <- function(locale = "en") {
  stopifnot(locale %in% c("en", "de", "sq"))
  keys <- c("population", "sample", "variable", "descriptive_statistics", "measurement_level",
            "mean", "median", "mode", "variance", "standard_deviation", "interquartile_range",
            "z_score", "probability", "conditional_probability", "statistical_independence",
            "sampling_distribution", "standard_error", "null_hypothesis", "alternative_hypothesis",
            "p_value", "confidence_interval", "effect_size", "covariance", "correlation",
            "predictor", "outcome", "regression", "residual", "coefficient_of_determination",
            "partial_correlation", "dummy_coding", "interaction", "analysis_of_variance")
  topics <- c(2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3,
              4, 4, 5, 5, 5, 5, 5, 6, 7, 7, 8)
  routes <- c("t01_descriptive", "t02_probability", "t03_hypothesis-testing", "t04_cov-corr",
              "t05_simple-regression", "t06_partial-corr", "t07_multiple-regression", "t08_anova")
  fragments <- list(
    en = c("core-sampling", "core-sampling", "from-empirical-research-to-an-analyzable-dataset",
           "introduction-why-we-begin-with-descriptive-statistics", "core-measurement",
           "the-mean", "the-median", "the-mode", "variance", "standard-deviation",
           "interquartile-range-and-boxplot-whiskers", "core-z-scores",
           "what-does-a-probability-describe", "core-conditional-probability", "core-conditional-probability",
           "core-sampling-distributions", "core-sampling-distributions",
           "turning-a-research-question-into-hypotheses", "turning-a-research-question-into-hypotheses",
           "core-p-value", "confidence-intervals", "effect-size-power-and-sample-size-planning",
           "from-one-deviation-to-two", "core-correlation",
           "one-predictor-one-outcome-one-conditional-mean", "one-predictor-one-outcome-one-conditional-mean",
           "how-ordinary-least-squares-chooses-the-line", "core-regression-residuals",
           "from-one-residual-to-the-models-explained-variation", "core-partial-correlation",
           "core-categorical-predictors", "core-interactions", "the-one-way-anova-question-and-hypotheses"),
    de = c("core-sampling", "core-sampling", "von-der-empirischen-forschung-zum-analysierbaren-datensatz",
           "einführung-warum-wir-mit-deskriptiver-statistik-beginnen", "core-measurement",
           "mittelwert", "median", "modalwert", "varianz", "standardabweichung",
           "interquartilsabstand-und-whisker-im-boxplot", "core-z-scores",
           "was-beschreibt-eine-wahrscheinlichkeit", "core-conditional-probability", "core-conditional-probability",
           "core-sampling-distributions", "core-sampling-distributions",
           "eine-forschungsfrage-in-hypothesen-übersetzen", "eine-forschungsfrage-in-hypothesen-übersetzen",
           "core-p-value", "confidence-intervals", "effektgrösse-teststärke-und-planung-des-stichprobenumfangs",
           "von-einer-abweichung-zu-zwei-abweichungen", "core-correlation",
           "ein-prädiktor-ein-ergebnis-ein-bedingter-mittelwert", "ein-prädiktor-ein-ergebnis-ein-bedingter-mittelwert",
           "wie-die-gewöhnliche-methode-der-kleinsten-quadrate-die-gerade-auswählt", "core-regression-residuals",
           "von-einem-residuum-zur-erklärten-variation-des-modells", "core-partial-correlation",
           "core-categorical-predictors", "core-interactions", "die-frage-und-die-hypothesen-der-einfaktoriellen-anova"),
    sq = c("core-sampling", "core-sampling", "nga-kërkimi-empirik-te-të-dhënat-e-gatshme-për-analizë",
           "hyrje-pse-fillojmë-me-statistikën-përshkruese", "core-measurement",
           "mesatarja", "mediana", "moda", "varianca", "devijimi-standard",
           "ndryshesa-ndërkuartilore-dhe-mustaqet-e-diagramit-kuti-me-mustaqe", "core-z-scores",
           "çfarë-përshkruan-një-probabilitet", "core-conditional-probability", "core-conditional-probability",
           "core-sampling-distributions", "core-sampling-distributions",
           "shndërrimi-i-një-pyetjeje-kërkimore-në-hipoteza", "shndërrimi-i-një-pyetjeje-kërkimore-në-hipoteza",
           "core-p-value", "confidence-intervals", "madhësia-e-efektit-fuqia-statistikore-dhe-planifikimi-i-madhësisë-së-kampionit",
           "nga-një-shmangie-te-dy", "core-correlation",
           "një-ndryshore-parashikuese-një-rezultat-një-mesatare-e-kushtëzuar", "një-ndryshore-parashikuese-një-rezultat-një-mesatare-e-kushtëzuar",
           "si-e-zgjedh-vijën-metoda-e-zakonshme-e-katrorëve-më-të-vegjël", "core-regression-residuals",
           "nga-një-rezidual-te-ndryshueshmëria-që-shpjegon-modeli", "core-partial-correlation",
           "core-categorical-predictors", "core-interactions", "pyetja-dhe-hipotezat-e-anova-s-njëfaktoriale")
  )
  stopifnot(length(keys) == length(topics), length(keys) == length(fragments[[locale]]))
  stats::setNames(paste0(routes[topics], ".html#", fragments[[locale]]), keys)
}

render_topic_finder <- function(locale = "en", topic_prefix = "") {
  stopifnot(locale %in% c("en", "de", "sq"), length(topic_prefix) == 1L)
  escape <- function(value) {
    value <- gsub("&", "&amp;", value, fixed = TRUE)
    value <- gsub("<", "&lt;", value, fixed = TRUE)
    gsub('"', "&quot;", value, fixed = TRUE)
  }
  copy <- list(
    en = list(
      label = "Find a statistics topic", search = "Find a topic or a concept",
      hint = "Filter the eight topics below. Recognized concepts also link directly to their explanation, for example mean or confidence interval.",
      concept_heading = "Go directly to an explanation", concept_topic = "Topic",
      empty = "No matching topics. Try a shorter term or clear the search to see all eight topics.",
      count = "{count} of 8 topics shown", prerequisite = "Builds on: ",
      concept_count = "Direct explanations: {concepts}. Topics shown: {count} of 8.",
      start = "Start here if statistics is new to you.",
      titles = c("Descriptive Statistics", "Probability", "Hypothesis Testing and Confidence Intervals", "Covariance and Correlation", "Simple Linear Regression", "Partial Correlation", "Multiple Regression", "Analysis of Variance"),
      questions = c("What is typical, and how much do observations differ?", "How can we describe chance and uncertainty?", "What can a sample tell us about a population?", "How do two quantitative variables vary together?", "How can one predictor help describe an outcome?", "What association remains after adjusting for another variable?", "How do several predictors contribute in one model?", "How can we compare several group means?"),
      prerequisites = c("no earlier statistics topic", "Topic 1", "Topics 1 and 2", "Topics 1 to 3", "Topics 1 to 4", "Topics 4 and 5", "Topics 4 to 6", "Topics 1, 3, 5 and 7")
    ),
    de = list(
      label = "Ein Statistikthema finden", search = "Ein Thema oder einen Begriff finden",
      hint = "Filtere die acht Themen unten. Zu erkannten Begriffen gelangst du auch direkt zur Erklärung, zum Beispiel zum Mittelwert oder Konfidenzintervall.",
      concept_heading = "Direkt zur Erklärung", concept_topic = "Thema",
      empty = "Kein passendes Thema gefunden. Versuche einen kürzeren Suchbegriff oder leere das Suchfeld, um alle acht Themen zu sehen.",
      count = "{count} von 8 Themen angezeigt", prerequisite = "Baut auf: ",
      concept_count = "Direkte Erklärungen: {concepts}. Angezeigte Themen: {count} von 8.",
      start = "Beginne hier, wenn Statistik neu für dich ist.",
      titles = c("Deskriptive Statistik", "Wahrscheinlichkeit", "Hypothesentests und Konfidenzintervalle", "Kovarianz und Korrelation", "Einfache lineare Regression", "Partielle Korrelation", "Multiple Regression", "Varianzanalyse"),
      questions = c("Was ist typisch, und wie stark unterscheiden sich Beobachtungen?", "Wie können wir Zufall und Unsicherheit beschreiben?", "Was verrät eine Stichprobe über eine Grundgesamtheit?", "Wie verändern sich zwei quantitative Variablen gemeinsam?", "Wie hilft ein Prädiktor, eine Ergebnisvariable zu beschreiben?", "Welcher Zusammenhang bleibt nach der Kontrolle einer weiteren Variable?", "Wie tragen mehrere Prädiktoren zu einem Modell bei?", "Wie können wir mehrere Gruppenmittelwerte vergleichen?"),
      prerequisites = c("keinem früheren Statistikthema", "Thema 1", "den Themen 1 und 2", "den Themen 1 bis 3", "den Themen 1 bis 4", "den Themen 4 und 5", "den Themen 4 bis 6", "den Themen 1, 3, 5 und 7")
    ),
    sq = list(
      label = "Gjej një temë të statistikës", search = "Gjej një temë ose një koncept",
      hint = "Filtro tetë temat më poshtë. Për konceptet që njihen shfaqet edhe lidhja e drejtpërdrejtë me shpjegimin, për shembull për mesataren ose intervalin e besimit.",
      concept_heading = "Kalo drejtpërdrejt te shpjegimi", concept_topic = "Tema",
      empty = "Nuk u gjet asnjë temë. Provo një term më të shkurtër ose pastro fushën e kërkimit për të parë të tetë temat.",
      count = "Shfaqen {count} nga 8 tema", prerequisite = "Mbështetet në: ",
      concept_count = "Shpjegime të drejtpërdrejta: {concepts}. Tema të shfaqura: {count} nga 8.",
      start = "Fillo këtu nëse sapo ke nisur të mësosh statistikë.",
      titles = c("Statistika përshkruese", "Probabiliteti", "Testimi i hipotezave dhe intervalet e besimit", "Kovarianca dhe korrelacioni", "Regresioni i thjeshtë linear", "Korrelacioni i pjesshëm", "Regresioni i shumëfishtë", "Analiza e variancës"),
      questions = c("Çfarë është tipike dhe sa ndryshojnë vëzhgimet?", "Si mund ta përshkruajmë rastësinë dhe pasigurinë?", "Çfarë mund të na tregojë një kampion për një popullatë?", "Si ndryshojnë së bashku dy ndryshore sasiore?", "Si ndihmon një parashikues në përshkrimin e rezultatit?", "Cila lidhje mbetet pas kontrollit të një ndryshoreje tjetër?", "Si kontribuojnë disa parashikues në të njëjtin model?", "Si mund t'i krahasojmë mesataret e disa grupeve?"),
      prerequisites = c("asnjë temë të mëparshme të statistikës", "temën 1", "temat 1 dhe 2", "temat 1 deri në 3", "temat 1 deri në 4", "temat 4 dhe 5", "temat 4 deri në 6", "temat 1, 3, 5 dhe 7")
    )
  )
  text <- copy[[locale]]
  if (is.null(text)) stop("Missing finalized topic-finder copy: ", locale)
  routes <- c("t01_descriptive", "t02_probability", "t03_hypothesis-testing", "t04_cov-corr", "t05_simple-regression", "t06_partial-corr", "t07_multiple-regression", "t08_anova")
  keywords <- c(
    "mean means median mode standard deviation deviations variance IQR histogram boxplot z score scale measurement Mittelwert Mittelwerte Median Modalwert Standardabweichung Standardabweichungen Varianz Skalenniveau mesatarja mesatare mesataret mediana moda devijimi devijimet standard varianca",
    "probability chance event Bayes binomial normal distribution sampling Wahrscheinlichkeit Zufall Ereignis Normalverteilung Stichprobe probabiliteti ngjarja shpërndarja normale kampioni",
    "confidence interval CI p value p-value hypothesis test t test chi square uncertainty Konfidenzintervall Konfidenzintervalle Hypothesentest Hypothesentests p-Wert p-Werte t-Test Chi-Quadrat-Test Intervall Schätzung intervali intervalet e besimit testimi i hipotezave vlera p testi hi-katror",
    "covariance correlation Pearson scatterplot association causation Kovarianz Korrelation Streudiagramm Zusammenhang Kausalität kovarianca korrelacioni shpërndarje shkakësi",
    "simple linear regression slope intercept residual prediction R squared R² R2 R^2 line Steigung Achsenabschnitt Residuum Vorhersage Gerade Bestimmtheitsmass R-Quadrat regresioni pjerrësia prerja mbetja parashikimi R-katrori",
    "partial correlation adjustment confounding control residual partielle Korrelation Kontrolle Drittvariable korrelacioni i pjesshëm kontrolli ngatërrimi",
    "multiple regression dummy coding categorical predictor interaction moderation adjusted R squared R² R2 R^2 multiple Regression Dummy-Codierung Dummykodierung Interaktion Moderator kategorial regresioni i shumëfishtë kodimi ndërveprimi treguese",
    "ANOVA analysis variance group means F test factorial repeated measures Varianzanalyse Mittelwertvergleich Messwiederholung faktorielle analiza e variancës mesataret grupe matje të përsëritura"
  )
  terms <- yaml::read_yaml(file.path(.topic_finder_root, "config", "terminology.yml"))$terms
  concept_routes <- topic_concept_routes(locale)
  concept_aliases <- c(
    population = "population populations Grundgesamtheit Popullata",
    sample = "sample samples sampling Stichprobe Stichproben kampion kampioni",
    variable = "variable variables dataset data column Variable Variablen Datensatz ndryshore ndryshorja",
    descriptive_statistics = "descriptive description deskriptiv Beschreibung statistika përshkruese",
    measurement_level = "measurement scale scales nominal ordinal interval ratio Skalenniveau Skalenniveaus shkalla matjes",
    mean = "mean means average averages Mittelwert Mittelwerte mesatare mesatarja",
    median = "median mediana",
    mode = "mode modes modal Modalwert Modalwerte moda",
    variance = "variance Varianz varianca",
    standard_deviation = "standard deviation SD Standardabweichung devijimi standard",
    interquartile_range = "interquartile range IQR quartile quartiles boxplot Interquartilsabstand Quartil Quartile ndërkuartilore kuartile",
    z_score = "z score z scores zscore z transformation standardization Standardisierung z Wert standardizimi",
    probability = "probability chance Wahrscheinlichkeit probabiliteti",
    conditional_probability = "conditional probability bedingte Wahrscheinlichkeit probabiliteti kushtëzuar",
    statistical_independence = "independence independent Unabhängigkeit unabhängig pavarësi pavarësia",
    sampling_distribution = "sampling distribution Stichprobenverteilung shpërndarja kampionimit",
    standard_error = "standard error SE Standardfehler gabimi standard",
    null_hypothesis = "null hypothesis H0 Nullhypothese hipoteza zero",
    alternative_hypothesis = "alternative hypothesis H1 Alternativhypothese hipoteza alternative",
    p_value = "p value pvalue p Wert vlera p",
    confidence_interval = "confidence interval CI Konfidenzintervall Konfidenzintervalle intervali besimit",
    effect_size = "effect size magnitude Effektgrösse Effektgröße madhësia efektit",
    covariance = "covariance Kovarianz kovarianca",
    correlation = "correlation Pearson Korrelation korrelacioni",
    predictor = "predictor predictors Prädiktor Prädiktoren parashikues parashikuese",
    outcome = "outcome response dependent variable Ergebnisvariable abhängige Variable rezultati varur",
    regression = "regression fitted line least squares OLS Regression Regressionsgerade regresioni regresionit",
    residual = "residual residuals Residuum Residuen rezidual rezidualet",
    coefficient_of_determination = "R2 R² R squared explained variation Bestimmtheitsmass Bestimmtheitsmaß R Quadrat R katrori",
    partial_correlation = "partial correlation partielle Korrelation korrelacioni pjesshëm",
    dummy_coding = "dummy coding categorical indicator Dummy Codierung Dummykodierung kategorial kodimi tregues treguese",
    interaction = "interaction moderation Interaktion Wechselwirkung ndërveprim ndërveprimi",
    analysis_of_variance = "ANOVA analysis variance compare group means Varianzanalyse Gruppenmittelwerte analiza variancës"
  )
  stopifnot(identical(names(concept_aliases), names(concept_routes)))
  concept_keywords <- vapply(names(concept_routes), function(key) {
    term <- terms[[key]]
    if (is.null(term)) stop("Missing topic-finder terminology key: ", key)
    paste(c(vapply(c("en", "de", "sq"), function(language) as.character(term[[language]]), character(1)),
            concept_aliases[[key]]), collapse = " ")
  }, character(1))
  concept_topics <- match(sub("\\.html#.*$", "", unname(concept_routes)), routes)
  stopifnot(!anyNA(concept_topics))
  for (i in seq_along(routes)) {
    keywords[[i]] <- paste(keywords[[i]], paste(concept_keywords[concept_topics == i], collapse = " "))
  }
  cat('<section class="topic-finder" data-topic-finder aria-label="', escape(text$label), '">\n', sep = "")
  cat('<div class="topic-finder-controls" hidden>\n<label for="topic-search">', escape(text$search), '</label>\n', sep = "")
  cat('<input id="topic-search" type="search" autocomplete="off" aria-describedby="topic-search-hint" aria-controls="topic-results topic-concept-results">\n', sep = "")
  cat('<p id="topic-search-hint" class="topic-finder-hint">', escape(text$hint), '</p>\n', sep = "")
  cat('<p class="topic-finder-count" role="status" aria-live="polite" data-count-template="', escape(text$count),
      '" data-concept-count-template="', escape(text$concept_count), '"></p>\n</div>\n', sep = "")
  cat('<section id="topic-concept-results" class="topic-concept-results" aria-labelledby="topic-concept-heading" hidden>\n<h3 id="topic-concept-heading">', escape(text$concept_heading), '</h3>\n<ul class="topic-concept-list">\n', sep = "")
  for (key in names(concept_routes)) {
    term <- terms[[key]]
    marker <- if (identical(locale, "sq") && identical(term$review_status, "needs_expert_review")) {
      '<sup aria-label="Termi shqip pret rishikim gjuhësor e lëndor">†</sup>'
    } else ""
    cat('<li data-concept-keywords="', escape(concept_keywords[[key]]), '"><a class="topic-concept-link" data-concept-key="', key,
        '" href="', escape(paste0(topic_prefix, concept_routes[[key]])), '"><span class="topic-concept-name">',
        escape(term[[locale]]), marker, '</span><span class="topic-concept-topic">', escape(text$concept_topic), ' ',
        concept_topics[[match(key, names(concept_routes))]], '</span></a></li>\n', sep = "")
  }
  cat('</ul>\n</section>\n')
  cat('<ol id="topic-results" class="topic-finder-list">\n')
  for (i in seq_along(routes)) {
    href <- paste0(topic_prefix, routes[[i]], ".html")
    all_labels <- vapply(copy, function(item) paste(item$titles[[i]], item$questions[[i]]), character(1))
    cat('<li class="topic-finder-card" value="', i, '" data-topic-keywords="', escape(paste(c(as.character(i), all_labels, keywords[[i]]), collapse = " ")), '">\n', sep = "")
    cat('<h3><a href="', escape(href), '"><span class="topic-finder-number" aria-hidden="true" data-number="', i, '"></span>', escape(text$titles[[i]]), '</a></h3>\n', sep = "")
    prerequisite <- if (i == 1L) text$start else paste0(text$prerequisite, text$prerequisites[[i]], ".")
    cat('<p>', escape(text$questions[[i]]), '</p><p class="topic-finder-prerequisite">', escape(prerequisite), '</p>\n</li>\n', sep = "")
  }
  cat('</ol>\n<p class="topic-finder-empty" hidden>', escape(text$empty), '</p>\n</section>\n', sep = "")
}
