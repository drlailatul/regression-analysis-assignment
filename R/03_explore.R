# =============================================================================
# 03_explore.R
# Exploratory data analysis for Dataset 1 (Part B). Raw outputs only.
# Unusual features are flagged; no value is changed or removed.
#
# Input    : data/processed/qol_clean.rds
# Outputs  : output/tables/*.csv, output/figures/*.png
# Run      : from the project root, with  Rscript R/03_explore.R
# Packages : dplyr, tidyr, ggplot2, patchwork, ragg
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(patchwork)
})

if (!file.exists("data/processed/qol_clean.rds")) {
  stop("Run from the project root, after R/02_read.R.")
}
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)

qol_clean <- readRDS("data/processed/qol_clean.rds")

cont_vars <- c("qol", "years_working", "phys_activity")
var_labels <- c(
  qol           = "Quality of life (0-100)",
  years_working = "Years working",
  phys_activity = "Physical activity (0-10)"
)
groups <- c(list(overall = qol_clean), split(qol_clean, qol_clean$obesity))

save_table <- function(data, name, row_names = FALSE) {
  write.csv(data, file.path("output/tables", name), row.names = row_names)
}


# 1. Summary statistics -------------------------------------------------------

skewness <- function(x) mean((x - mean(x))^3) / mean((x - mean(x))^2)^1.5

# Tukey's rule: more than 1.5 IQR outside the quartiles
n_outliers <- function(x) {
  fence <- quantile(x, c(0.25, 0.75)) + c(-1.5, 1.5) * IQR(x)
  sum(x < fence[1] | x > fence[2])
}

summary_continuous <- lapply(names(groups), \(g) {
  lapply(cont_vars, \(v) {
    x <- groups[[g]][[v]]
    data.frame(
      variable = v, group = g, n = length(x), mean = mean(x), sd = sd(x),
      median = median(x), q1 = quantile(x, 0.25), q3 = quantile(x, 0.75),
      iqr = IQR(x), min = min(x), max = max(x), skewness = skewness(x),
      n_outliers = n_outliers(x), row.names = NULL
    )
  }) |> bind_rows()
}) |>
  bind_rows() |>
  arrange(match(variable, cont_vars)) |>
  mutate(across(where(is.double), \(x) round(x, 2)))

summary_obesity <- qol_clean |>
  count(obesity) |>
  mutate(percent = round(100 * n / sum(n), 2))

save_table(summary_continuous, "summary_continuous.csv")
save_table(summary_obesity, "summary_obesity.csv")


# 2. Curvature ----------------------------------------------------------------

# Largest vertical distance between a loess curve and a straight line, over the
# middle 90% of x (loess is unstable at the extremes). Descriptive, not a test.
max_curvature <- function(data, x, y = "qol") {
  d <- data.frame(x = data[[x]], y = data[[y]])
  grid <- data.frame(
    x = seq(quantile(d$x, 0.05), quantile(d$x, 0.95), length.out = 100)
  )
  gap <- predict(loess(y ~ x, d), grid) - predict(lm(y ~ x, d), grid)
  max(abs(gap))
}

curvature <- expand_grid(group = names(groups), x = cont_vars[-1]) |>
  rowwise() |>
  mutate(max_gap_qol = round(max_curvature(groups[[group]], x), 2)) |>
  ungroup()
save_table(curvature, "curvature.csv")


# 3. Correlations -------------------------------------------------------------

# Pearson is reported. The variables are continuous and only mildly skewed, no
# extreme outliers are present and the loess curves stay close to straight
# lines, so a linear measure is suitable. It also matches the linear models.
# Spearman is kept as a check: similar values support the choice.
strength <- function(r) {
  case_when(abs(r) < 0.3 ~ "weak", abs(r) < 0.5 ~ "moderate", TRUE ~ "strong")
}

