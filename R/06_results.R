# =============================================================================
# 06_results.R
# Reader-facing tables and figures (Part E), built from the saved models.
#
# Input    : data/processed/qol_clean.rds, output/models.rds,
#            output/tables/model_*.csv and diag_*.csv
# Outputs  : output/tables/tbl-*.html and .rds, output/figures/fig-*.png,
#            output/captions.csv (label, type, caption and file of each item)
# Run      : from the project root, with  Rscript R/06_results.R
# Packages : dplyr, tidyr, ggplot2, patchwork, ragg, gt, gtsummary, lmtest
#
# The .rds tables are gt objects WITHOUT a title, so that Quarto can add the
# caption from output/captions.csv. The .html files include it.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(patchwork)
  library(gt)
  library(gtsummary)
})

if (!file.exists("output/tables/diag_sensitivity.csv")) {
  stop("Run from the project root, after R/05_diagnostics.R.")
}


# 1. Reload and check ---------------------------------------------------------

qol_clean <- readRDS("data/processed/qol_clean.rds")
fitted_models <- readRDS("output/models.rds")
crude <- fitted_models$crude
m1 <- fitted_models$model_1
m2 <- fitted_models$model_2
models <- list("Model 1" = m1, "Model 2" = m2)

read_table <- function(name) {
  read.csv(file.path("output/tables", name), check.names = FALSE)
}
adjusted    <- read_table("model_adjusted.csv")
slopes      <- read_table("model_activity_slopes.csv")
gaps        <- read_table("model_obesity_gap.csv")
truth       <- read_table("model_truth_comparison.csv")
crossval    <- read_table("model_crossval.csv")
contribution <- read_table("model_r2_contribution.csv")
influence   <- read_table("diag_influence_values.csv")
flagged     <- read_table("diag_flagged_ids.csv")
flag_counts <- read_table("diag_flag_counts.csv")
sensitivity <- read_table("diag_sensitivity.csv")
robust      <- read_table("diag_robust.csv")
cutoffs     <- read_table("diag_cutoffs.csv")
vif_table   <- read_table("diag_vif.csv")
tests       <- read_table("diag_tests.csv")

# Stop if the saved tables and the saved models are out of step
int_term <- "phys_activity:obesityobese"
stopifnot(
  isTRUE(all.equal(adjusted$b, unname(c(coef(m1), coef(m2))))),
  isTRUE(all.equal(tests$p[tests$test == "Shapiro-Wilk"],
                   unname(sapply(models, \(m) {
                     shapiro.test(resid(m))$p.value
                   })))),
  isTRUE(all.equal(tests$p[tests$test == "Breusch-Pagan"],
                   unname(sapply(models, \(m) {
                     lmtest::bptest(m)$p.value
                   })))),
  isTRUE(all.equal(influence$cook,
                   unname(c(cooks.distance(m1), cooks.distance(m2))))),
  # Headline numbers as reported in the previous step
  round(summary(m1)$r.squared, 3) == 0.305,
  round(adjusted$p[adjusted$term == int_term], 2) == 0.44,
  nrow(flagged) == 98,
  fitted_models$final_model == "Model 1"
)


# 2. Helpers ------------------------------------------------------------------

term_labels <- c(
  "(Intercept)" = "Intercept",
  years_working = "Years working",
  phys_activity = "Physical activity",
  obesityobese  = "Obese",
  "phys_activity:obesityobese" = "Physical activity \u00d7 obese",
  sigma = "Residual SD"
)
ref_note <- "Reference category for obesity: not obese."
ceiling_note <- paste("Ceiling rows: ids 7, 116, 127 and 342, whose QoL was cut",
                      "off at 100 in the simulation.")

minus <- function(x) gsub("-", "\u2212", x, fixed = TRUE)
num   <- function(x, digits = 2) minus(sprintf("%.*f", digits, x))
ci    <- function(lo, hi, digits = 2) {
  paste0(num(lo, digits), ", ", num(hi, digits))
}
pval  <- function(p) style_pvalue(p, digits = 3)

captions <- data.frame()
register <- function(label, type, caption, file) {
  captions <<- rbind(captions, data.frame(label, type, caption, file))
}

save_table <- function(tbl, label, caption) {
  tbl <- tbl |>
    tab_options(table.font.size = px(14), data_row.padding = px(4),
                table.align = "left", column_labels.font.weight = "bold")
  saveRDS(tbl, file.path("output/tables", paste0(label, ".rds")))
  tbl |>
    tab_header(title = md(sprintf("**%s.** %s", label, caption))) |>
    opt_align_table_header("left") |>
    tab_options(heading.title.font.size = px(15)) |>
    gtsave(paste0(label, ".html"), path = "output/tables")
  register(label, "table", caption, paste0("output/tables/", label, ".rds"))
}


