# =============================================================================
# 04_models.R
# Fit the crude models, Model 1 and Model 2 (Part C). Raw outputs only.
#
# Input    : data/processed/qol_clean.rds, data/raw/true_parameters.csv
# Outputs  : output/models.rds, output/tables/model_*.csv
# Run      : from the project root, with  Rscript R/04_models.R
# Packages : dplyr, broom
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(broom)
})

if (!file.exists("data/processed/qol_clean.rds")) {
  stop("Run from the project root, after R/02_read.R.")
}
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)

qol_clean <- readRDS("data/processed/qol_clean.rds")
alpha <- 0.05

# Tables are saved unrounded; rounding belongs to the polished tables
save_table <- function(data, name) {
  write.csv(data, file.path("output/tables", name), row.names = FALSE)
}

tidy_ci <- function(model) {
  tidy(model, conf.int = TRUE) |>
    select(term, b = estimate, se = std.error, t = statistic,
           ci_low = conf.low, ci_high = conf.high, p = p.value)
}


# 1. Fit ----------------------------------------------------------------------

crude <- list(
  years_working = lm(qol ~ years_working, data = qol_clean),
  phys_activity = lm(qol ~ phys_activity, data = qol_clean),
  obesity       = lm(qol ~ obesity, data = qol_clean)
)
model_1 <- lm(qol ~ years_working + phys_activity + obesity, data = qol_clean)
model_2 <- lm(qol ~ years_working + phys_activity + obesity +
                phys_activity:obesity, data = qol_clean)


# 2. Coefficients and fit statistics ------------------------------------------

crude_table <- lapply(crude, \(m) {
  tidy_ci(m) |>
    filter(term != "(Intercept)") |>
    mutate(r_squared = summary(m)$r.squared)
}) |>
  bind_rows()

adjusted_table <- bind_rows(
  "Model 1" = tidy_ci(model_1),
  "Model 2" = tidy_ci(model_2),
  .id = "model"
)

fit_table <- bind_rows(
  "Model 1" = glance(model_1), "Model 2" = glance(model_2), .id = "model"
) |>
  select(model, r_squared = r.squared, adj_r_squared = adj.r.squared, sigma,
         f = statistic, df1 = df, df2 = df.residual, p = p.value, AIC, BIC)

save_table(crude_table, "model_crude.csv")
save_table(adjusted_table, "model_adjusted.csv")
save_table(fit_table, "model_fit.csv")


# 3. Confounding: crude against adjusted --------------------------------------

confounding <- crude_table |>
  select(term, crude_b = b) |>
  inner_join(select(tidy_ci(model_1), term, adjusted_b = b), by = "term") |>
  mutate(percent_change = 100 * (adjusted_b - crude_b) / crude_b)
save_table(confounding, "model_confounding.csv")


# 4. Interaction --------------------------------------------------------------

model_comparison <- anova(model_1, model_2)
save_table(tidy(model_comparison), "model_comparison.csv")

# emmeans::emtrends() would do this, but Windows blocks a package it needs on
# this computer (mvtnorm). The same results follow from the coefficients: for
# weights w, estimate = w'b and SE = sqrt(w' V w), with t-based intervals.
linear_combination <- function(model, weights) {
  b <- coef(model)
  w <- setNames(numeric(length(b)), names(b))
  w[names(weights)] <- weights
  estimate <- sum(w * b)
  se <- sqrt(drop(t(w) %*% vcov(model) %*% w))
  df <- df.residual(model)
  t_stat <- estimate / se
  data.frame(estimate, se, df, t = t_stat,
             ci_low = estimate - qt(0.975, df) * se,
             ci_high = estimate + qt(0.975, df) * se,
             p = 2 * pt(-abs(t_stat), df))
}
int_term <- "phys_activity:obesityobese"

# Slope of qol on activity within each obesity group
activity_slopes <- bind_rows(
  "not obese" = linear_combination(model_2, c(phys_activity = 1)),
  "obese" = linear_combination(
    model_2, setNames(c(1, 1), c("phys_activity", int_term))
  ),
  .id = "obesity"
)

# Obese minus not obese at three activity levels, each with its own 95% CI
obesity_gap <- lapply(c(2.5, 5, 7.5), \(a) {
  data.frame(phys_activity = a, linear_combination(
    model_2, setNames(c(1, a), c("obesityobese", int_term))
  ))
}) |>
  bind_rows()

save_table(activity_slopes, "model_activity_slopes.csv")
save_table(obesity_gap, "model_obesity_gap.csv")


# 5. Final model, by the rule recorded in IMPLEMENTATION.md --------------------

p_interaction <- adjusted_table |>
  filter(model == "Model 2", term == "phys_activity:obesityobese") |>
  pull(p)
final_model <- if (p_interaction < alpha) "Model 2" else "Model 1"


# 6. Prediction error by cross-validation -------------------------------------

# In-sample R-squared cannot fall when a term is added, so the models are also
# compared on people left out of the fit. Repeating the 10 folds averages out
# the luck of one split. Every model gets the same folds. The seed only places
# people in folds; it is not used for the data.
set.seed(20261221)
n_folds <- 10
n_repeats <- 100
n <- nrow(qol_clean)

