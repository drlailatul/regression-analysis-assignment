# =============================================================================
# 01_generate_data.R
# Simulate Dataset 1 (linear regression): quality of life in working adults
#
# Scenario : 400 Malaysian working adults, one row per person
# Model    : qol = b0 + b1*years_working + b2*phys_activity + b3*obese
#                  + b4*(phys_activity * obese) + error,  error ~ N(0, sigma)
# Outputs  : data/raw/qol_data.csv, data/raw/true_parameters.csv,
#            data/raw/generation_settings.csv, data/README.md
# Run      : from the project root, with  Rscript R/01_generate_data.R
# Packages : none (base R only)
# =============================================================================

if (!file.exists("R/01_generate_data.R")) {
  stop("Run this script from the project root (the folder that contains R/).")
}
dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)


# 1. Settings -----------------------------------------------------------------

# Seed: the year of the assignment. It was fixed before looking at any results
# and was not chosen to make a particular effect significant.
seed <- 2026
# Naming the generators as well guards against R changing its defaults.
set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion",
         sample.kind = "Rejection")

n <- 400  # fixed by the assignment brief


# 2. Parameters ---------------------------------------------------------------
# "Assumption" marks a value chosen for plausibility, not taken from a study.

## 2a. Covariates

# years_working = 40 * Beta(1.3, 2.0): mean about 15.8 years, SD about 9.4.
# Right-skewed, because people leave the workforce over time, so there are more
# early- and mid-career workers than workers near 40 years. A scaled Beta stays
# inside 0-40 naturally, so nothing has to be cut off. (Assumption)
years_shape1 <- 1.3
years_shape2 <- 2.0
years_max    <- 40

# phys_activity = 10 * Beta(2.2, 2.8): mean 4.4, SD about 2.0.
# Centred just below the midpoint of the scale, because about one in three
# Malaysian adults is not physically active (NHMS 2023). The Beta again keeps
# scores inside 0-10. The exact shape is an assumption.
pa_shape1 <- 2.2
pa_shape2 <- 2.8
pa_max    <- 10

# Obesity: probability 22% for a person with average activity and years worked.
# Obesity (BMI >= 30) in Malaysian adults rose from 15.1% (2011) to 19.9%
# (2019), so 22% continues that trend.
obesity_baseline <- 0.22

# Log-odds of obesity per 1-point increase in activity: OR = exp(-0.20) = 0.82.
# More active people are less often obese. Kept mild so that the covariates are
# related but not collinear. (Assumption)
obesity_logor_pa <- -0.20

# Log-odds of obesity per extra year worked: OR = exp(0.025) = 1.03, or about
# 1.28 per 10 years. Years worked is a stand-in for age. (Assumption)
obesity_logor_years <- 0.025

## 2b. Outcome model

# Intercept: expected qol for a non-obese person with 0 years worked and 0
# activity. Chosen so that the average qol lands near 70, close to
# general-population WHOQOL-BREF domain scores (about 70-75 on a 0-100 scale).
b0 <- 64

# years_working: -0.15 points per year (-1.5 per decade, -6 over 40 years).
# A small decline for ageing and accumulated work strain. (Assumption)
b_years <- -0.15

# phys_activity in NON-OBESE people: +2.5 points per activity point.
# A 2-point (1 SD) increase gives +5, a little under half an SD of qol, which
# is a common rule of thumb for a noticeable difference (Norman et al. 2003).
# (Assumption)
b_pa <- 2.5

# obesity when phys_activity = 0: -15 points. This is the largest possible gap,
# in fully inactive people. At the average activity of 4.4 the gap is
# -15 + 1.5 * 4.4 = -8.4 points. (Assumption)
b_obese <- -15

# Interaction: each activity point is worth 1.5 points MORE in obese people, so
# their slope is 2.5 + 1.5 = 4.0. Scenario: activity offsets part of the qol
# deficit linked to obesity. With b_obese = -15 the gap closes exactly at
# activity = 10, so the obese line never rises above the non-obese line.
# (Assumption)
b_interaction <- 1.5

# Residual SD: 10 points. Person-to-person variation not explained by the three
# covariates. Over repeated simulated datasets R-squared averages about 0.37: a
# clear but noisy pattern, with most of the variation unexplained. (Assumption)
sigma <- 10


# 3. Simulate -----------------------------------------------------------------

# Covariates are rounded to 1 decimal BEFORE qol is built, so qol depends on
# exactly the values that are stored in the CSV.
years_working <- round(years_max * rbeta(n, years_shape1, years_shape2), 1)
phys_activity <- round(pa_max * rbeta(n, pa_shape1, pa_shape2), 1)