# 3. Tables -------------------------------------------------------------------

## tbl-descriptive

# R's default quartiles, so the values match R/03_explore.R (gtsummary's own
# quartiles use a different definition)
lower_q <- function(x) unname(quantile(x, 0.25))
upper_q <- function(x) unname(quantile(x, 0.75))

descriptive <- qol_clean |>
  select(-id) |>
  tbl_summary(
    by = obesity,
    type = all_continuous() ~ "continuous2",
    statistic = all_continuous() ~ c("{mean} ({sd})",
                                     "{median} ({lower_q} to {upper_q})"),
    digits = all_continuous() ~ 1,
    label = list(qol ~ "Quality of life (0-100)",
                 years_working ~ "Years working",
                 phys_activity ~ "Physical activity (0-10)")
  ) |>
  add_overall() |>
  add_p(test = all_continuous() ~ "t.test",
        pvalue_fun = label_style_pvalue(digits = 3)) |>
  modify_table_body(\(x) {
    mutate(x, label = ifelse(grepl("lower_q", label), "Median (IQR)", label))
  }) |>
  modify_header(
    label ~ "**Characteristic**",
    stat_0 ~ "**Overall**<br>n = {N} (100%)",
    all_stat_cols(stat_0 = FALSE) ~
      "**{ifelse(level == 'obese', 'Obese', 'Not obese')}**<br>n = {n} ({style_percent(p, digits = 2)}%)",
    p.value ~ "**p**"
  ) |>
  modify_footnote_header("IQR is shown as lower to upper quartile.",
                         columns = all_stat_cols()) |>
  modify_footnote_header("Welch two-sample t-test, obese vs not obese.",
                         columns = p.value)
save_table(
  as_gt(descriptive) |>
    cols_width(label ~ px(190), starts_with("stat_") ~ px(160)),
  "tbl-descriptive",
  paste("Characteristics of the 400 simulated working adults, overall and by",
        "obesity group.")
)

# The same p-values, saved for use in the report text
group_vars <- c("qol", "years_working", "phys_activity")
write.csv(
  data.frame(variable = group_vars, p = sapply(group_vars, \(v) {
    t.test(reformulate("obesity", v), data = qol_clean)$p.value
  })),
  "output/tables/group_tests.csv", row.names = FALSE
)

## tbl-correlation

cont_vars <- c("Quality of life" = "qol", "Years working" = "years_working",
               "Physical activity" = "phys_activity")
cor_cell <- function(i, j) {
  if (i == j) return("1")
  if (j > i) return("")
  test <- cor.test(qol_clean[[cont_vars[i]]], qol_clean[[cont_vars[j]]])
  p <- pval(test$p.value)
  sprintf("%s (p %s)", num(test$estimate),
          ifelse(grepl("^[<>]", p), p, paste("=", p)))
}
cor_table <- sapply(1:3, \(j) sapply(1:3, \(i) cor_cell(i, j)))
colnames(cor_table) <- names(cont_vars)
correlation <- data.frame(Variable = names(cont_vars), cor_table,
                          check.names = FALSE) |>
  gt() |>
  cols_align("center", columns = -Variable) |>
  tab_footnote("Cells show r (p-value). n = 400.")
save_table(correlation, "tbl-correlation",
           "Pearson correlations between the continuous variables.")

## tbl-assumptions

# Largest distance from zero of the loess curve through the residuals, over the
# middle 90% of x (loess is unstable at the extremes)
max_bend <- function(model, xs = list(fitted(model), qol_clean$years_working,
                                      qol_clean$phys_activity)) {
  max(sapply(xs, \(x) {
    grid <- seq(quantile(x, 0.05), quantile(x, 0.95), length.out = 100)
    max(abs(predict(loess(resid(model) ~ x), data.frame(x = grid))))
  }))
}

# Remove one person at a time: does any coefficient change side of p = 0.05?
loo_changes <- function(model) {
  sig <- function(m) summary(m)$coefficients[-1, 4] < 0.05
  full <- sig(model)
  changed <- sapply(seq_len(nrow(qol_clean)), \(i) {
    sig(lm(formula(model), data = qol_clean[-i, ])) != full
  })
  rowSums(changed)
}
loo <- lapply(models, loo_changes)
cat("Single-row removals that move a coefficient across p = 0.05:\n")
print(loo)

