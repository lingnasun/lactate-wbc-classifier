library(shiny)
source("predict.R", local = TRUE)
source("waterfall.R", local = TRUE)
labels <- read.csv("labels.csv", row.names = 1, fileEncoding = "UTF-8")
demo <- setNames(c(64, 2.6, 15.2, 104, 76, 22, 96, 180, 10.8, 1.1, 55, 150, 4.2, 103, 22), features)
units <- setNames(c("years", "mmol/L", "×10⁹/L", "bpm", "mmHg", "permin", "%", "×10⁹/L",
                    "g/dL", "mg/dL", "U/L", "mg/dL", rep("mmol/L", 3)), features)
colors <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7", "#E69F00")
tr <- function(key) span(`data-key` = key, labels[key, "en"])
unit_label <- function(id) if (units[id] %in% rownames(labels)) tr(units[id]) else units[[id]]
field <- function(id) {
  div(class = "field",
    numericInput(id, tr(id), demo[[id]], min = if (id == "age") 18 else 0,
                 max = if (id == "spo2") 100 else NA, step = "any", width = "100%"),
    span(class = "unit", unit_label(id)))
}
group <- function(i, title, ids) {
  tags$section(class = title, h3(span(class = "number", sprintf("%02d", i)), tr(title)),
               div(class = "fields", lapply(features[ids], field)))
}
button <- function(id, key) tags$button(type = "button", id = id, tr(key))
percent <- function(p) sprintf("%.1f%%", p * 100)

result <- function(case) {
  k <- case$winner
  tagList(
    div(class = "summary",
        div(tr("predicted"), h3(tr("subtype"), sprintf("%d (T%d)", k, k))),
        div(class = "score", strong(percent(case$p[k])), tr("prob"))),
    div(class = "distribution", h3(tr("distribution")),
        lapply(1:5, function(i) div(class = if (i == k) "bar best" else "bar",
          span(paste0("T", i)), div(class = "track",
            div(style = sprintf("background:%s;transform:scaleX(%.12f)", colors[i], case$p[i]))),
          strong(percent(case$p[i]))))),
    if (length(case$missing)) div(class = "imputed", tr("imputed"), " · ",
        lapply(case$missing, function(id) span(tr(id), bundle$medians[[id]], unit_label(id)))),
    div(class = "shap-head", h2(tr("explanation")),
        div(class = "segments tabs", lapply(1:5, function(i)
          tags$button(type = "button", `data-class` = i, `aria-pressed` = tolower(i == k), paste0("T", i))))),
    div(class = "plots", lapply(1:5, function(i)
      div(class = if (i == k) "chart active" else "chart", `data-plot` = i, waterfall(case, i)))))
}
demo_result <- result(explain_case(demo))
ui <- fluidPage(
  tags$head(tags$title(labels["title", "en"]), tags$link(rel = "icon", href = "data:,"),
    tags$link(rel = "stylesheet", href = "style.css"),
    tags$script(id = "dictionary", type = "application/json",
                HTML(jsonlite::toJSON(cbind(key = rownames(labels), labels), rownames = FALSE))),
    tags$script(src = "app.js", defer = NA)),
  tags$header(div(class = "wrap navline",
    div(class = "brand", span(class = "mark", icon("chart-line")),
        div(strong("Lactate · WBC"), tr("caption"))),
    div(class = "segments language",
        tags$button(id = "en", `aria-pressed` = "true", "EN"),
        tags$button(id = "zh", `aria-pressed` = "false", "中文")))),
  tags$main(class = "wrap",
    div(class = "intro", h1(tr("title")), p(tr("subtitle"))),
    div(class = "workspace",
      tags$section(class = "card form-card",
        div(class = "heading", h2(tr("inputs")),
            div(class = "actions", button("demo", "demo"), button("reset", "reset"))),
        div(class = "form-body",
          group(1, "core", 1:3), group(2, "vitals", 4:7), group(3, "labs", 8:15),
          div(class = "submit-row",
            checkboxInput("allow_missing", tr("impute"), FALSE),
            actionButton("predict", tagList(tr("calculate"), icon("arrow-right")))))),
      tags$aside(class = "card output-card",
        div(class = "heading", h2(tr("result"))),
        div(class = "waiting", tr("waiting")), div(class = "busy", tr("busy")),
        uiOutput("result", `aria-live` = "polite"))))
)

server <- function(input, output, session) {
  output$result <- renderUI({
    if (!input$predict) return(demo_result)
    x <- vapply(features, function(id) input[[id]], numeric(1))
    problem <- check_form(x, input$allow_missing)
    div(`data-run` = input$predict,
        if (!is.null(problem)) div(class = "error", role = "alert", tr(problem))
        else if (identical(x, demo)) demo_result
        else result(explain_case(x)))
  }) |> bindEvent(input$predict, ignoreNULL = FALSE)
  outputOptions(output, "result", suspendWhenHidden = FALSE)
}
shinyApp(ui, server)
