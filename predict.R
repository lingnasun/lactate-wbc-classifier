library(ranger)
bundle <- readRDS("model/classifier.rds")
features <- bundle$features
background <- readRDS("model/shap_bg.rds")

predict_probabilities <- function(object, newdata) {
  p <- predict(object, data = newdata, num.threads = 1L)$predictions
  p[, as.character(1:5), drop = FALSE]
}
baseline <- colMeans(predict_probabilities(bundle$forest, background))

check_form <- function(x, allow_missing) {
  if (all(is.na(x))) return("empty")
  if (any(is.infinite(x))) return("finite")
  if (any(x < 0, na.rm = TRUE)) return("negative")
  if (isTRUE(x["age"] < 18)) return("adult")
  if (isTRUE(x["spo2"] > 100)) return("saturation")
  if (anyNA(x) && !isTRUE(allow_missing)) return("missing")
}

explain_case <- function(x) {
  missing <- names(x)[is.na(x)]
  x[missing] <- bundle$medians[missing]
  row <- as.data.frame(as.list(x))
  # Collect fastshap's sampled rows once, then score the forest in one batch.
  simulate <- function(score, k = NULL) {
    withr::with_seed(20261127, fastshap::explain(
      bundle$forest, X = background, newdata = row, pred_wrapper = score,
      nsim = 50, adjust = !is.null(k), baseline = baseline[k]
    ))[1, ]
  }
  key <- function(x) digest::digest(x, algo = "xxhash64")
  samples <- list()
  simulate(function(object, newdata) {
    samples[[key(newdata)]] <<- newdata
    seq_len(nrow(newdata))
  })
  samples[[key(row)]] <- row
  batch <- do.call(rbind, unname(samples))
  scores <- predict_probabilities(bundle$forest, batch)
  index <- split(seq_len(nrow(batch)), rep(names(samples), vapply(samples, nrow, integer(1))))
  p <- scores[index[[key(row)]], ]
  phi <- vapply(1:5, function(k) {
    simulate(function(object, newdata) scores[index[[key(newdata)]], k], k)
  }, numeric(length(x)))
  list(x = row, p = p, winner = which.max(p), missing = missing, phi = phi)
}