both <- function(x) sprintf("Model 1: %s; Model 2: %s", x[1], x[2])
test_p <- function(name) pval(tests$p[tests$test == name])
sd_by_group <- sapply(models, \(m) {
  paste(num(tapply(resid(m), qol_clean$obesity, sd), 1), collapse = " and ")
})
bends <- sapply(models, max_bend)
order_bends <- sapply(models, max_bend, xs = list(qol_clean$id))
write.csv(
  data.frame(
    model = rep(names(models), 3),
    quantity = rep(c("max_loess_distance", "max_loess_distance_row_order",
                     "single_removals_crossing_p05"), each = 2),
    value = c(bends, order_bends, sapply(loo, sum))
  ),
  "output/tables/diag_summary.csv", row.names = FALSE
)
vif_max <- tapply(vif_table$vif, vif_table$model, max)

assumptions <- tribble(
  ~Assumption, ~`How checked`, ~`Decision rule`, ~Result, ~Verdict,
  "Linearity",
  "Residuals vs fitted values and vs each continuous predictor",
  "Loess curve stays close to zero with no clear bend",
  paste0("Largest distance of the curve from zero (QoL points, middle 90% of ",
         "values). ", both(num(bends, 1))),
  "Met",
  "Independence", "Study design; repeated rows; residuals vs row order",
  "No reason for dependence and no pattern",
  paste0("One row per person, drawn separately; no repeated rows. Largest ",
         "distance from zero of the loess curve against row order (QoL ",
         "points). ", both(num(order_bends, 1))),
  "Met",
  "Normality of residuals", "Q-Q plot and histogram, then Shapiro-Wilk",
  "Points follow the line; p < 0.05 suggests a departure",
  paste0("Points follow the line apart from the extreme upper tail. ",
         "Shapiro-Wilk p. ", both(test_p("Shapiro-Wilk"))),
  "Met",
  "Equal variance", "Residual plots, then Breusch-Pagan",
  "Even spread, no funnel; p < 0.05 suggests unequal variance",
  paste0("Breusch-Pagan p. ", both(test_p("Breusch-Pagan")),
         ". Residual SD in not obese and obese. ", both(sd_by_group)),
  "Met",
  "No multicollinearity", "Variance inflation factor (VIF)",
  "VIF > 10 is a problem",
  paste0("Highest VIF. ", both(num(vif_max)), " (activity centred)"),
  "Met",
  "No unduly influential points", "Cook's distance, DFBETAS, leverage",
  "Cook's distance > 4/n, |DFBETAS| > 2/\u221an, leverage > 2p/n",
  paste0("Rows over at least one cut-off. ", both(flag_counts$n_any),
         ". Largest Cook's distance. ", both(num(flag_counts$max_cook, 3)),
         ". Single-row removals that move any slope coefficient across p = ",
         "0.05. ", both(sapply(loo, sum))),
  "Minor violation"
) |>
  gt() |>
  cols_width(Assumption ~ px(130), `How checked` ~ px(190),
             `Decision rule` ~ px(190), Result ~ px(300), Verdict ~ px(90))
save_table(assumptions, "tbl-assumptions",
           "Checks of the linear regression assumptions for Models 1 and 2.")

## tbl-regression

model_labels <- list(years_working ~ "Years working",
                     phys_activity ~ "Physical activity",
                     obesity ~ "Obesity")
b_fun <- function(x) ifelse(is.na(x), NA, num(x))
p_fun <- label_style_pvalue(digits = 3)

crude_block <- qol_clean |>
  select(-id) |>
  tbl_uvregression(method = lm, y = qol, label = model_labels,
                   hide_n = TRUE, estimate_fun = b_fun, pvalue_fun = p_fun)

adjusted_block <- function(model) {
  f <- summary(model)$fstatistic
  # The interaction can only be labelled in the model that contains it
  labels <- model_labels
  if (int_term %in% names(coef(model))) {
    labels <- c(labels, list(`phys_activity:obesity` ~
                               term_labels[[int_term]]))
  }
  tbl_regression(model, label = labels, estimate_fun = b_fun,
                 pvalue_fun = p_fun) |>
    modify_column_unhide(c(std.error, statistic)) |>
    modify_fmt_fun(c(std.error, statistic) ~ b_fun) |>
    add_glance_table(
      include = c(r.squared, adj.r.squared, statistic, p.value),
      label = list(r.squared ~ "R\u00b2", adj.r.squared ~ "Adjusted R\u00b2",
                   statistic ~ "F (df)", p.value ~ "p-value for F"),
      fmt_fun = list(
        c(r.squared, adj.r.squared) ~ \(x) num(x, 3),
        statistic ~ \(x) sprintf("%.1f (%d, %d)", x, f[["numdf"]],
                                 f[["dendf"]]),
        p.value ~ p_fun
      )
    )
}