pairs <- combn(cont_vars, 2, simplify = FALSE)
correlation_pairs <- lapply(names(groups), \(g) {
  d <- groups[[g]]
  lapply(pairs, \(p) {
    test <- cor.test(d[[p[1]]], d[[p[2]]])
    data.frame(
      group = g, x = p[1], y = p[2], n = nrow(d),
      pearson = unname(test$estimate),
      ci_low = test$conf.int[1], ci_high = test$conf.int[2],
      strength = strength(unname(test$estimate)),
      spearman = cor(d[[p[1]]], d[[p[2]]], method = "spearman")
    )
  }) |> bind_rows()
}) |>
  bind_rows() |>
  mutate(across(where(is.double), \(x) round(x, 3)))

correlation_matrix <- round(cor(qol_clean[cont_vars]), 3)
save_table(correlation_matrix, "correlation_matrix.csv", row_names = TRUE)
save_table(correlation_pairs, "correlation_pairs.csv")


# 4. Cases per predictor ------------------------------------------------------

# Green (1991): n >= 50 + 8m to test the overall model and n >= 104 + m to test
# single coefficients (m = predictors), for medium-sized effects. A small
# interaction needs more people than these rules suggest.
n_total <- nrow(qol_clean)
sample_size <- data.frame(model = c("Model 1", "Model 2"), m = c(3, 4)) |>
  mutate(
    n = n_total,
    cases_per_predictor = n / m,
    needed_overall = 50 + 8 * m,
    needed_coefficients = 104 + m,
    enough = n >= pmax(needed_overall, needed_coefficients)
  )
save_table(sample_size, "sample_size.csv")


# 5. Figures ------------------------------------------------------------------

# Blue and orange stay distinct under common forms of colour blindness. Point
# shape repeats the grouping, so it never depends on colour alone.
group_colours <- c("not obese" = "#257de0", "obese" = "#f47230")
group_shapes  <- c("not obese" = 16, "obese" = 17)
ink           <- "#191919"
ink_soft      <- "#666666"

theme_set(
  theme_minimal(base_size = 11) +
    theme(
      text = element_text(colour = ink),
      axis.text = element_text(colour = ink_soft),
      axis.title = element_text(colour = ink_soft),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = "#ebebeb", linewidth = 0.3),
      plot.background = element_rect(fill = "white", colour = NA),
      legend.position = "top"
    )
)

save_figure <- function(plot, name, width, height) {
  ggsave(file.path("output/figures", name), plot, width = width,
         height = height, dpi = 300, device = ragg::agg_png)
}

plot_histogram <- function(var, binwidth) {
  ggplot(qol_clean, aes(.data[[var]])) +
    geom_histogram(binwidth = binwidth, boundary = 0, fill = "#257de0",
                   colour = "white", linewidth = 0.4) +
    geom_vline(xintercept = median(qol_clean[[var]]), colour = ink,
               linetype = "dashed", linewidth = 0.5) +
    scale_y_continuous(expand = expansion(mult = c(0, 0.05))) +
    labs(x = var_labels[[var]], y = "Number of people") +
    theme(panel.grid.major.x = element_blank())
}
fig_histograms <- plot_histogram("qol", 5) +
  plot_histogram("years_working", 4) +
  plot_histogram("phys_activity", 1) +
  plot_layout(axis_titles = "collect_y") +
  plot_annotation(caption = "Dashed line: median")
save_figure(fig_histograms, "01_histograms.png", 9, 3.4)

plot_box <- function(var) {
  ggplot(qol_clean, aes(obesity, .data[[var]], colour = obesity)) +
    # Fixed jitter seed, so the figure is identical on every run
    geom_point(aes(shape = obesity), alpha = 0.3, size = 1.2,
               position = position_jitter(width = 0.18, height = 0, seed = 1)) +
    # Outlier symbols are hidden because every point is already drawn
    geom_boxplot(width = 0.5, fill = NA, linewidth = 0.6, outliers = FALSE) +
    scale_colour_manual(values = group_colours) +
    scale_shape_manual(values = group_shapes) +
    labs(x = NULL, y = var_labels[[var]]) +
    theme(legend.position = "none", panel.grid.major.x = element_blank())
}
fig_boxplots <- plot_box("qol") + plot_box("years_working") +
  plot_box("phys_activity")
save_figure(fig_boxplots, "02_boxplots_by_obesity.png", 9, 3.8)

