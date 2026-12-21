# =============================================================================
# 07_interpretation_numbers.R
# The extra numbers quoted in docs/05_interpretation.md that are not already in
# the results tables. No new models of interest are fitted here.
#
# Input    : data/processed/qol_clean.rds, output/models.rds,
#            data/raw/true_parameters.csv
# Outputs  : output/tables/interp_*.csv
# Run      : from the project root, with
#            Rscript R/07_interpretation_numbers.R
# Packages : none (base R only)
# =============================================================================

if (!file.exists("output/models.rds")) {
  stop("Run from the project root, after R/04_models.R.")
}
qol_clean <- readRDS("data/processed/qol_clean.rds")
fitted_models <- readRDS("output/models.rds")
m1 <- fitted_models$model_1
m2 <- fitted_models$model_2
true_parameters <- read.csv("data/raw/true_parameters.csv")
truth <- setNames(true_parameters$true_value, true_parameters$term)

save_table <- function(data, name) {
  write.csv(data, file.path("output/tables", name), row.names = FALSE)
  cat("\n", name, "\n", sep = "")
  print(data, digits = 4, row.names = FALSE)
}


# 1. Model 1 effects on practical scales --------------------------------------

scales <- data.frame(
  term = c("years_working", "phys_activity", "obesityobese"),
  units = c(10, 2, 1)
)
est <- cbind(b = coef(m1), confint(m1))[scales$term, ] * scales$units
practical <- data.frame(scales, b = est[, 1], ci_low = est[, 2],
                        ci_high = est[, 3])
# Half an SD of qol: a rule of thumb for a noticeable difference
practical$half_sd_qol <- sd(qol_clean$qol) / 2
save_table(practical, "interp_practical_scale.csv")


# 2. Which covariate is behind each crude-to-adjusted change? -----------------

percent_change <- function(term, adjust_for) {
  crude <- coef(lm(reformulate(term, "qol"), qol_clean))[2]
  adjusted <- coef(lm(reformulate(c(term, adjust_for), "qol"), qol_clean))[2]
  data.frame(term, adjusted_for = adjust_for, crude_b = unname(crude),
             adjusted_b = unname(adjusted),
             percent_change = unname(100 * (adjusted - crude) / crude))
}
save_table(rbind(
  percent_change("years_working", "obesity"),
  percent_change("years_working", "phys_activity"),
  percent_change("obesity", "years_working"),
  percent_change("obesity", "phys_activity")
), "interp_confounding_sources.csv")


# 3. True slopes and gaps against the Model 2 estimates -----------------------

int_term <- "phys_activity:obesityobese"
slopes <- read.csv("output/tables/model_activity_slopes.csv")
gaps <- read.csv("output/tables/model_obesity_gap.csv")
recovery <- rbind(
  data.frame(
    quantity = paste("Activity slope,", slopes$obesity),
    true_value = truth[["phys_activity"]] +
      truth[[int_term]] * (slopes$obesity == "obese"),
    slopes[c("estimate", "ci_low", "ci_high")]
  ),
  data.frame(
    quantity = paste("Obesity gap at activity", gaps$phys_activity),
    true_value = truth[["obesityobese"]] +
      truth[[int_term]] * gaps$phys_activity,
    gaps[c("estimate", "ci_low", "ci_high")]
  )
)
recovery$ci_covers_truth <- recovery$ci_low <= recovery$true_value &
  recovery$true_value <= recovery$ci_high
save_table(recovery, "interp_recovery.csv")

interaction <- summary(m2)$coefficients[int_term, ]
save_table(data.frame(
  # How far the interaction estimate lies from the truth, in standard errors
  interaction_se_from_truth =
    unname((interaction["Estimate"] - truth[[int_term]]) /
             interaction["Std. Error"]),
  # The two estimates move together, so they tend to miss together
  cor_obese_interaction = cov2cor(vcov(m2))["obesityobese", int_term]
), "interp_interaction.csv")


# 4. Worked example with the final model --------------------------------------

example <- data.frame(
  years_working = 15, phys_activity = 5,
  obesity = factor(c("not obese", "obese"), levels = levels(qol_clean$obesity))
)
mean_ci <- predict(m1, example, interval = "confidence")
person_pi <- predict(m1, example, interval = "prediction")
save_table(data.frame(
  example, predicted = mean_ci[, "fit"],
  ci_low = mean_ci[, "lwr"], ci_high = mean_ci[, "upr"],
  pi_low = person_pi[, "lwr"], pi_high = person_pi[, "upr"]
), "interp_prediction.csv")
save_table(data.frame(term = names(coef(m1)), b = round(unname(coef(m1)), 3)),
           "interp_equation.csv")