regression <- tbl_merge(
  list(crude_block, adjusted_block(m1), adjusted_block(m2)),
  tab_spanner = c("**Crude (SLR)**", "**Model 1, adjusted**",
                  "**Model 2, adjusted**"),
  quiet = TRUE
) |>
  modify_table_body(\(x) {
    x |>
      # One row is enough for the interaction, and model statistics go last
      filter(!(variable == "phys_activity:obesity" & row_type == "label")) |>
      mutate(
        label = case_when(
          variable == "phys_activity:obesity" ~ term_labels[[int_term]],
          label == "not obese" ~ "Not obese",
          label == "obese" ~ "Obese", TRUE ~ label
        ),
        row_type = ifelse(variable == "phys_activity:obesity", "label",
                          row_type)
      ) |>
      arrange(row_type == "glance_statistic")
  }) |>
  modify_header(label ~ "**Term**", starts_with("estimate_") ~ "**b**",
                starts_with("std.error_") ~ "**SE**",
                starts_with("statistic_") ~ "**t**",
                starts_with("conf.low_") ~ "**95% CI**",
                starts_with("p.value_") ~ "**p**") |>
  # SE and t are shown for the adjusted models only
  modify_column_hide(c(std.error_1, statistic_1)) |>
  modify_abbreviation("SLR = simple linear regression") |>
  as_gt() |>
  tab_source_note(paste(
    "Crude b: one covariate at a time. Adjusted b: controlled for the other",
    "terms in the model."
  )) |>
  tab_source_note(paste(
    ref_note, "In Model 2, the b for obese applies at physical activity = 0",
    "and the b for physical activity applies to people who are not obese."
  ))
save_table(
  regression, "tbl-regression",
  paste("Linear regression of quality of life: crude associations, Model 1",
        "(main effects) and Model 2 (with the interaction). n = 400.")
)

## tbl-modelcompare

comparison <- anova(m1, m2)
model_compare <- data.frame(
  Model = c("Model 1: main effects", "Model 2: with interaction"),
  r2 = num(sapply(models, \(m) summary(m)$r.squared), 4),
  adj = num(sapply(models, \(m) summary(m)$adj.r.squared), 4),
  df = comparison$Res.Df,
  rss = num(comparison$RSS, 1),
  f = c("", sprintf("%.2f (%d, %d)", comparison$F[2], comparison$Df[2],
                    comparison$Res.Df[2])),
  p = c("", pval(comparison$`Pr(>F)`[2]))
) |>
  gt() |>
  cols_label(r2 = "R\u00b2", adj = "Adjusted R\u00b2", df = "Residual df",
             rss = "Residual sum of squares", f = "F (df)", p = "p") |>
  cols_align("center", columns = -Model) |>
  tab_footnote("F-test of Model 2 against Model 1, from anova(m1, m2).",
               cells_column_labels(f))
save_table(model_compare, "tbl-modelcompare",
           "Comparison of the models without and with the interaction.")

## tbl-crossval

crossval_table <- crossval |>
  transmute(
    model = c("Mean only (no covariates)", "Model 1: main effects",
              "Model 2: with interaction"),
    in_rmse = num(in_sample_rmse, 3), rmse = num(cv_rmse, 3),
    mae = num(cv_mae, 3), r2 = num(cv_r_squared, 3)
  ) |>
  gt() |>
  tab_spanner("Cross-validated", c(rmse, mae, r2)) |>
  cols_label(model = "Model", in_rmse = "In-sample RMSE", rmse = "RMSE",
             mae = "MAE", r2 = "R\u00b2") |>
  cols_align("center", columns = -model) |>
  tab_footnote(paste(
    "RMSE = root mean squared error; MAE = mean absolute error, both in QoL",
    "points. Lower is better."
  )) |>
  tab_footnote(sprintf(
    "Averages over %d repeats of %d-fold cross-validation, with the same folds for every model.",
    crossval$repeats[1], crossval$folds[1]
  ))
save_table(crossval_table, "tbl-crossval",
           "Prediction error for people left out of the model fit.")

## tbl-contribution

contribution_table <- contribution |>
  transmute(term = c("Years working", "Physical activity", "Obesity"),
            alone = num(alone, 3), added_last = num(added_last, 3),
            average = num(average, 3),
            share = paste0(num(share_percent, 1), "%")) |>
  gt() |>
  cols_label(term = "Covariate", alone = "Alone", added_last = "Added last",
             average = "Average over all orders",
             share = "Share of model R\u00b2") |>
  cols_align("center", columns = -term) |>
  tab_footnote(sprintf(
    "The averages add up to the R\u00b2 of Model 1 (%s). The other two columns need not.",
    num(sum(contribution$average), 3)
  ))
