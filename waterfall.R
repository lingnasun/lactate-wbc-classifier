library(ggplot2)

waterfall <- function(case, k) {
  x <- case$x
  names(x) <- labels[features, "en"]
  s <- matrix(case$phi[, k], nrow = 1, dimnames = list(NULL, names(x)))
  obj <- shapviz::shapviz(s, X = x, baseline = baseline[k])
  plot <- shapviz::sv_waterfall(obj, max_display = 7, fill_colors = c("#DB810C", "#852152"),
    format_shap = function(z) sprintf("%.3f", z), annotation_size = 3.0,
    format_feat = function(z) as.character(unlist(z)), size = 8, min.size = 6)
  plot$data$label[rownames(plot$data) == "other"] <- labels["other", "en"]
  # Keep small contributions legible even if the arrow cannot fit the label.
  plot$layers[[1]]$aes_params$colour <- NA
  d <- plot$data
  limits <- range(d$from, d$to)
  inside <- abs(d$S) > .20 * diff(limits)
  left <- (d$from + d$to) / 2 > mean(limits)
  edge <- ifelse(left, pmin(d$from, d$to), pmax(d$from, d$to))
  plot$layers[[2]] <- annotate("text", y = d$i, x = ifelse(inside, (d$from + d$to) / 2, edge),
             hjust = ifelse(inside, .5, ifelse(left, 1.12, -.12)),
             label = ifelse(abs(d$S) < .0005, sprintf("%+.2g", d$S), sprintf("%+.3f", d$S)), size = 2.95,
             colour = ifelse(inside, "white", ifelse(d$S > 0, "#A85C00", "#852152")))
  plot <- plot + labs(x = sprintf("%s (T%d)", labels["axis", "en"], k)) +
    theme(panel.grid.major.x = element_line(colour = "#E6EAF1", linewidth = .32),
          panel.grid.major.y = element_blank(), axis.line.x = element_line(colour = "#9FAABA"),
          axis.ticks.x = element_blank(), axis.title.x = element_text(size = 9),
          axis.text = element_text(size = 8.5, colour = "#233149"),
          plot.margin = margin(2, 31, 3, 2))
  svg <- svglite::stringSVG(print(plot), width = 5.55, height = 2.56,
                            standalone = FALSE, fix_text_size = FALSE)
  HTML(gsub("cp([A-Za-z0-9_=-]+)", paste0("cp", k, "_\\1"), svg))
}

