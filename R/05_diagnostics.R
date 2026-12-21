# =============================================================================
# 05_diagnostics.R
# Check the assumptions of Model 1 and Model 2 (Part D), following
# docs/03_assume.md. Raw outputs only; no row is removed from the main models.
#
# Input    : output/models.rds, data/processed/qol_clean.rds
# Outputs  : output/tables/diag_*.csv, output/figures/05-08_*.png
# Run      : from the project root, with  Rscript R/05_diagnostics.R
# Packages : dplyr, tidyr, ggplot2, patchwork, ragg, broom, car, lmtest
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(patchwork)
})

if (!file.exists("output/models.rds")) {
  stop("Run from the project root, after R/04_models.R.")
}

qol_clean <- readRDS("data/processed/qol_clean.rds")
fitted_models <- readRDS("output/models.rds")
models <- list("Model 1" = fitted_models$model_1,
               "Model 2" = fitted_models$model_2)
n <- nrow(qol_clean)

# Rows whose qol was cut off at 100 in the simulation (sensitivity check)
ceiling_ids <- c(7, 116, 127, 342)
stopifnot(identical(as.numeric(qol_clean$id[qol_clean$qol == 100]),
                    ceiling_ids))

save_table <- function(data, name) {
  write.csv(data, file.path("output/tables", name), row.names = FALSE)
}


# 1. Multicollinearity --------------------------------------------------------

vif_rows <- function(model, label) {
  v <- car::vif(model)
  data.frame(model = label, term = names(v), vif = unname(v), flag = v > 10,
             row.names = NULL)
}

# An interaction raises VIF by construction, so Model 1 is the one judged.
# Model 2 is shown with activity centred, which leaves the interaction unchanged.
centred <- mutate(qol_clean,
                  phys_activity = phys_activity - mean(phys_activity))
vif_table <- bind_rows(
  vif_rows(models[["Model 1"]], "Model 1"),
  suppressMessages(vif_rows(
    lm(formula(models[["Model 2"]]), data = centred),
    "Model 2, activity centred"
  ))
)
save_table(vif_table, "diag_vif.csv")


# 2. Normality and equal-variance tests ---------------------------------------

test_table <- lapply(names(models), \(m) {
  sw <- shapiro.test(resid(models[[m]]))
  bp <- lmtest::bptest(models[[m]])  # studentised version, the default
  data.frame(
    model = m, test = c("Shapiro-Wilk", "Breusch-Pagan"),
    statistic = c(sw$statistic, bp$statistic), df = c(NA, bp$parameter),
    p = c(sw$p.value, bp$p.value), row.names = NULL
  )
}) |>
  bind_rows()
save_table(test_table, "diag_tests.csv")


# 3. Influence ----------------------------------------------------------------

# p counts the coefficients including the intercept
cutoffs <- lapply(names(models), \(m) {
  p <- length(coef(models[[m]]))
  data.frame(model = m, p = p, cook = 4 / n, dfbetas = 2 / sqrt(n),
             leverage = 2 * p / n)
}) |>
  bind_rows()

influence_values <- lapply(names(models), \(m) {
  fit <- models[[m]]
  cut <- cutoffs[cutoffs$model == m, ]
  dfb <- dfbetas(fit)
  over <- abs(dfb) > cut$dfbetas
  data.frame(
    model = m, id = qol_clean$id,
    cook = cooks.distance(fit), leverage = hatvalues(fit), dfb,
    flag_cook = cooks.distance(fit) > cut$cook,
    flag_leverage = hatvalues(fit) > cut$leverage,
    flag_dfbetas = rowSums(over) > 0,
    dfbetas_terms = apply(over, 1, \(z) paste(colnames(dfb)[z],
                                              collapse = "; ")),
    row.names = NULL, check.names = FALSE
  )
}) |>
  bind_rows()

# One row per flagged id, with the breaches in each model
flagged <- influence_values |>
  mutate(model = recode_values(model, "Model 1" ~ "m1", "Model 2" ~ "m2")) |>
  select(model, id, cook = flag_cook, leverage = flag_leverage,
         dfbetas = flag_dfbetas, dfbetas_terms) |>
  pivot_wider(names_from = model, names_glue = "{model}_{.value}",
              values_from = c(cook, leverage, dfbetas, dfbetas_terms)) |>
  mutate(
    n_breaches = m1_cook + m1_leverage + m1_dfbetas +
      m2_cook + m2_leverage + m2_dfbetas,
    ceiling_row = id %in% ceiling_ids
  ) |>
  filter(n_breaches > 0) |>
  left_join(qol_clean, by = "id") |>
  arrange(desc(n_breaches), id)

flag_counts <- influence_values |>
  summarise(n_cook = sum(flag_cook), n_leverage = sum(flag_leverage),
            n_dfbetas = sum(flag_dfbetas),
            n_any = sum(flag_cook | flag_leverage | flag_dfbetas),
            max_cook = max(cook), id_max_cook = id[which.max(cook)],
            max_leverage = max(leverage), .by = model)

