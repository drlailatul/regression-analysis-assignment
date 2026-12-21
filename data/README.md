# Dataset 1: quality of life in working adults (simulated)

> Written by `R/01_generate_data.R`. Edit the script, not this file.

These data are **simulated**. They describe no real people and cannot be used
as evidence about Malaysian workers.

## Files

| File | Contents |
|---|---|
| `raw/qol_data.csv` | The dataset: 400 rows, one per person |
| `raw/true_parameters.csv` | The true values used, for comparison with the fitted model |
| `raw/generation_settings.csv` | Seed, covariate settings and number of cut-off values |

## Codebook

| Variable | Type | Range or levels | Meaning |
|---|---|---|---|
| `qol` | continuous, 1 decimal | 0-100 | Quality of life score; higher is better (outcome) |
| `years_working` | continuous, 1 decimal | 0-40 | Years in employment |
| `phys_activity` | continuous, 1 decimal | 0-10 | Physical activity score; higher is more active |
| `obesity` | categorical | `not obese` (reference), `obese` | Obesity status (BMI 30 or above) |

There are no missing values. CSV files do not store factor levels, so set the
reference level again after reading the data:

```r
qol_data <- read.csv("data/raw/qol_data.csv")
qol_data$obesity <- factor(qol_data$obesity, levels = c("not obese", "obese"))
```

## How the data were generated

Seed: `2026`. Generated with R version 4.6.1 (2026-06-24 ucrt).

1. `years_working` = 40 x Beta(1.3, 2), rounded to 1 decimal.
2. `phys_activity` = 10 x Beta(2.2, 2.8), rounded to 1 decimal.
3. `obesity` = Bernoulli(p), with logit(p) = logit(0.22) -0.2 x (phys_activity - 4.40) +0.025 x (years_working - 15.76).
4. `qol` = the linear model below plus normal error, cut off to 0-100 and
   rounded to 1 decimal.

```
qol = 64 -0.15*years_working +2.5*phys_activity -15*obese +1.5*phys_activity*obese + e
e ~ Normal(0, SD = 10)
```

`obese` is 1 for obese and 0 for not obese.

## True parameters of the qol model

| Term | True value | Meaning |
|---|---|---|
| `(Intercept)` | 64 | Expected qol: not obese, 0 years worked, 0 activity |
| `years_working` | -0.15 | Change in qol per extra year worked |
| `phys_activity` | 2.5 | Change in qol per activity point, not obese |
| `obesityobese` | -15 | Obese minus not obese, at 0 activity |
| `phys_activity:obesityobese` | 1.5 | Extra change in qol per activity point, obese vs not obese |
| `sigma` | 10 | Residual standard deviation |

## Values cut off at the limits

4 of 400 qol values (1.00%) were cut off: 0 raised to 0, 4 lowered to 100.

Cutting off values pulls the largest scores down slightly, so with many cut
values the estimates would be biased towards smaller effects.

No unusual or erroneous rows were added on purpose.

## What this design can detect

[`R/00_design_check.R`](../R/00_design_check.R) simulates this design 2,000
times and reports the power and the average estimates. The results are in
[`output/tables/design_check.csv`](../output/tables/design_check.csv).

## Why these values

- **Obesity rate.** Obesity in Malaysian adults rose from 15.1% (2011) to 19.9%
  (2019) [1]. The baseline of 22% continues that trend.
- **Physical activity.** About one in three Malaysian adults is not physically
  active [2], so the average score sits just below the midpoint.
- **Average qol.** WHOQOL-BREF domain scores of about 70-75 out of 100 have been
  reported for community residents [3]; the intercept places the average near 70.
- **Size of the activity effect.** Half an SD is a common rule of thumb for a
  noticeable difference in quality of life [4]. One SD of activity (2 points)
  gives 5 qol points, a little under that.
- **Everything else is an assumption**, including the size and direction of the
  interaction, the effect of years worked, and the residual SD. The comments in
  the script explain each choice.

## Sources

The bibliographic records of [1], [3] and [4] were checked in Crossref or PubMed.

1. NHMS 2011-2019 obesity trend, quoted in: <https://pmc.ncbi.nlm.nih.gov/articles/PMC10395944>
2. NHMS 2023: <https://codeblue.galencentre.org/2024/05/27/nhms-2023-over-half-of-malaysian-adults-overweight-or-obese/>
3. WHOQOL-BREF community norms: <https://doi.org/10.1007/s11205-005-5552-1>
4. Norman, Sloan and Wyrwich (2003), *Medical Care*: <https://experts.mcmaster.ca/scholarly-works/1532658>
