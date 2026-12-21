# Assumptions of multiple linear regression: plan

This is a plan only. No assumption has been tested yet. The checks will be run on
the residuals of the fitted models:

- **Model 1:** qol ~ years_working + phys_activity + obesity
- **Model 2:** Model 1 + phys_activity:obesity

## How decisions will be made

1. Residual plots come first. The formal tests support the plots and do not
   replace them. With n = 400 a test can be significant for a departure too small
   to matter.
2. If a plot and a test disagree, both are reported and the plot carries more
   weight.
3. No observation is removed because it crosses a cut-off. The cut-offs show which
   observations to look at.

## Assumptions

| Assumption | Meaning | How we will check it | Decision rule |
|---|---|---|---|
| **Linearity** | Mean qol changes in a straight line with each continuous covariate, holding the others fixed | Residuals vs fitted values; residuals vs years_working and vs phys_activity, each with a loess curve | Met if the loess curve stays close to zero with no clear bend |
| **Independence** | One person's error tells us nothing about another's | Study design: one row per person, no repeated rows, no clusters; residuals vs row order | Met if the design gives no reason for dependence and the plot shows no pattern |
| **Normality of residuals** | The errors follow a normal distribution. This concerns the residuals, not qol itself | Q–Q plot and histogram of residuals, then Shapiro–Wilk | Met if Q–Q points follow the line. Shapiro–Wilk p < 0.05 suggests a departure; judge its size from the plot |
| **Equal variance** | The spread of the errors is the same at every fitted value and in both obesity groups | Residuals vs fitted values, scale–location plot, residuals by obesity group, then Breusch–Pagan | Met if the spread is even with no funnel shape. Breusch–Pagan p < 0.05 suggests unequal variance |
| **No multicollinearity** | The covariates are not so strongly related that their effects cannot be separated | Variance inflation factor (VIF) | VIF > 10 is a problem |
| **No unduly influential points** | No single person changes the results substantially | Cook's distance, DFBETAS and leverage, each plotted by observation | See the cut-offs below |

## Cut-offs for influential points

n = 400, and p is the number of coefficients **including the intercept**.

| Measure | What it shows | Rule | Model 1 (p = 4) | Model 2 (p = 5) |
|---|---|---|---|---|
| Cook's distance | Effect of one person on all the fitted values | > 4/n | > 0.010 | > 0.010 |
| DFBETAS (absolute value) | Effect of one person on one coefficient, in standard errors | > 2/√n | > 0.100 | > 0.100 |
| Leverage | How unusual a person's covariate values are | > 2p/n | > 0.020 | > 0.025 |

These cut-offs are strict. In a sample of 400, some people will cross them even
when nothing is wrong. The question is whether flagged people change the
conclusions, so the models will be refitted without them **as a comparison only**.

## Points specific to this dataset

- **VIF in Model 2.** The interaction term is built from phys_activity and obesity,
  so their VIFs will be high by construction. This is not a data problem. VIF will
  be judged on Model 1. For Model 2, it will be recalculated with phys_activity
  centred at its mean, which does not change the interaction coefficient.
- **Ceiling on qol.** Four people have qol = 100 because higher values were cut
  off. They may appear as a diagonal edge in the residual plots.
- **Few obese people at the extremes of activity.** They may have high leverage in
  Model 2.

## If an assumption is not met

| Problem | Planned response |
|---|---|
| Curvature | Add a quadratic or spline term and compare the fit |
| Non-normal residuals | Rely on the large sample if mild; bootstrap confidence intervals if marked |
| Unequal variance | Heteroscedasticity-robust standard errors (HC3) |
| VIF > 10 in Model 1 | Review which covariates overlap; consider dropping or combining |
| Influential points | Check the values for errors, compare results with and without them, and report both |
| Dependence | Use a method that models it, such as a mixed model |