# Centre on the theoretical means so obesity_baseline refers to an average person
years_mean <- years_max * years_shape1 / (years_shape1 + years_shape2)
pa_mean    <- pa_max * pa_shape1 / (pa_shape1 + pa_shape2)

p_obese <- plogis(qlogis(obesity_baseline) +
                    obesity_logor_pa * (phys_activity - pa_mean) +
                    obesity_logor_years * (years_working - years_mean))
is_obese <- rbinom(n, size = 1, prob = p_obese)  # 1 = obese, 0 = not obese

obesity <- factor(is_obese, levels = c(0, 1),
                  labels = c("not obese", "obese"))  # first level = reference

qol_uncut <- b0 +
  b_years * years_working +
  b_pa * phys_activity +
  b_obese * is_obese +
  b_interaction * phys_activity * is_obese +
  rnorm(n, mean = 0, sd = sigma)


# 4. Keep qol within 0-100 ----------------------------------------------------

n_below <- sum(qol_uncut < 0)
n_above <- sum(qol_uncut > 100)
qol     <- round(pmin(pmax(qol_uncut, 0), 100), 1)

cut_report <- sprintf(
  "%d of %d qol values (%.2f%%) were cut off: %d raised to 0, %d lowered to 100.",
  n_below + n_above, n, 100 * (n_below + n_above) / n, n_below, n_above
)

qol_data <- data.frame(qol, years_working, phys_activity, obesity)


# 5. Check --------------------------------------------------------------------

stopifnot(
  nrow(qol_data) == n,
  !anyNA(qol_data),
  all(qol_data$qol >= 0 & qol_data$qol <= 100),
  all(qol_data$years_working >= 0 & qol_data$years_working <= years_max),
  all(qol_data$phys_activity >= 0 & qol_data$phys_activity <= pa_max),
  identical(levels(qol_data$obesity), c("not obese", "obese"))
)


# 6. Save data and true parameters --------------------------------------------

write.csv(qol_data, "data/raw/qol_data.csv", row.names = FALSE)

# Term names match those from lm(qol ~ years_working + phys_activity * obesity),
# so the estimates can later be merged with the true values by `term`.
true_parameters <- data.frame(
  term = c("(Intercept)", "years_working", "phys_activity", "obesityobese",
           "phys_activity:obesityobese", "sigma"),
  true_value = c(b0, b_years, b_pa, b_obese, b_interaction, sigma),
  description = c(
    "Expected qol: not obese, 0 years worked, 0 activity",
    "Change in qol per extra year worked",
    "Change in qol per activity point, not obese",
    "Obese minus not obese, at 0 activity",
    "Extra change in qol per activity point, obese vs not obese",
    "Residual standard deviation"
  )
)
write.csv(true_parameters, "data/raw/true_parameters.csv", row.names = FALSE)

# Everything else used to generate the data, so the report can quote it
generation_settings <- c(
  seed = seed, n = n, years_max = years_max, years_shape1 = years_shape1,
  years_shape2 = years_shape2, pa_max = pa_max, pa_shape1 = pa_shape1,
  pa_shape2 = pa_shape2, obesity_baseline = obesity_baseline,
  obesity_logor_pa = obesity_logor_pa,
  obesity_logor_years = obesity_logor_years,
  n_cut_at_0 = n_below, n_cut_at_100 = n_above
)
write.csv(
  data.frame(setting = names(generation_settings),
             value = unname(generation_settings)),
  "data/raw/generation_settings.csv", row.names = FALSE
)


# 7. Write data/README.md -----------------------------------------------------
# Written by the script so the documented values always match the ones used.

param_rows <- sprintf("| `%s` | %s | %s |", true_parameters$term,
                      true_parameters$true_value, true_parameters$description)