save_table(cutoffs, "diag_cutoffs.csv")
save_table(influence_values, "diag_influence_values.csv")
save_table(flagged, "diag_flagged_ids.csv")
save_table(flag_counts, "diag_flag_counts.csv")


# 4. Sensitivity --------------------------------------------------------------

refit <- function(drop_ids, label) {
  d <- filter(qol_clean, !id %in% drop_ids)
  lapply(names(models), \(m) {
    broom::tidy(lm(formula(models[[m]]), data = d), conf.int = TRUE) |>
      transmute(model = m, data = label, n = nrow(d), term, b = estimate,
                ci_low = conf.low, ci_high = conf.high, p = p.value)
  }) |>
    bind_rows()
}

side_by_side <- function(reduced_ids, reduced_label) {
  bind_rows(refit(integer(0), "full"), refit(reduced_ids, reduced_label)) |>
    pivot_wider(names_from = data, values_from = c(n, b, ci_low, ci_high, p),
                names_glue = "{data}_{.value}", names_vary = "slowest")
}

sensitivity <- side_by_side(ceiling_ids, "no_ceiling")
save_table(sensitivity, "diag_sensitivity.csv")

# Remedy planned in docs/03_assume.md for unequal variance: HC3 standard errors.
# The variance looks equal here, so this shows whether the conclusions would hold
# without that assumption. The coefficients themselves do not change.
robust <- lapply(names(models), \(m) {
  fit <- models[[m]]
  usual <- summary(fit)$coefficients
  hc3_se <- sqrt(diag(car::hccm(fit, type = "hc3")))
  t_crit <- qt(0.975, df.residual(fit))
  data.frame(
    model = m, term = rownames(usual), b = usual[, "Estimate"],
    usual_se = usual[, "Std. Error"], usual_p = usual[, "Pr(>|t|)"],
    hc3_se = hc3_se,
    hc3_ci_low = usual[, "Estimate"] - t_crit * hc3_se,
    hc3_ci_high = usual[, "Estimate"] + t_crit * hc3_se,
    hc3_p = 2 * pt(-abs(usual[, "Estimate"] / hc3_se), df.residual(fit)),
    row.names = NULL
  )
}) |>
  bind_rows() |>
  mutate(se_change_percent = 100 * (hc3_se - usual_se) / usual_se)
save_table(robust, "diag_robust.csv")

# CAUTION ONLY. Removing every flagged point deletes the people who fit least
# well, which makes residuals and p-values look better than they should.
caution <- side_by_side(flagged$id, "no_flagged")
save_table(caution, "diag_caution_no_flagged.csv")


# 5. Figures ------------------------------------------------------------------

blue     <- "#257de0"
group_colours <- c("not obese" = blue, "obese" = "#f47230")
group_shapes  <- c("not obese" = 16, "obese" = 17)
ink      <- "#191919"
ink_soft <- "#666666"

theme_set(
  theme_minimal(base_size = 11) +
    theme(
      text = element_text(colour = ink),
      axis.text = element_text(colour = ink_soft),
      axis.title = element_text(colour = ink_soft),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = "#ebebeb", linewidth = 0.3),
      plot.background = element_rect(fill = "white", colour = NA),
      legend.position = "none"
    )
)

save_figure <- function(plot, name, width, height) {
  ggsave(file.path("output/figures", name), plot, width = width,
         height = height, dpi = 300, device = ragg::agg_png)
}

plot_residuals <- function(d, x, x_label, y = "residual",
                           y_label = "Residual") {
  p <- ggplot(d, aes(.data[[x]], .data[[y]])) +
    geom_point(colour = blue, alpha = 0.35, size = 1.2) +
    geom_smooth(method = "loess", formula = y ~ x, colour = ink,
                fill = "#9c9c9c", alpha = 0.25, linewidth = 0.8) +
    labs(x = x_label, y = y_label)
  if (y == "residual") {
    p <- p + geom_hline(yintercept = 0, linetype = "dashed", colour = ink_soft)
  }
  p
}

