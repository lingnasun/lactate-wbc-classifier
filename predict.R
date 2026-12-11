# Inference only: the saved forest and training medians are frozen.
load_classifier <- function(path = "model/classifier.rds") {
  bundle <- readRDS(path)
  stopifnot(identical(bundle$schema_version, 1L), length(bundle$features) == 15L,
            identical(bundle$features, names(bundle$medians)),
            identical(bundle$features, bundle$forest$independent.variable.names),
            identical(as.character(bundle$forest$levels), as.character(1:5)),
            inherits(bundle$forest, "ranger.forest"), all(is.finite(bundle$medians)))
  bundle
}

predict_probabilities <- function(bundle, values) {
  if (!is.data.frame(values) || !identical(names(values), bundle$features))
    stop("预测输入列与冻结模型不一致。")
  if (!nrow(values) || !all(vapply(values, is.numeric, logical(1))))
    stop("预测输入必须是非空数值数据框。")
  if (any(vapply(values, function(x) any(is.infinite(x)), logical(1))))
    stop("输入中含有无穷值。")
  for (field in bundle$features) values[[field]][is.na(values[[field]])] <- bundle$medians[[field]]
  p <- stats::predict(bundle$forest, data = values, num.threads = 1L)$predictions
  p <- p[, as.character(1:5), drop = FALSE]
  if (any(!is.finite(p)) || any(p < 0 | p > 1) || max(abs(rowSums(p) - 1)) > 1e-10)
    stop("模型返回了无效概率。")
  p
}

check_form <- function(values, allow_missing) {
  if (!is.numeric(values) || is.null(names(values))) stop("表单必须提供具名数值。")
  if (all(is.na(values))) return("请先填写指标，或使用演示值体验。")
  if (any(is.infinite(values))) return("请填写有限数值。")
  if (any(values < 0, na.rm = TRUE)) return("指标不能为负数，请检查输入与单位。")
  if (!is.na(values[["age"]]) && values[["age"]] < 18) return("本工具适用于年龄不低于 18 岁的成人。")
  if (!is.na(values[["spo2"]]) && values[["spo2"]] > 100) return("SpO₂ 应填写 0–100 之间的百分数。")
  if (anyNA(values) && !isTRUE(allow_missing)) return("还有指标未填写。请补齐，或明确勾选允许填补缺失指标。")
  NULL
}