cv_formulas <- list(
  "Mean only" = qol ~ 1,
  "Model 1" = formula(model_1),
  "Model 2" = formula(model_2)
)
folds <- replicate(n_repeats, sample(rep(seq_len(n_folds), length.out = n)))

cv_one_repeat <- function(form, fold) {
  predicted <- numeric(n)
  for (k in seq_len(n_folds)) {
    held_out <- fold == k
    fit_k <- lm(form, data = qol_clean[!held_out, ])
    predicted[held_out] <- predict(fit_k, qol_clean[held_out, ])
  }
  error <- qol_clean$qol - predicted
  c(rmse = sqrt(mean(error^2)), mae = mean(abs(error)),
    r_squared = 1 - sum(error^2) / sum((qol_clean$qol - mean(qol_clean$qol))^2))
}
cv_runs <- lapply(cv_formulas, \(form) {
  as.data.frame(t(apply(folds, 2, \(fold) cv_one_repeat(form, fold))))
})

crossval <- lapply(cv_runs, \(run) {
  data.frame(cv_rmse = mean(run$rmse), cv_mae = mean(run$mae),
             cv_r_squared = mean(run$r_squared),
             # Repeats in which this model predicted better than Model 1
             beats_model_1 = sum(run$rmse < cv_runs[["Model 1"]]$rmse))
}) |>
  bind_rows(.id = "model") |>
  mutate(
    in_sample_rmse = sapply(cv_formulas, \(form) {
      sqrt(mean(resid(lm(form, data = qol_clean))^2))
    }),
    folds = n_folds, repeats = n_repeats
  )
save_table(crossval, "model_crossval.csv")


# 7. Contribution of each covariate to R-squared, Model 1 ---------------------

# The covariates are correlated, so a covariate's share depends on when it
# enters. Three versions are given: alone, added last, and the average over all
# six orders of entry. Only the averages add up to the full R-squared.
covariates <- c("years_working", "phys_activity", "obesity")
r2_of <- function(vars) {
  if (length(vars) == 0) return(0)
  summary(lm(reformulate(vars, "qol"), data = qol_clean))$r.squared
}
orders <- expand.grid(rep(list(covariates), 3), stringsAsFactors = FALSE)
orders <- orders[apply(orders, 1, \(o) !anyDuplicated(o)), ]

contribution <- lapply(covariates, \(v) {
  gains <- apply(orders, 1, \(o) {
    before <- o[seq_len(match(v, o) - 1)]
    r2_of(c(before, v)) - r2_of(before)
  })
  data.frame(term = v, alone = r2_of(v),
             added_last = r2_of(covariates) - r2_of(setdiff(covariates, v)),
             average = mean(gains))
}) |>
  bind_rows() |>
  mutate(share_percent = 100 * average / r2_of(covariates))
stopifnot(all.equal(sum(contribution$average), summary(model_1)$r.squared))
save_table(contribution, "model_r2_contribution.csv")


# 8. Estimates against the true values ----------------------------------------

true_parameters <- read.csv("data/raw/true_parameters.csv") |>
  select(term, true_value)

# 95% CI for the residual SD, from the chi-square distribution
sigma_row <- function(model) {
  s <- sigma(model)
  df <- df.residual(model)
  data.frame(term = "sigma", b = s,
             ci_low = s * sqrt(df / qchisq(0.975, df)),
             ci_high = s * sqrt(df / qchisq(0.025, df)))
}

truth_comparison <- bind_rows(
  "Model 1" = bind_rows(tidy_ci(model_1), sigma_row(model_1)),
  "Model 2" = bind_rows(tidy_ci(model_2), sigma_row(model_2)),
  .id = "model"
) |>
  select(model, term, estimate = b, ci_low, ci_high) |>
  left_join(true_parameters, by = "term") |>
  mutate(
    difference = estimate - true_value,
    ci_covers_truth = ci_low <= true_value & true_value <= ci_high,
    # The data were built with an interaction. Model 1 leaves it out, so apart
    # from years_working its terms do not estimate the listed true values.
    same_quantity = model == "Model 2" | term == "years_working"
  )
stopifnot(!anyNA(truth_comparison$true_value))
save_table(truth_comparison, "model_truth_comparison.csv")


# 9. Save the models ----------------------------------------------------------

saveRDS(
  list(crude = crude, model_1 = model_1, model_2 = model_2,
       final_model = final_model),
  "output/models.rds"
)


# 10. Print --------------------------------------------------------------------

options(width = 150, digits = 4)
show_table <- function(title, x) {
  cat("\n", title, "\n", sep = "")
  print(as.data.frame(x), row.names = FALSE)
}
show_table("Crude models", crude_table)
show_table("Model 1 and Model 2", adjusted_table)
show_table("Fit", fit_table)
show_table("Confounding", confounding)
print(model_comparison)
show_table("Activity slopes", activity_slopes)
show_table("Obesity gap", obesity_gap)
show_table("Cross-validation", crossval)
show_table("Contribution to R-squared, Model 1", contribution)
show_table("Against the truth", truth_comparison)
cat(sprintf("\nInteraction p = %.4f, so the final model is %s.\n",
            p_interaction, final_model))