save_table(contribution_table, "tbl-contribution",
           "Contribution of each covariate to the R\u00b2 of Model 1.")

## tbl-stratified

stratified <- bind_rows(
  slopes |> transmute(
    block = "Change in QoL per 1-point increase in physical activity",
    row = ifelse(obesity == "obese", "Obese", "Not obese"),
    estimate, ci_low, ci_high, p
  ),
  gaps |> transmute(
    block = "Difference in QoL, obese minus not obese",
    row = paste("At physical activity =", phys_activity),
    estimate, ci_low, ci_high, p
  )
) |>
  transmute(block, row, b = num(estimate), ci = ci(ci_low, ci_high),
            p = pval(p)) |>
  gt(groupname_col = "block") |>
  cols_label(row = "", b = "Estimate", ci = "95% CI", p = "p") |>
  cols_align("center", columns = c(b, ci, p)) |>
  tab_footnote("Estimated from Model 2, adjusted for years working.")
save_table(
  stratified, "tbl-stratified",
  paste("Physical activity slope in each obesity group, and the obesity gap in",
        "quality of life at three activity levels.")
)

## tbl-influence

short_terms <- function(x) {
  x <- ifelse(is.na(x), "", x)
  x <- gsub("phys_activity:obesityobese", "interaction", x, fixed = TRUE)
  x <- gsub("phys_activity", "activity", x, fixed = TRUE)
  x <- gsub("years_working", "years", x, fixed = TRUE)
  x <- gsub("obesityobese", "obese", x, fixed = TRUE)
  x <- gsub("(Intercept)", "intercept", x, fixed = TRUE)
  gsub(";", ",", x, fixed = TRUE)
}
breaches <- function(cook, leverage, dfb, terms) {
  parts <- cbind(ifelse(cook, "Cook", ""), ifelse(leverage, "Leverage", ""),
                 ifelse(dfb, paste0("DFBETAS (", short_terms(terms), ")"), ""))
  out <- apply(parts, 1, \(z) paste(z[z != ""], collapse = "; "))
  ifelse(out == "", "\u2013", out)
}
cut_text <- paste0(
  "Cut-offs: Cook's distance > ", cutoffs$cook[1], "; |DFBETAS| > ",
  cutoffs$dfbetas[1], "; leverage > ", num(cutoffs$leverage[1], 3),
  " (Model 1) and > ", num(cutoffs$leverage[2], 3), " (Model 2)."
)
influence_table <- flagged |>
  transmute(
    id, obesity, activity = num(phys_activity, 1), years = num(years_working, 1),
    qol = num(qol, 1),
    m1 = breaches(m1_cook, m1_leverage, m1_dfbetas, m1_dfbetas_terms),
    m2 = breaches(m2_cook, m2_leverage, m2_dfbetas, m2_dfbetas_terms),
    n_breaches, ceiling = ifelse(ceiling_row, "Yes", "No")
  ) |>
  gt() |>
  cols_label(id = "ID", obesity = "Obesity", activity = "Activity",
             years = "Years", qol = "QoL", m1 = "Model 1 breaches",
             m2 = "Model 2 breaches", n_breaches = "Breaches (of 6)",
             ceiling = "Ceiling row") |>
  cols_align("center", columns = c(id, activity, years, qol, n_breaches,
                                   ceiling)) |>
  cols_width(obesity ~ px(85), c(m1, m2) ~ px(290)) |>
  tab_style(cell_text(weight = "bold"),
            cells_body(rows = ceiling == "Yes")) |>
  tab_footnote(cut_text) |>
  tab_footnote(paste(ceiling_note, "No rows were planted in this dataset."))
save_table(
  influence_table, "tbl-influence",
  paste("The 98 rows that cross at least one influence cut-off, ordered by the",
        "number of breaches across Models 1 and 2.")
)

## tbl-sensitivity

sensitivity_table <- sensitivity |>
  transmute(
    model, term = unname(term_labels[term]),
    b_full = num(full_b), ci_full = ci(full_ci_low, full_ci_high),
    p_full = pval(full_p),
    b_red = num(no_ceiling_b),
    ci_red = ci(no_ceiling_ci_low, no_ceiling_ci_high),
    p_red = pval(no_ceiling_p),
    change = paste0(num(100 * (no_ceiling_b - full_b) / full_b, 1), "%")
  ) |>
  gt(groupname_col = "model") |>
  tab_spanner("Full data (n = 400)", c(b_full, ci_full, p_full)) |>
  tab_spanner("Without ceiling rows (n = 396)", c(b_red, ci_red, p_red)) |>
  cols_label(term = "Term", b_full = "b", ci_full = "95% CI", p_full = "p",
             b_red = "b", ci_red = "95% CI", p_red = "p",
             change = "Change in b") |>
  cols_align("center", columns = -c(model, term)) |>
  tab_footnote(ceiling_note) |>
  tab_footnote(paste(
    "Change = (reduced b \u2212 full b) / full b. A negative change means the",
    "coefficient moved towards zero."
  )) |>
  tab_footnote(ref_note)
