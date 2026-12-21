# =============================================================================
# 00_design_check.R
# What can a study of this design detect? Simulates the design many times, fits
# Model 2 each time, and reports power and average estimates.
#
# This describes the DESIGN. It never reads or fits the actual dataset, and its
# results were not used to choose the seed or change the parameters.
#
# Output   : output/tables/design_check.csv
# Run      : from the project root, with  Rscript R/00_design_check.R
# Packages : none (base R only)
# =============================================================================

if (!file.exists("R/00_design_check.R")) {
  stop("Run this script from the project root (the folder that contains R/).")
}
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)

set.seed(1)      # not the dataset's seed, so the dataset is not one of the runs
n_sims <- 2000   # gives a Monte Carlo error of about 1 percentage point on power
n      <- 400

# Same values as R/01_generate_data.R, where each choice is explained
truth <- c("(Intercept)" = 64, years_working = -0.15, phys_activity = 2.5,
           obesityobese = -15, "phys_activity:obesityobese" = 1.5, sigma = 10)

# Guard against the two scripts drifting apart
if (file.exists("data/raw/true_parameters.csv")) {
  saved <- read.csv("data/raw/true_parameters.csv")
  stopifnot(isTRUE(all.equal(unname(truth[saved$term]), saved$true_value)))
}

simulate_once <- function() {
  years    <- round(40 * rbeta(n, 1.3, 2.0), 1)
  activity <- round(10 * rbeta(n, 2.2, 2.8), 1)
  obese    <- rbinom(n, 1, plogis(qlogis(0.22) - 0.20 * (activity - 4.4) +
                                    0.025 * (years - 40 * 1.3 / 3.3)))
  qol_uncut <- truth[[1]] + truth[[2]] * years + truth[[3]] * activity +
    truth[[4]] * obese + truth[[5]] * activity * obese +
    rnorm(n, 0, truth[["sigma"]])
  qol <- round(pmin(pmax(qol_uncut, 0), 100), 1)

  fit <- summary(lm(qol ~ years + activity * obese))
  est <- fit$coefficients
  c(setNames(est[, "Estimate"], names(truth)[1:5]),
    sigma = fit$sigma,
    r_squared = fit$r.squared,
    power_years_working = est["years", "Pr(>|t|)"] < 0.05,
    power_interaction = est["activity:obese", "Pr(>|t|)"] < 0.05,
    n_cut_off = sum(qol_uncut < 0 | qol_uncut > 100),
    proportion_obese = mean(obese),
    mean_qol = mean(qol))
}

results <- rowMeans(replicate(n_sims, simulate_once()))

design_check <- data.frame(
  quantity   = names(results),
  true_value = unname(truth[names(results)]),  # NA where none was set
  average    = round(unname(results), 3)
)
write.csv(design_check, "output/tables/design_check.csv", row.names = FALSE)
print(design_check)
