# =============================================================================
# 02_read.R
# Import and check Dataset 1. No values are changed or removed.
#
# Input    : data/raw/qol_data.csv
# Output   : data/processed/qol_clean.rds
# Run      : from the project root, with  Rscript R/02_read.R
# Packages : dplyr, janitor
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(janitor)
})

if (!file.exists("data/raw/qol_data.csv")) {
  stop("Run from the project root, after R/01_generate_data.R.")
}
dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)


# 1. Import -------------------------------------------------------------------

qol_raw <- read.csv("data/raw/qol_data.csv") |>
  clean_names()

# Checked before creating the factor, because factor() silently turns any
# unexpected label into NA.
obesity_levels <- c("not obese", "obese")
stopifnot(all(qol_raw$obesity %in% obesity_levels))

# The raw file has no id column. A row number is added so that influential
# observations can be traced back to a row in the later steps.
stopifnot(!"id" %in% names(qol_raw))
qol_clean <- qol_raw |>
  mutate(
    id = row_number(),
    obesity = factor(obesity, levels = obesity_levels)
  ) |>
  relocate(id)


# 2. Check --------------------------------------------------------------------

limits <- list(qol = c(0, 100), years_working = c(0, 40),
               phys_activity = c(0, 10))

checks <- lapply(names(limits), \(v) {
  x <- qol_clean[[v]]
  data.frame(
    variable = v, class = class(x), n_missing = sum(is.na(x)),
    min = min(x, na.rm = TRUE), max = max(x, na.rm = TRUE),
    allowed = paste(limits[[v]], collapse = "-"),
    n_out_of_range = sum(x < limits[[v]][1] | x > limits[[v]][2], na.rm = TRUE)
  )
}) |>
  bind_rows()

n_duplicate_ids <- sum(duplicated(qol_clean$id))
# The id is only a row number, so it cannot be duplicated. Repeated rows are the
# meaningful check for a person entered twice.
n_duplicate_rows <- sum(duplicated(select(qol_clean, -id)))

print(checks)
cat("\nRows:", nrow(qol_clean), "\n")
cat("Obesity levels (reference first):",
    paste(levels(qol_clean$obesity), collapse = ", "), "\n")
cat("Missing obesity values:", sum(is.na(qol_clean$obesity)), "\n")
cat("Duplicate ids:", n_duplicate_ids, "\n")
cat("Duplicate rows (all variables equal):", n_duplicate_rows, "\n")

stopifnot(
  nrow(qol_clean) == 400,
  all(checks$class %in% c("numeric", "integer")),
  all(checks$n_missing == 0), !anyNA(qol_clean$obesity),
  all(checks$n_out_of_range == 0),
  n_duplicate_ids == 0
)


# 3. Save ---------------------------------------------------------------------

saveRDS(qol_clean, "data/processed/qol_clean.rds")