save_table(
  sensitivity_table, "tbl-sensitivity",
  "Coefficients of both models with and without the four ceiling rows."
)

## tbl-robust

robust_table <- robust |>
  transmute(
    model, term = unname(term_labels[term]), b = num(b),
    se_usual = num(usual_se, 3), p_usual = pval(usual_p),
    se_hc3 = num(hc3_se, 3), ci_hc3 = ci(hc3_ci_low, hc3_ci_high),
    p_hc3 = pval(hc3_p), change = paste0(num(se_change_percent, 1), "%")
  ) |>
  gt(groupname_col = "model") |>
  tab_spanner("Usual", c(se_usual, p_usual)) |>
  tab_spanner("Robust (HC3)", c(se_hc3, ci_hc3, p_hc3)) |>
  cols_label(term = "Term", b = "b", se_usual = "SE", p_usual = "p",
             se_hc3 = "SE", ci_hc3 = "95% CI", p_hc3 = "p",
             change = "Change in SE") |>
  cols_align("center", columns = -c(model, term)) |>
  tab_footnote("The coefficients (b) are the same with both methods.") |>
  tab_footnote(ref_note)
save_table(
  robust_table, "tbl-robust",
  "Both models with the usual and the robust (HC3) standard errors."
)

## tbl-truth

# Only terms that estimate the same quantity as the simulated parameter: every
# term in Model 2, but only years working in Model 1
truth_table <- truth |>
  filter(same_quantity) |>
  arrange(desc(model)) |>
  transmute(
    model, term = unname(term_labels[term]), true = num(true_value),
    estimate = num(estimate), ci = ci(ci_low, ci_high),
    difference = num(difference), covers = ifelse(ci_covers_truth, "Yes", "No")
  ) |>
  gt(groupname_col = "model") |>
  cols_label(term = "Term", true = "True value", estimate = "Estimate",
             ci = "95% CI", difference = "Difference",
             covers = "CI covers true value") |>
  cols_align("center", columns = -c(model, term)) |>
  tab_footnote("Difference = estimate \u2212 true value.") |>
  tab_footnote(paste(
    "Model 1 leaves out the simulated interaction, so only its years-working",
    "coefficient estimates the same quantity as the true value."
  ))
save_table(truth_table, "tbl-truth",
           "Estimates compared with the true parameters used in the simulation.")


# 4. Figures ------------------------------------------------------------------

# Blue and orange stay distinct under common forms of colour blindness, and
# point shape or line type always repeats the grouping
group_colours <- c("not obese" = "#257de0", "obese" = "#f47230")
group_shapes  <- c("not obese" = 16, "obese" = 17)
blue     <- "#257de0"
ink      <- "#191919"
ink_soft <- "#666666"

theme_set(
  theme_minimal(base_size = 11) +
    theme(
      text = element_text(colour = ink),
      axis.text = element_text(colour = ink_soft),
      axis.title = element_text(colour = ink_soft),
      plot.title = element_text(size = 11),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = "#ebebeb", linewidth = 0.3),
      plot.background = element_rect(fill = "white", colour = NA),
      legend.position = "none"
    )
)
scale_group <- function(...) {
  list(
    colour = scale_colour_manual(values = group_colours, name = NULL),
    fill   = scale_fill_manual(values = group_colours, name = NULL),
    shape  = scale_shape_manual(values = group_shapes, name = NULL)
  )[c(...)]
}
axis_labels <- c(qol = "Quality of life (0-100)",
                 years_working = "Years working",
                 phys_activity = "Physical activity (0-10)")

save_figure <- function(plot, label, caption, width, height) {
  file <- file.path("output/figures", paste0(label, ".png"))
  ggsave(file, plot, width = width, height = height, dpi = 300,
         device = ragg::agg_png)
  register(label, "figure", caption, file)
}

## fig-eda