plot_scatter <- function(x) {
  ggplot(qol_clean, aes(.data[[x]], qol, colour = obesity, shape = obesity)) +
    geom_point(alpha = 0.35, size = 1.5) +
    # Dashed loess against the solid line shows any curvature
    geom_smooth(method = "loess", formula = y ~ x, se = FALSE,
                linetype = "dashed", linewidth = 0.5) +
    geom_smooth(aes(fill = obesity), method = "lm", formula = y ~ x,
                alpha = 0.15, linewidth = 1) +
    scale_colour_manual(values = group_colours, name = NULL) +
    scale_fill_manual(values = group_colours, name = NULL) +
    scale_shape_manual(values = group_shapes, name = NULL) +
    labs(x = var_labels[[x]], y = var_labels[["qol"]])
}
fig_scatter <- plot_scatter("years_working") + plot_scatter("phys_activity") +
  plot_layout(guides = "collect", axis_titles = "collect_y") +
  plot_annotation(
    caption = "Solid: fitted line with 95% confidence band. Dashed: loess."
  ) &
  theme(legend.position = "top")
save_figure(fig_scatter, "03_scatter_by_obesity.png", 9.5, 4.6)

fig_bar <- ggplot(summary_obesity, aes(obesity, n, fill = obesity)) +
  geom_col(width = 0.5) +
  geom_text(aes(label = sprintf("%d (%.2f%%)", n, percent)),
            vjust = -0.6, colour = ink, size = 3.6) +
  scale_fill_manual(values = group_colours) +
  scale_y_continuous(expand = expansion(mult = c(0, 0.1))) +
  labs(x = NULL, y = "Number of people") +
  theme(legend.position = "none", panel.grid.major.x = element_blank())
save_figure(fig_bar, "04_obesity_bar.png", 4, 3.8)


# 6. Flags --------------------------------------------------------------------

# Slopes of qol on activity within each group (not adjusted for years working)
slopes <- sapply(groups[-1], \(d) coef(lm(qol ~ phys_activity, d))[[2]])
stats <- function(v, g, col) {
  summary_continuous[[col]][summary_continuous$variable == v &
                              summary_continuous$group == g]
}
skew_overall <- summary_continuous[summary_continuous$group == "overall", ]
obese <- groups[["obese"]]

flags <- tribble(
  ~topic, ~finding,
  "Outliers", sprintf(
    "%d values lie beyond 1.5 IQR, counting overall and within-group checks.",
    sum(summary_continuous$n_outliers)),
  "Ceiling", sprintf(
    "%d people have qol = 100 (cut off in the simulation); %d are obese.",
    sum(qol_clean$qol == 100), sum(obese$qol == 100)),
  "Skewness", paste0(
    "Overall skewness: ",
    paste(sprintf("%s %.2f", skew_overall$variable, skew_overall$skewness),
          collapse = ", "), "."),
  "Group imbalance", sprintf(
    "%d not obese and %d obese (%.1f to 1).", nrow(groups[["not obese"]]),
    nrow(obese), nrow(groups[["not obese"]]) / nrow(obese)),
  "Sparse region", sprintf(
    "Only %d obese people have activity above 7, and %d below 1.",
    sum(obese$phys_activity > 7), sum(obese$phys_activity < 1)),
  "Curvature", sprintf(
    "Largest loess-to-line gap: %.1f qol points overall, %.1f within a group.",
    max(curvature$max_gap_qol[curvature$group == "overall"]),
    max(curvature$max_gap_qol[curvature$group != "overall"])),
  "Covariates differ by group", sprintf(
    "Mean years working: %.1f obese, %.1f not obese.",
    stats("years_working", "obese", "mean"),
    stats("years_working", "not obese", "mean")),
  "Interaction", sprintf(
    "Activity slopes are similar: %.2f not obese, %.2f obese.",
    slopes[["not obese"]], slopes[["obese"]])
)
save_table(flags, "flags.csv")


# 7. Print --------------------------------------------------------------------

options(width = 150)
print(summary_continuous)
print(summary_obesity)
print(correlation_matrix)
print(correlation_pairs)
print(as.data.frame(curvature))
print(sample_size)
print(as.data.frame(flags), right = FALSE)
