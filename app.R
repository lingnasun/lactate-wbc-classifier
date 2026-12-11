library(shiny)
library(ranger)
source("predict.R", local = TRUE)
bundle <- load_classifier()
fields <- bundle$dictionary
colors <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7", "#E69F00")
demo_values <- c(age = 64, lactate = 2.6, wbc = 15.2, heart_rate = 104, map = 76,
                 respiratory_rate = 22, spo2 = 96, platelets = 180, hemoglobin = 10.8,
                 bilirubin_total = 1.1, ast = 55, glucose = 150, potassium = 4.2,
                 chloride = 103, bicarbonate = 22)
demo_probabilities <- as.numeric(predict_probabilities(bundle, as.data.frame(as.list(demo_values)))[1, ])
demo_result <- list(probability = demo_probabilities, subtype = which.max(demo_probabilities),
                    missing = character(0), demo = TRUE)

input_field <- function(field) {
  row <- fields[match(field, fields$field), ]
  div(class = "field", numericInput(field,
      label = tagList(span(row$label), span(class = "unit", row$unit)),
      value = demo_values[[field]], min = if (field == "age") 18 else 0,
      max = if (field == "spo2") 100 else NA, step = "any", width = "100%"))
}
input_section <- function(number, title, subtitle, names) {
  tags$section(class = "input-section",
    div(class = "section-heading", span(class = "section-number", number),
        div(tags$h2(title), tags$p(subtitle))),
    div(class = "input-grid", lapply(names, input_field)))
}

ui <- fluidPage(
  tags$head(tags$title("乳酸与 WBC 轨迹分型"),
    tags$link(rel = "icon", href = "data:,"),
    tags$meta(name = "viewport", content = "width=device-width, initial-scale=1"),
    tags$link(rel = "stylesheet", href = "style.css"),
    tags$script(src = "app.js")),
  div(class = "app-shell",
    tags$header(class = "page-header-bar",
      div(class = "brand", span(class = "brand-mark", icon("chart-line")),
          div(span(class = "brand-name", "Lactate · WBC"), span(class = "brand-caption", "轨迹亚型研究工具"))),
      span(class = "version-badge", "研究版 1.0")),
    tags$main(
      div(class = "hero", div(class = "eyebrow", "FIRST-DAY SUBPHENOTYPE CLASSIFIER"),
        tags$h1("乳酸与 WBC 轨迹分型"),
        tags$p("输入入 ICU 后首 24 小时内的首次有效测量值，估计五类轨迹的归属概率。"),
        div(class = "hero-facts", span(tags$strong("15"), " 项指标"),
            span(tags$strong("5"), " 类轨迹"), span(tags$strong("24 h"), " 输入时间窗"))),
      div(class = "workspace-grid",
        tags$section(class = "input-card card",
          div(class = "card-heading", div(tags$h2("临床指标"), tags$p("已预填虚构示例，可直接修改。请按标注单位输入。")),
              div(class = "toolbar", actionButton("demo", "填入演示值", class = "btn-quiet"),
                  actionButton("reset", "清空", class = "btn-quiet"))),
          input_section("01", "基本信息与核心指标", "年龄与首日首次乳酸、白细胞计数", c("age", "lactate", "wbc")),
          input_section("02", "生命体征", "首日首次有效测量值", c("heart_rate", "map", "respiratory_rate", "spo2")),
          input_section("03", "实验室指标", "请留意血红蛋白、胆红素和血糖的单位", c("platelets", "hemoglobin", "bilirubin_total", "ast", "glucose", "potassium", "chloride", "bicarbonate")),
          div(class = "form-footer", checkboxInput("allow_missing", "允许按开发队列中位数填补缺失指标", FALSE),
              tags$p(class = "muted small-text", "使用填补时，结果中会列出指标及实际填补值。"),
              uiOutput("input_status"),
              actionButton("predict", tagList("计算分型概率", icon("arrow-right")), class = "btn-primary predict-button"),
              div(id = "stale_notice", class = "stale-notice", role = "status", "输入已改变，请重新计算。"),
              uiOutput("error_message", `aria-live` = "polite"))),
        tags$aside(class = "result-column",
          div(class = "card result-card", div(class = "card-heading", tags$h2("分型结果"), span(class = "tiny-label", "MODEL OUTPUT")),
              uiOutput("result", `aria-live` = "polite")),
          div(class = "card context-card", tags$h3("如何使用结果"),
              tags$p("显示的是五类参考轨迹的归属概率。预测类别取概率最高的一类。"),
              tags$p("该概率不表示死亡风险，也不是诊断确证概率。"),
              tags$details(tags$summary("模型与验证信息"),
                tags$p("冻结的多项 LASSO 筛选后随机森林，版本 2026-11-27。输出编号沿用原研究亚型 1–5。"),
                tags$table(class = "validation-table",
                  tags$thead(tags$tr(tags$th("验证"), tags$th("宏平均 AUC"), tags$th("准确率"))),
                  tags$tbody(tags$tr(tags$td("MIMIC-IV 折外"), tags$td("0.848"), tags$td("58.4%")),
                             tags$tr(tags$td("eICU 外部"), tags$td("0.871"), tags$td("57.6%")))),
                tags$p("验证人群为可获得完整 0–72 小时参考轨迹的成人脓毒症 ICU 住院患者。首日按测量时间定义，未证明全部结果在当时均已可见。"),
                tags$p("连续缺失值沿用完整开发集的中位数。随机森林使用原始尺度，不重新标准化或拟合。"))))),
      tags$footer(class = "page-footer", span("研究用途 · 请结合完整临床信息解释"),
                  span("输入仅用于当前会话计算，应用不写入病例记录。")))
  )
)