plot_histogram <- function(var, binwidth) {
  ggplot(qol_clean, aes(.data[[var]])) +
    geom_histogram(binwidth = binwidth, boundary = 0, fill = blue,
                   colour = "white", linewidth = 0.4) +
    geom_vline(xintercept = median(qol_clean[[var]]), colour = ink,
               linetype = "dashed", linewidth = 0.5) +
    scale_y_continuous(expand = expansion(mult = c(0, 0.05))) +
    labs(x = axis_labels[[var]], y = "People")
}
plot_box <- function(var, data = qol_clean, label = axis_labels[[var]]) {
  ggplot(data, aes(obesity, .data[[var]], colour = obesity)) +
    geom_point(aes(shape = obesity), alpha = 0.3, size = 1,
               position = position_jitter(width = 0.18, height = 0, seed = 1)) +
    geom_boxplot(width = 0.5, fill = NA, linewidth = 0.6, outliers = FALSE) +
    scale_group("colour", "shape") + labs(x = NULL, y = label)
}
plot_scatter <- function(var, outcome = "qol") {
  ggplot(qol_clean, aes(.data[[var]], .data[[outcome]], colour = obesity,
                        shape = obesity)) +
    geom_point(alpha = 0.35, size = 1.3) +
    geom_smooth(aes(fill = obesity), method = "lm", formula = y ~ x,
                alpha = 0.15, linewidth = 1) +
    scale_group("colour", "fill", "shape") +
    labs(x = axis_labels[[var]], y = axis_labels[[outcome]])
}
obesity_counts <- count(qol_clean, obesity)
plot_bar <- ggplot(obesity_counts, aes(obesity, n, fill = obesity)) +
  geom_col(width = 0.5) +
  geom_text(aes(label = sprintf("%d (%.2f%%)", n, 100 * n / sum(n))),
            vjust = -0.6, colour = ink, size = 3.2) +
  scale_y_continuous(expand = expansion(mult = c(0, 0.12))) +
  scale_group("fill") + labs(x = NULL, y = "People")

# Twelve columns let a row of four panels sit above two rows of three
fig_eda <- plot_histogram("qol", 5) + plot_histogram("years_working", 4) +
  plot_histogram("phys_activity", 1) + plot_bar +
  plot_box("qol") + plot_box("years_working") + plot_box("phys_activity") +
  plot_scatter("years_working") + plot_scatter("phys_activity") +
  plot_scatter("years_working", "phys_activity") +
  plot_layout(design = "AAABBBCCCDDD\nEEEEFFFFGGGG\nHHHHIIIIJJJJ") +
  plot_annotation(tag_levels = "A")
save_figure(
  fig_eda, "fig-eda",
  paste("Exploratory plots. A-C: histograms, with the median as a dashed line.",
        "D: number of people in each obesity group. E-G: box plots by obesity",
        "group, with individual values. H-J: scatter plots of each pair of",
        "continuous variables, with a fitted line and 95% confidence band per",
        "group. Blue circles: not obese. Orange triangles: obese."),
  10, 10
)

## fig-interaction

mean_years <- mean(qol_clean$years_working)
# Each line covers only the activity range observed in its group
grid <- qol_clean |>
  reframe(phys_activity = seq(min(phys_activity), max(phys_activity),
                              length.out = 100), .by = obesity) |>
  mutate(years_working = mean_years)
grid <- cbind(grid, predict(m2, grid, interval = "confidence"))
line_ends <- slice_max(grid, phys_activity, by = obesity)

fig_interaction <- ggplot(grid, aes(phys_activity, fit, colour = obesity)) +
  geom_ribbon(aes(ymin = lwr, ymax = upr, fill = obesity), alpha = 0.18,
              colour = NA) +
  geom_line(aes(linetype = obesity), linewidth = 1.1) +
  geom_text(data = line_ends, aes(label = obesity), colour = ink, hjust = 0,
            nudge_x = 0.12, size = 3.6) +
  scale_group("colour", "fill") +
  scale_linetype_manual(values = c("not obese" = "solid", "obese" = "longdash"),
                        name = NULL) +
  scale_x_continuous(breaks = seq(0, 10, 2), limits = c(0, 10.4)) +
  labs(x = axis_labels[["phys_activity"]],
       y = "Predicted quality of life (0-100)")
save_figure(
  fig_interaction, "fig-interaction",
  sprintf(paste("Predicted quality of life by physical activity and obesity",
                "group, from Model 2, with 95%% confidence bands. Years working",
                "is held at its mean (%.1f years). Each line covers the",
                "activity range observed in its group."), mean_years),
  6.5, 4.4
)

## fig-diagnostics (Model 1 is final; the same figure is made for Model 2)