readme <- c(
  "# Dataset 1: quality of life in working adults (simulated)",
  "",
  "> Written by `R/01_generate_data.R`. Edit the script, not this file.",
  "",
  "These data are **simulated**. They describe no real people and cannot be used",
  "as evidence about Malaysian workers.",
  "",
  "## Files",
  "",
  "| File | Contents |",
  "|---|---|",
  sprintf("| `raw/qol_data.csv` | The dataset: %d rows, one per person |", n),
  "| `raw/true_parameters.csv` | The true values used, for comparison with the fitted model |",
  "| `raw/generation_settings.csv` | Seed, covariate settings and number of cut-off values |",
  "",
  "## Codebook",
  "",
  "| Variable | Type | Range or levels | Meaning |",
  "|---|---|---|---|",
  "| `qol` | continuous, 1 decimal | 0-100 | Quality of life score; higher is better (outcome) |",
  "| `years_working` | continuous, 1 decimal | 0-40 | Years in employment |",
  "| `phys_activity` | continuous, 1 decimal | 0-10 | Physical activity score; higher is more active |",
  "| `obesity` | categorical | `not obese` (reference), `obese` | Obesity status (BMI 30 or above) |",
  "",
  "There are no missing values. CSV files do not store factor levels, so set the",
  "reference level again after reading the data:",
  "",
  "```r",
  "qol_data <- read.csv(\"data/raw/qol_data.csv\")",
  "qol_data$obesity <- factor(qol_data$obesity, levels = c(\"not obese\", \"obese\"))",
  "```",
  "",
  "## How the data were generated",
  "",
  sprintf("Seed: `%d`. Generated with %s.", seed, R.version.string),
  "",
  sprintf("1. `years_working` = %g x Beta(%g, %g), rounded to 1 decimal.",
          years_max, years_shape1, years_shape2),
  sprintf("2. `phys_activity` = %g x Beta(%g, %g), rounded to 1 decimal.",
          pa_max, pa_shape1, pa_shape2),
  sprintf(paste("3. `obesity` = Bernoulli(p), with logit(p) = logit(%g) %+g x",
                "(phys_activity - %.2f) %+g x (years_working - %.2f)."),
          obesity_baseline, obesity_logor_pa, pa_mean,
          obesity_logor_years, years_mean),
  "4. `qol` = the linear model below plus normal error, cut off to 0-100 and",
  "   rounded to 1 decimal.",
  "",
  "```",
  sprintf("qol = %g %+g*years_working %+g*phys_activity %+g*obese %+g*phys_activity*obese + e",
          b0, b_years, b_pa, b_obese, b_interaction),
  sprintf("e ~ Normal(0, SD = %g)", sigma),
  "```",
  "",
  "`obese` is 1 for obese and 0 for not obese.",
  "",
  "## True parameters of the qol model",
  "",
  "| Term | True value | Meaning |",
  "|---|---|---|",
  param_rows,
  "",
  "## Values cut off at the limits",
  "",
  cut_report,
  "",
  "Cutting off values pulls the largest scores down slightly, so with many cut",
  "values the estimates would be biased towards smaller effects.",
  "",
  "No unusual or erroneous rows were added on purpose.",
  "",
  "## What this design can detect",
  "",
  "[`R/00_design_check.R`](../R/00_design_check.R) simulates this design 2,000",
  "times and reports the power and the average estimates. The results are in",
  "[`output/tables/design_check.csv`](../output/tables/design_check.csv).",
  "",
  "## Why these values",
  "",
  "- **Obesity rate.** Obesity in Malaysian adults rose from 15.1% (2011) to 19.9%",
  "  (2019) [1]. The baseline of 22% continues that trend.",
  "- **Physical activity.** About one in three Malaysian adults is not physically",
  "  active [2], so the average score sits just below the midpoint.",
  "- **Average qol.** WHOQOL-BREF domain scores of about 70-75 out of 100 have been",
  "  reported for community residents [3]; the intercept places the average near 70.",
  "- **Size of the activity effect.** Half an SD is a common rule of thumb for a",
  "  noticeable difference in quality of life [4]. One SD of activity (2 points)",
  "  gives 5 qol points, a little under that.",
  "- **Everything else is an assumption**, including the size and direction of the",
  "  interaction, the effect of years worked, and the residual SD. The comments in",
  "  the script explain each choice.",
  "",
  "## Sources",
  "",
  "The bibliographic records of [1], [3] and [4] were checked in Crossref or PubMed.",
  "",
  "1. NHMS 2011-2019 obesity trend, quoted in: <https://pmc.ncbi.nlm.nih.gov/articles/PMC10395944>",
  "2. NHMS 2023: <https://codeblue.galencentre.org/2024/05/27/nhms-2023-over-half-of-malaysian-adults-overweight-or-obese/>",
  "3. WHOQOL-BREF community norms: <https://doi.org/10.1007/s11205-005-5552-1>",
  "4. Norman, Sloan and Wyrwich (2003), *Medical Care*: <https://experts.mcmaster.ca/scholarly-works/1532658>"
)
writeLines(readme, "data/README.md")


# 8. Report -------------------------------------------------------------------

cat(cut_report, "\n\n")
print(summary(qol_data))