for (m in names(models)) {
  fit <- models[[m]]
  tag <- sub("Model ", "m", m)
  d <- qol_clean |>
    mutate(fitted = fitted(fit), residual = resid(fit),
           std_residual = rstandard(fit),
           root_abs = sqrt(abs(std_residual)))

  # Linearity, equal variance and row order
  p_group <- ggplot(d, aes(obesity, residual, colour = obesity)) +
    geom_hline(yintercept = 0, linetype = "dashed", colour = ink_soft) +
    geom_point(aes(shape = obesity), alpha = 0.3, size = 1.2,
               position = position_jitter(width = 0.18, height = 0, seed = 1)) +
    geom_boxplot(width = 0.5, fill = NA, outliers = FALSE) +
    scale_colour_manual(values = group_colours) +
    scale_shape_manual(values = group_shapes) +
    labs(x = NULL, y = "Residual")
  fig <- plot_residuals(d, "fitted", "Fitted value") +
    plot_residuals(d, "years_working", "Years working") +
    plot_residuals(d, "phys_activity", "Physical activity (0-10)") +
    plot_residuals(d, "fitted", "Fitted value", "root_abs",
                   "Root |standardised residual|") +
    p_group +
    plot_residuals(d, "id", "Row order (id)") +
    plot_layout(ncol = 3) +
    plot_annotation(title = paste(m, "residuals"),
                    caption = "Curve: loess with 95% confidence band")
  save_figure(fig, sprintf("05_%s_residuals.png", tag), 10, 6.2)

  # Normality
  p_hist <- ggplot(d, aes(residual)) +
    geom_histogram(aes(y = after_stat(density)), binwidth = 4, boundary = 0,
                   fill = blue, colour = "white", linewidth = 0.4) +
    stat_function(fun = dnorm, args = list(mean = 0, sd = sd(d$residual)),
                  colour = ink, linewidth = 0.7) +
    scale_y_continuous(expand = expansion(mult = c(0, 0.05))) +
    labs(x = "Residual", y = "Density")
  p_box <- ggplot(d, aes("", residual)) +
    geom_boxplot(width = 0.4, colour = blue, outlier.alpha = 0.6) +
    labs(x = NULL, y = "Residual")
  p_qq <- ggplot(d, aes(sample = std_residual)) +
    geom_qq(colour = blue, alpha = 0.4, size = 1.2) +
    geom_abline(colour = ink, linewidth = 0.6) +
    labs(x = "Theoretical quantile", y = "Standardised residual")
  fig <- p_hist + p_box + p_qq + plot_layout(widths = c(2, 1, 2)) +
    plot_annotation(title = paste(m, "normality of residuals"),
                    caption = "Black curve and line: normal distribution")
  save_figure(fig, sprintf("06_%s_normality.png", tag), 10, 3.8)

  # Cook's distance and leverage; the three largest values are labelled
  cut <- cutoffs[cutoffs$model == m, ]
  inf <- filter(influence_values, model == m)
  plot_influence <- function(y, limit, y_label) {
    ggplot(inf, aes(id, .data[[y]])) +
      geom_segment(aes(xend = id, yend = 0), colour = blue, linewidth = 0.35) +
      geom_hline(yintercept = limit, linetype = "dashed", colour = ink) +
      geom_text(data = slice_max(inf, .data[[y]], n = 3, with_ties = FALSE),
                aes(label = id), vjust = -0.4, size = 3, colour = ink) +
      scale_y_continuous(expand = expansion(mult = c(0, 0.08))) +
      labs(x = "Row id", y = y_label)
  }
  fig <- plot_influence("cook", cut$cook, "Cook's distance") +
    plot_influence("leverage", cut$leverage, "Leverage") +
    plot_annotation(title = paste(m, "influence"),
                    caption = "Dashed line: cut-off. Labels: largest three ids")
  save_figure(fig, sprintf("07_%s_influence.png", tag), 10, 3.8)

  # DFBETAS, one panel per coefficient
  terms <- names(coef(fit))
  dfb_long <- inf |>
    select(id, all_of(terms)) |>
    pivot_longer(-id, names_to = "term", values_to = "dfbetas") |>
    mutate(term = factor(term, levels = terms))
  fig <- ggplot(dfb_long, aes(id, dfbetas)) +
    geom_segment(aes(xend = id, yend = 0), colour = blue, linewidth = 0.3) +
    geom_hline(yintercept = c(-1, 1) * cut$dfbetas, linetype = "dashed",
               colour = ink, linewidth = 0.4) +
    facet_wrap(~ term, ncol = 3) +
    labs(x = "Row id", y = "DFBETAS", title = paste(m, "DFBETAS"),
         caption = "Dashed lines: cut-offs")
  save_figure(fig, sprintf("08_%s_dfbetas.png", tag), 10, 5.2)
}


# 6. Print --------------------------------------------------------------------

options(width = 170, digits = 4)
show_table <- function(title, x) {
  cat("\n", title, "\n", sep = "")
  print(as.data.frame(x), row.names = FALSE)
}
show_table("VIF", vif_table)
show_table("Tests", test_table)
show_table("Cut-offs", cutoffs)
show_table("Flag counts", flag_counts)
show_table("Flagged ids", select(flagged, id, qol, years_working,
                                 phys_activity, obesity, m1_cook, m1_leverage,
                                 m1_dfbetas, m2_cook, m2_leverage, m2_dfbetas,
                                 n_breaches, ceiling_row))
show_table("Sensitivity: without the 4 ceiling rows", sensitivity)
show_table("Remedy: robust (HC3) standard errors", robust)
show_table("Caution only: without every flagged row", caution)
cat("\nIndependence: each row is a different simulated person, drawn separately,",
    "with no\nrepeated measurements or clusters, so the errors are independent",
    "by design.\n")
