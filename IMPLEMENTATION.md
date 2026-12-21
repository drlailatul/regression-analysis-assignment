# Implementation plan: Dataset 1 (linear regression)

Covers the linear regression parts of the brief. Dataset 2 (logistic regression)
is out of scope.

## Progress

| Step | Brief | Output | Status |
|---|---|---|---|
| 1. Generate data | Part A | `R/01_generate_data.R`, `data/` | Done |
| Introduction draft (Reason) | Submission | `docs/01_reason.md` | Drafted, awaiting review |
| 2a. Read | Part B | `R/02_read.R`, `data/processed/qol_clean.rds` | Done |
| 2b. Explore | Part B | `R/03_explore.R`, `output/` | Done; reader version in step 5a |
| 2c. Assume | Part D (plan) | `docs/03_assume.md` | Drafted, awaiting review |
| 3. Apply: fit models | Part C | `R/04_models.R`, `output/models.rds` | Raw outputs done |
| 4. Assess: model checking | Part D | `R/05_diagnostics.R`, `output/` | Raw outputs done |
| 5a. Results: tables and figures | Part E | `R/06_results.R`, `docs/04_results.md` | Done, awaiting review |
| 5b. Interpretation | Part E | `docs/05_interpretation.md`, `R/07_interpretation_numbers.R` | Drafted, awaiting review |
| 6a. Quarto report | Submission | `regression-analysis.qmd`, `references.bib` | Done; renders cleanly |
| 6b. Posit Connect | Submission | Published page | Published on Posit Connect Cloud, open to anyone: <https://01a2971f-82b8-d456-108a-b8b8fcda326c.share.connect.posit.cloud/> |
| 7. GitHub repository | Submission | public repo `regression-analysis-assignment` | Pushed to <https://github.com/drlailatul/regression-analysis-assignment> |

## Step 1: data generation

Decisions agreed before writing the script:

| Question | Decision |
|---|---|
| Population | Malaysian working adults |
| Interaction | Obese people gain more qol per activity point (positive) |
| Signal | Moderate: residual SD 10 |
| Covariates | Mildly related: obesity more likely with low activity and more years worked |

The parameter values and reasons are in the script comments and `data/README.md`.

**Design check.** The same design was simulated 2,000 times with a different seed
and Model 2 was fitted each time, without fitting the real dataset:

- Average estimates were close to the true values (interaction 1.49, true 1.50),
  so cutting qol off at 100 causes very little bias.
- R-squared averaged 0.37.
- The interaction was significant at the 5% level in 67% of datasets, and
  `years_working` in 80%. A non-significant result in our dataset is therefore
  possible and would be a finding to discuss, not an error to fix.

## Introduction draft

`docs/01_reason.md` holds the research question, objectives, hypotheses, variable
table and expected directions. All four expected directions match the signs in
`data/raw/true_parameters.csv`.

- The objectives add crude associations, so step 3 also needs three simple
  regressions, one per covariate. The brief itself asks only for Models 1 and 2.
- The hypotheses were written after the data were simulated and partly explored,
  so they were not pre-specified. The direction of the interaction was agreed
  before the data were generated.
- In the sample, the unadjusted activity slopes are 2.80 (not obese) and 2.39
  (obese), against true values of 2.5 and 4.0. The sample therefore does not show
  the simulated interaction. Decision: keep this dataset and seed, and discuss
  the difference in Part E.

## Step 2: read, explore, assume

- `R/02_read.R` cleans the names, sets the reference level and checks the data. The
  raw file has no id, so a row number is added to `data/processed/qol_clean.rds`.
- `R/03_explore.R` writes the raw tables and figures to `output/`. It replaces the
  unfinished `R/02_eda.R`. Flags are saved in `output/tables/flags.csv`.
- `docs/03_assume.md` sets the checks and decision rules for step 4. It was written
  before any test was run.
- Pearson is used for the correlations: skewness is mild, no outliers were found,
  the relationships are close to straight, and Spearman gives similar values.

## Analysis decisions recorded before fitting the models

a. **Final model.** Keep the interaction only if its p-value is below 0.05
   (two-sided). Otherwise Model 1 is final. This rule was set after the exploratory
   plots had shown similar activity slopes in the two groups, but before Model 1 or
   Model 2 was fitted.
b. **Sensitivity check.** Refit both models without the 4 rows whose qol was cut off
   at 100 (ids 7, 116, 127 and 342). They are the only rows altered in the
   simulation. An earlier instruction named ids 74, 80, 331 and 377 as planted rows,
   but no rows were planted in this dataset and those four are ordinary rows.

## Steps 3-4: apply and assess

