# Regression analysis assignment

Linear regression of quality of life (QoL) on years working, physical activity and
obesity in 400 simulated Malaysian working adults. The analysis tests whether obesity
modifies the association between physical activity and QoL.

**The data are simulated.** They describe no real people, and the results are not
evidence about real workers.

- **Report on Posit Connect:** <https://01a2971f-82b8-d456-108a-b8b8fcda326c.share.connect.posit.cloud/>
- **Scope:** Dataset 1 (linear regression). The logistic regression part (Dataset 2)
  is submitted separately.

## Group members

| Name | Matric number |
|---|---|
| Dr. Mohd Sharif bin Mohd Ali | 24203196 |
| Dr. Nurul Nadjwa binti Mohamed Shokri | 24203297 |
| Dr. Lailatul Nur binti Noor Azmi | 24203200 |
| Dr. Nur Ainatun Nadrah binti Mizam | 24203207 |

## How to reproduce

You need R (version 4.6.1 was used) and [Quarto](https://quarto.org) (version 1.11.9
was used). Install the packages once, in R:

```r
install.packages(c(
  "dplyr", "tidyr", "janitor", "broom", "broom.helpers", "car", "cardx", "lmtest",
  "ggplot2", "patchwork", "ragg", "gt", "gtsummary", "knitr", "rmarkdown"
))
```

Then run these commands in order from the project folder:

```sh
Rscript R/00_design_check.R
Rscript R/01_generate_data.R
Rscript R/02_read.R
Rscript R/03_explore.R
Rscript R/04_models.R
Rscript R/05_diagnostics.R
Rscript R/06_results.R
Rscript R/07_interpretation_numbers.R
quarto render regression-analysis.qmd
```

The seeds are fixed, so the data and results are the same each time.

## Files

| Path | Contents |
|---|---|
| `regression-analysis.qmd` | The report; its results are read from `output/` |
| `regression-analysis.html` | The rendered report; download it and open it in a browser |
| `references.bib` | Literature and software references |
| `R/00_design_check.R` | Simulation of what this design can detect |
| `R/01_generate_data.R` | Generates the data and its documentation |
| `R/02_read.R` | Reads, checks and prepares the data |
| `R/03_explore.R` | Exploratory analysis |
| `R/04_models.R` | Simple regressions, Model 1 and Model 2 |
| `R/05_diagnostics.R` | Assumption checks, influence and sensitivity analysis |
| `R/06_results.R` | Final tables and figures |
| `R/07_interpretation_numbers.R` | Further numbers used in the interpretation |
| `data/raw/` | Simulated data, true parameters and simulation settings |
| `data/README.md` | Codebook and how the data were generated |
| `data/processed/` | Data prepared for analysis |
| `docs/` | Working notes for each stage |
| `output/` | Saved tables, figures and models |

A generative AI tool (Claude, Anthropic) was used to write the code and to draft the
report.