server <- function(input, output, session) {
  result_state <- reactiveVal(demo_result)
  error_state <- reactiveVal(NULL)
  current_values <- reactive({
    setNames(vapply(bundle$features, function(field) {
      value <- input[[field]]
      if (is.null(value) || length(value) == 0L) NA_real_ else as.numeric(value)
    }, numeric(1)), bundle$features)
  })
  observeEvent(list(current_values(), input$allow_missing), {
    result_state(NULL)
    error_state(NULL)
  }, ignoreInit = TRUE, priority = 10)
  observeEvent(input$demo, {
    for (field in bundle$features) updateNumericInput(session, field, value = demo_values[[field]])
    updateCheckboxInput(session, "allow_missing", value = FALSE)
    result_state(NULL)
    error_state(NULL)
  })
  observeEvent(input$reset, {
    for (field in bundle$features) updateNumericInput(session, field, value = "")
    updateCheckboxInput(session, "allow_missing", value = FALSE)
    result_state(NULL)
    error_state(NULL)
  })
  observeEvent(input$predict, {
    values <- current_values()
    problem <- check_form(values, input$allow_missing)
    error_state(problem)
    result_state(NULL)
    if (!is.null(problem)) return()
    p <- as.numeric(predict_probabilities(bundle, as.data.frame(as.list(values)))[1, ])
    result_state(list(probability = p, subtype = which.max(p), missing = names(values)[is.na(values)],
                      demo = identical(values, demo_values)))
    session$sendCustomMessage("predictionReady", list())
  })
  output$input_status <- renderUI({
    n <- sum(!is.na(current_values()))
    div(class = "input-status", span(paste0("已填写 ", n, " / 15 项")),
        if (identical(current_values(), demo_values)) span(class = "demo-tag", "虚构演示数据"))
  })
  output$error_message <- renderUI({
    if (!is.null(error_state())) div(class = "form-error", role = "alert", error_state())
  })
  output$result <- renderUI({
    answer <- result_state()
    if (is.null(answer)) return(div(class = "empty-result",
      div(class = "empty-chart", `aria-hidden` = "true", lapply(c(.32, .68, .48, .86, .58), function(x)
        span(style = sprintf("transform:scaleY(%s)", x)))),
      tags$h3("等待输入"), tags$p("填写左侧指标后，点击计算。"),
      tags$p(class = "muted", "也可以先填入虚构演示值，查看结果样式。")))
    p <- answer$probability
    g <- answer$subtype
    tagList(
      div(class = "prediction-summary", span(class = "overline", "预测归属"),
          div(class = "winner", tags$h3(paste("亚型", g)),
              div(class = "winning-probability", sprintf("%.1f%%", 100 * p[g]))),
          tags$p("该类模型预测概率"),
          if (answer$demo) div(class = "demo-tag", "当前结果来自虚构演示值")),
      div(class = "distribution", tags$h3("五类概率分布"),
          lapply(1:5, function(k) div(class = paste("probability-row", if (k == g) "selected" else ""),
            div(class = "probability-label", span(paste("亚型", k)), tags$strong(sprintf("%.2f%%", 100 * p[k]))),
            div(class = "probability-track", role = "img", `aria-label` = sprintf("亚型 %s 概率 %.2f%%", k, 100 * p[k]),
                div(class = "probability-fill", style = sprintf("background:%s;transform:scaleX(%.12f)", colors[k], p[k]))))),
          tags$p(class = "muted small-text", "概率按同一模型计算，显示值因四舍五入可能略有差异。")),
      if (length(answer$missing)) div(class = "imputation-note", tags$strong(paste0("已填补 ", length(answer$missing), " 项缺失指标")),
        tags$ul(lapply(answer$missing, function(field) {
          row <- fields[match(field, fields$field), ]
          tags$li(paste(row$label, format(bundle$medians[[field]], trim = TRUE), row$unit))
        }))) else div(class = "complete-note", "15 项指标完整，本次未使用缺失填补。")
    )
  })
}

shinyApp(ui, server)