plot_diagnostics <- function(model) {
  d <- qol_clean |>
    mutate(fitted = fitted(model), residual = resid(model),
           std_residual = rstandard(model))
  against <- function(var, label) {
    ggplot(d, aes(.data[[var]], residual)) +
      geom_hline(yintercept = 0, linetype = "dashed", colour = ink_soft) +
      geom_point(colour = blue, alpha = 0.35, size = 1.2) +
      geom_smooth(method = "loess", formula = y ~ x, colour = ink,
                  fill = "#9c9c9c", alpha = 0.25, linewidth = 0.8) +
      labs(x = label, y = "Residual")
  }
  histogram <- ggplot(d, aes(residual)) +
    geom_histogram(aes(y = after_stat(density)), binwidth = 4, boundary = 0,
                   fill = blue, colour = "white", linewidth = 0.4) +
    stat_function(fun = dnorm, args = list(mean = 0, sd = sd(d$residual)),
                  colour = ink, linewidth = 0.7) +
    scale_y_continuous(expand = expansion(mult = c(0, 0.05))) +
    labs(x = "Residual", y = "Density")
  qq <- ggplot(d, aes(sample = std_residual)) +
    geom_qq(colour = blue, alpha = 0.4, size = 1.2) +
    geom_abline(colour = ink, linewidth = 0.6) +
    labs(x = "Theoretical quantile", y = "Standardised residual")
  against("fitted", "Fitted value") +
    against("years_working", axis_labels[["years_working"]]) +
    against("phys_activity", axis_labels[["phys_activity"]]) +
    plot_box("residual", d, "Residual") + histogram + qq +
    plot_layout(ncol = 3) + plot_annotation(tag_levels = "A")
}
diagnostics_caption <- paste(
  "Residual diagnostics for %s. A: residuals against fitted values. B-D:",
  "residuals against years working, physical activity and obesity group. E:",
  "histogram of residuals with a normal curve. F: normal Q-Q plot. Curves in",
  "A-C are loess with 95%% confidence bands."
)
save_figure(plot_diagnostics(m1), "fig-diagnostics",
            sprintf(diagnostics_caption, "Model 1, the final model"), 10, 6.4)
save_figure(plot_diagnostics(m2), "fig-diagnostics-m2",
            sprintf(diagnostics_caption, "Model 2"), 10, 6.4)

## fig-influence

ceiling_ids <- flagged$id[flagged$ceiling_row]
plot_index <- function(m, column, title) {
  d <- influence[influence$model == m, ]
  d$value <- d[[column]]
  cut <- cutoffs[cutoffs$model == m, ]
  signed <- !column %in% c("cook", "leverage")
  limit <- if (signed) c(-1, 1) * cut$dfbetas else cut[[column]]
  marked <- d[d$id %in% ceiling_ids, ]
  # The largest value is also named, unless it is a ceiling row
  top <- d[which.max(abs(d$value)), ]
  top <- top[!top$id %in% ceiling_ids, ]
  ggplot(d, aes(id, value)) +
    geom_segment(aes(xend = id, yend = 0), colour = blue, linewidth = 0.3) +
    geom_hline(yintercept = limit, linetype = "dashed", colour = ink,
               linewidth = 0.4) +
    geom_segment(data = marked, aes(xend = id, yend = 0), colour = "#f47230",
                 linewidth = 0.7) +
    geom_point(data = marked, colour = "#f47230", shape = 17, size = 1.8) +
    geom_text(data = rbind(marked, top),
              aes(label = id, vjust = ifelse(value >= 0, -0.7, 1.5)),
              size = 2.9, colour = ink) +
    scale_y_continuous(expand = expansion(
      mult = if (signed) c(0.14, 0.14) else c(0, 0.14))) +
    labs(x = "Row id", y = NULL, title = paste0(m, ": ", title))
}
fig_influence <-
  plot_index("Model 1", "cook", "Cook's distance") +
  plot_index("Model 2", "cook", "Cook's distance") +
  plot_index("Model 1", "leverage", "leverage") +
  plot_index("Model 2", "leverage", "leverage") +
  plot_index("Model 1", "phys_activity", "DFBETAS, physical activity") +
  plot_index("Model 2", "phys_activity", "DFBETAS, physical activity") +
  plot_index("Model 1", "obesityobese", "DFBETAS, obese") +
  plot_index("Model 2", int_term, "DFBETAS, interaction") +
  plot_layout(ncol = 2, axis_titles = "collect_x")
save_figure(
  fig_influence, "fig-influence",
  paste("Influence of each row on Model 1 (left) and Model 2 (right). Dashed",
        "lines: cut-offs. Orange triangles: the four ceiling rows (ids 7, 116,",
        "127 and 342). The row with the largest value in each panel is also",
        "labelled."),
  10, 11
)


# 5. Captions -----------------------------------------------------------------

write.csv(captions, "output/captions.csv", row.names = FALSE)
print(captions[c("label", "file")], right = FALSE)
cat("\nLargest loess distance from zero:", num(bends), "\n")
cat("Residual SD, not obese and obese:", both(sd_by_group), "\n")
print(line_ends)
print(slice_min(grid, phys_activity, by = obesity))