Raw results only; interpretation belongs to step 5.

- `R/04_models.R` saves the models to `output/models.rds` and tables to
  `output/tables/model_*.csv`. Interaction p = 0.44, so by rule (a) **Model 1 is
  the final model**.
- `R/05_diagnostics.R` saves `output/tables/diag_*.csv` and figures 05 to 08.
  98 rows cross at least one influence cut-off in at least one model. None was
  removed from the main models.
- emmeans is installed, but Windows Application Control blocks a package it needs
  (mvtnorm). The activity slopes and obesity gaps are therefore calculated from the
  model coefficients in base R. Refitted models gave the same values.
- `R/00_design_check.R` holds the power simulation, linked from `data/README.md`.

## Step 5a: results tables and figures

- `R/06_results.R` first checks that the saved models and tables agree, then writes
  ten tables (`output/tables/tbl-*.html` and `.rds`) and five figures
  (`output/figures/fig-*.png`). Labels and captions are in `output/captions.csv`.
- The `.rds` tables have no title, so Quarto can add the caption itself.
- `docs/04_results.md` describes each item in numbers only.
- Where the instructions say "planted rows", the four ceiling rows are used, as set
  in decision (b).
- Verdicts in tbl-assumptions: five met, influential points a minor violation.

## Step 5b: interpretation

- `docs/05_interpretation.md` is the narrative. Numbers not already in the results
  tables come from `R/07_interpretation_numbers.R` (`output/tables/interp_*.csv`) and
  are marked † in the text.
- The interaction (p = 0.442) is reported as not significant, not as borderline.
- No planted rows are mentioned, because there are none. The ceiling rows are
  discussed instead.
- The interaction estimate lies 3.2 SE from the true value. To rule out a coding error,
  `R/01_generate_data.R` was run once with 1,000 other seeds: the average interaction
  was 1.54 (true 1.50), and 1 of the 1,000 estimates was as low as ours. The generator
  is correct and this sample is unusual. That check is not saved as a script.
- The references at the end of the document were checked in step 6.

## Steps 6-7: report and publishing

- `regression-analysis.qmd` reads the results in the text, tables and figures from
  `output/` and the data settings from `data/raw/`. Rendering stops if the interaction
  becomes significant or a Model 1 covariate stops being significant, because the
  wording assumes the present outcome.
- Every literature reference in `references.bib` was found in Crossref, PubMed or
  Europe PMC, or on its web page. Half an SD is labelled an illustrative benchmark.
- Added for the report: `data/raw/generation_settings.csv` (script 01),
  `output/tables/group_tests.csv` and `diag_summary.csv` (script 06). The data are
  unchanged.
- The report states that no rows were planted and that the parameters were not changed.
- A clean copy without `data/` or `output/` was rebuilt with the README commands. The
  data, tables and figures matched.
- Robust (HC3) standard errors were added to show one planned remedy (scripts 05 and 06,
  section 5.4 of the report). They matched a direct calculation from the HC3 formula and
  changed no conclusion. The main results keep the usual standard errors.
- A fuller comparison of the models was added after Model 1 had been chosen: AIC and BIC,
  repeated 10-fold cross-validation, and the contribution of each covariate to R² (scripts
  04 and 06, Part C). It supports Model 1. The values were confirmed by exact leave-one-out
  errors, a second seed and separate formulas.
- `manifest.json` is used by Posit Connect Cloud and holds a checksum of each file. Update it
  whenever the report, scripts, data or outputs change.
- After any change, rerun the scripts and `quarto render`, then update the published page.
- The lecturer's brief (`.docx`) is left out of the repository. The rendered HTML is included,
  so render before each commit that changes the report.

## Steps 2-7: what the brief asks for

**2. Exploratory analysis.** Mean, SD, median and IQR; frequencies and
proportions; histograms; box plots by obesity; scatter plots; bar plot; correlation
matrix.

**3. Models.** Three crude models (our addition), Model 1 (main effects) and Model 2 (with interaction).

**4. Model checking.** Linearity, normality of residuals, homoscedasticity,
independence; Cook's distance, DFBETAS, leverage.

**5. Results.** Table with coefficients, SE, p-values, CIs, R², adjusted R² and
F-statistic; interaction plot (predicted qol against activity, by obesity);
interpretation, model comparison, practical significance, violations and
influential points. Also compare the estimates with `true_parameters.csv`.

**6. Quarto report.** YAML header, group members' names, sections matching the
brief, captions, references, and a link to the GitHub repository.

**7. GitHub.** All scripts, raw data, data documentation and a project README.

## Open points

- Dataset 2 (logistic regression) is submitted separately, outside this repository.
