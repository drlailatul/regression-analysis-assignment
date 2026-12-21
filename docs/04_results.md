# Results (facts only)

The data are simulated (n = 400). QoL = quality of life, 0–100. Interpretation is
left for the next step. Tables are in `output/tables/`, figures in
`output/figures/`, and full captions in `output/captions.csv`.

## Tables

### tbl-descriptive

*Characteristics of the 400 simulated working adults, overall and by obesity group.*

Of the 400 people, 305 (76.25%) were not obese and 95 (23.75%) were obese. Mean
(SD) QoL was 72.3 (11.6) in the non-obese group and 63.1 (11.8) in the obese group
(p < 0.001). Mean years working were 15.4 (9.5) and 18.6 (9.4) (p = 0.004), and mean
physical activity was 4.4 (2.0) and 4.2 (1.9) (p = 0.307).

### tbl-correlation

*Pearson correlations between the continuous variables.*

QoL correlated with physical activity at r = 0.45 (p < 0.001) and with years working
at r = −0.17 (p < 0.001). The correlation between years working and physical activity
was r = 0.01 (p = 0.896).

### tbl-assumptions

*Checks of the linear regression assumptions for Models 1 and 2.*

Five of the six assumptions were rated as met: Shapiro–Wilk p was 0.548 (Model 1)
and 0.538 (Model 2), Breusch–Pagan p was 0.695 and 0.816, and the highest VIF was
1.02 and 1.30. Influential points were rated a minor violation, because 81 rows in
Model 1 and 89 in Model 2 crossed at least one cut-off. Removing one row at a time
never moved a Model 1 slope coefficient across p = 0.05; in Model 2, 27 of the 400
single-row removals did so, always for the obesity coefficient.

### tbl-regression

*Linear regression of quality of life: crude associations, Model 1 (main effects)
and Model 2 (with the interaction).*

In Model 1, the adjusted b was −0.17 (95% CI −0.27, −0.06; p = 0.003) for years
working, 2.72 (2.20, 3.23; p < 0.001) for physical activity and −7.96 (−10.36,
−5.56; p < 0.001) for obesity. The crude values were −0.21, 2.80 and −9.13. R² was
0.305 in Model 1 (F(3, 396) = 58.0, p < 0.001) and 0.306 in Model 2 (F(4, 395) =
43.6, p < 0.001).

### tbl-modelcompare

*Comparison of the models without and with the interaction.*

Adding the interaction gave F(1, 395) = 0.59, p = 0.442. R² was 0.3053 without it and
0.3063 with it, and adjusted R² was 0.3000 and 0.2993. Under the rule recorded
before fitting (keep the interaction only if p < 0.05), Model 1 is the final model.

### tbl-crossval

*Prediction error for people left out of the model fit.*

Over 100 repeats of 10-fold cross-validation, RMSE was 10.316 for Model 1 and 10.334 for
Model 2 (12.280 when predicting the mean). Model 2 was better in 2 of the 100 repeats.

### tbl-contribution

*Contribution of each covariate to the R² of Model 1.*

Averaged over all orders of entry, physical activity accounted for 64% of the R², obesity
for 29% and years working for 7%.

### tbl-stratified

*Physical activity slope in each obesity group, and the obesity gap in quality of
life at three activity levels.*

The change in QoL per activity point was 2.83 (95% CI 2.24, 3.41) in non-obese and
2.34 (1.26, 3.42) in obese people. The obese group's predicted QoL was lower by 7.12
points (3.89, 10.34) at activity 2.5, by 8.32 (5.75, 10.89) at 5 and by 9.52 (4.87,
14.17) at 7.5.

### tbl-influence

*The 98 rows that cross at least one influence cut-off, ordered by the number of
breaches across Models 1 and 2.*

Ninety-eight of the 400 rows crossed at least one cut-off in at least one model, and
two rows (ids 74 and 169) crossed all six. The four ceiling rows were all flagged,
with 4 (id 342), 3 (id 116), 2 (id 7) and 2 (id 127) breaches. No rows were planted
in this dataset.

### tbl-sensitivity

*Coefficients of both models with and without the four ceiling rows.*

Without the four ceiling rows (n = 396), the Model 1 coefficients changed by −13.5%
(years working), −5.2% (physical activity) and −1.7% (obesity), and all three
p-values stayed below 0.05. In Model 2 the interaction changed from −0.48 (p = 0.442)
to −0.29 (p = 0.638).

### tbl-robust

*Both models with the usual and the robust (HC3) standard errors.*

The HC3 standard errors differed from the usual ones by −5.9% to +5.5%. No p-value
crossed 0.05: the largest in Model 1 was 0.004 (years working), and the interaction in
Model 2 had p = 0.426.

### tbl-truth

*Estimates compared with the true parameters used in the simulation.*

In Model 2, the 95% CI covered the true value for the intercept, years working,
physical activity and the residual SD. It did not cover the true value for obesity
(estimate −5.92, true −15) or for the interaction (estimate −0.48, true 1.50). The
Model 1 CI for years working covered the true value of −0.15.

## Figures

### fig-eda

*Exploratory plots: histograms, box plots by obesity group, scatter plots with a
fitted line per group, and the number of people in each group.*

Medians were 70.7 for QoL, 15.2 for years working and 4.4 for physical activity. In
both groups the fitted line falls with years working and rises with physical
activity. The line for the obese group lies below the line for the non-obese group
in both of these plots. The lines for physical activity against years working are almost
flat in both groups.

### fig-interaction

*Predicted quality of life by physical activity and obesity group, from Model 2, with
95% confidence bands and years working held at its mean (16.1 years).*

Predicted QoL rises from 59.9 at activity 0.1 to 85.1 at 9.0 in non-obese people, and
from 54.0 at 0.1 to 74.6 at 8.9 in obese people. The 95% confidence bands overlap
only at low activity, below about 1.

### fig-diagnostics

*Residual diagnostics for Model 1, the final model. The same figure for Model 2 is
saved as fig-diagnostics-m2.*

Over the middle 90% of values, the loess curves in panels A–C stay within 1.5 QoL
points of zero (1.4 for Model 2). The residual SD was 10.0 in the non-obese and 10.9
in the obese group. The Q–Q points follow the line except for the highest few, which
fall below it.

### fig-influence

*Influence of each row on Model 1 and Model 2, with cut-off lines and the four
ceiling rows labelled.*

The largest Cook's distance was 0.018 (id 207) in Model 1 and 0.033 (id 248) in
Model 2, against a cut-off of 0.010. The largest leverage was 0.027 (id 321, cut-off
0.020) and 0.075 (id 37, cut-off 0.025). Of the ceiling rows, only id 116 crossed the
Cook's distance cut-off, and only in Model 1.
