# CLAUDE.md

Guidance for Claude Code in this project.

## Project

University statistics assignment. The brief is `Assignment Prof Kim Stats.docx`.
**Scope: Dataset 1 (linear regression) only.** Do not add Dataset 2 or logistic
regression. The plan and progress are in `IMPLEMENTATION.md`; keep it up to date.

## Working rules

- Do one step of `IMPLEMENTATION.md` at a time, then stop for review.
- Ask when a choice affects the analysis and the brief does not settle it.
- Change data only by editing `R/01_generate_data.R` and rerunning it. Never edit
  `data/raw/*` or `data/README.md` by hand; the script overwrites them.
- Do not change the seed or parameters to get a preferred result, such as a
  significant interaction.
- Always describe the data as simulated. Do not present results as evidence about
  real people.
- Cite only sources that have been checked.

## Commands

Run from the project root. R is not on the PATH:

```powershell
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" R/00_design_check.R
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" R/01_generate_data.R
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" R/02_read.R
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" R/03_explore.R
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" R/04_models.R
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" R/05_diagnostics.R
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" R/06_results.R
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" R/07_interpretation_numbers.R
quarto render regression-analysis.qmd
```

## Data

`data/raw/qol_data.csv`: 400 rows; `qol`, `years_working`, `phys_activity`,
`obesity`. See `data/README.md` for the codebook. After reading the CSV, set the
reference level:

```r
qol_data$obesity <- factor(qol_data$obesity, levels = c("not obese", "obese"))
```

## Models required by the brief

- Model 1: `qol ~ years_working + phys_activity + obesity`
- Model 2: `qol ~ years_working + phys_activity + obesity + phys_activity:obesity`

## R style

- Numbered scripts in `R/`; relative paths from the project root.
- `snake_case` names, `<-` for assignment, code lines of about 80
  characters (long text strings are exempt).
- Comments explain why, not what.
