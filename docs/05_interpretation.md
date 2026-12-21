# Interpretation of the results

QoL = quality of life; b = regression coefficient; CI = confidence interval. Numbers
come from `docs/04_results.md` and `output/tables/`. Numbers marked † were computed
for this section by `R/07_interpretation_numbers.R` (tables `interp_*.csv`).

## 1. Summary of the analysis

This analysis examined how years working, physical activity and obesity are
associated with QoL among working adults, and whether obesity modifies the
association between physical activity and QoL. The outcome was QoL (0–100). The
predictors were years working (0–40), physical activity score (0–10) and obesity
(not obese as the reference). The dataset was simulated and contained 400 people, of
whom 95 (23.75%) were obese.

Two linear models were compared: Model 1 with main effects only, and Model 2 with an
added physical activity × obesity interaction. Under the rule set before the models
were fitted, the interaction would be kept only if p < 0.05. It had p = 0.442, so
Model 1 is the final model. Model 1 explained 30.5% of the variation in QoL
(R² = 0.305, adjusted R² = 0.300; F(3, 396) = 58.0, p < 0.001).

## 2. Main effects (Model 1)

- **Years working.** For every 10 additional years of working, QoL was lower by 1.66
  points† (95% CI 0.59 to 2.73), p = 0.003, holding physical activity and obesity
  constant. This equals 0.17 points per year.
- **Physical activity.** For every 1-point higher physical activity score, QoL was
  higher by 2.72 points (95% CI 2.20 to 3.23), p < 0.001, holding years working and
  obesity constant. A 2-point higher score corresponds to 5.43 points† (95% CI 4.41 to
  6.46).
- **Obesity.** QoL was lower by 7.96 points on average in obese than in non-obese
  participants (95% CI 5.56 to 10.36), p < 0.001, holding years working and physical
  activity constant.

The null hypothesis of no adjusted association was rejected for all three covariates.
Each association was in the expected direction.

## 3. Crude and adjusted estimates

| Covariate | Crude b | Adjusted b (Model 1) | Change |
|---|---|---|---|
| Years working | −0.21 | −0.17 | −22.2% |
| Physical activity | 2.80 | 2.72 | −2.9% |
| Obesity | −9.13 | −7.96 | −12.8% |

All three estimates moved towards zero after adjustment, but none changed direction
and all remained statistically significant.

The estimate for years working changed the most. Obese participants had worked longer
(mean 18.6 against 15.4 years, p = 0.004) and had lower QoL, so part of the crude
association with years working reflected obesity. Adjusting for obesity alone reduced
the estimate by 26.0%†, whereas adjusting for physical activity alone changed it by
only 1.8%†.

The crude difference for obesity was also partly explained by the other covariates.
Adjusting for years working alone reduced it by 5.5%†, and adjusting for physical
activity alone reduced it by 6.9%†. Obese participants had a slightly lower mean
activity score (4.2 against 4.4), but this difference was small and not statistically
significant (p = 0.307).

The estimate for physical activity barely changed, which indicates little confounding
by the other two covariates.

## 4. Interaction between physical activity and obesity (Model 2)

The interaction was not statistically significant (b = −0.48, 95% CI −1.71 to 0.75,
p = 0.442). Adding it did not improve the model (F(1, 395) = 0.59, p = 0.442). The null
hypothesis of equal slopes was therefore not rejected, and these data provide no clear
evidence that obesity modifies the association between physical activity and QoL.

The stratified estimates agree with this result:

| Quantity (Model 2) | Estimate | 95% CI |
|---|---|---|
| Activity slope, not obese | 2.83 | 2.24 to 3.41 |
| Activity slope, obese | 2.34 | 1.26 to 3.42 |
| Obesity gap at activity 2.5 | −7.12 | −10.34 to −3.89 |
| Obesity gap at activity 5 | −8.32 | −10.89 to −5.75 |
| Obesity gap at activity 7.5 | −9.52 | −14.17 to −4.87 |

Higher activity was associated with higher QoL in both groups, and the two slopes were
similar. Obese participants had lower predicted QoL at all three activity levels, and
the confidence intervals for the three gaps overlapped widely. The estimated
interaction was negative, whereas a positive one had been expected.

A non-significant result does not show that the slopes are equal. The confidence
interval is compatible with a slope in obese people that is up to 1.71 points lower, or
up to 0.75 points higher, than in non-obese people. The Model 2 coefficient for
obesity describes the difference at an activity score of 0, where there are very few
observations, so it is not interpreted on its own.

## 5. Model comparison

| | Model 1 | Model 2 |
|---|---|---|
| R² | 0.3053 | 0.3063 |
| Adjusted R² | 0.3000 | 0.2993 |

The interaction raised R² by only 0.001 and lowered adjusted R², and the F-test
comparing the models was not significant (p = 0.442). Model 1 is therefore preferred:
it meets the pre-set rule, fits the data practically as well, and is simpler. The rule
was set before the models were fitted but after exploratory plots had shown similar
slopes in the two groups.

## 6. Practical significance

**Size of the associations.** Half a standard deviation is a common rule of thumb for a
noticeable difference in QoL. In this sample it equals 6.1 points†.

- *Obesity:* the adjusted difference of 7.96 points exceeds this threshold, although the
  lower end of the confidence interval (5.56) falls just below it.
- *Physical activity:* a 2-point higher score corresponds to 5.43 points, slightly below
  the threshold. This is a substantial association across the 0–10 scale.
- *Years working:* a difference of 1.66 points per 10 years is small. It is statistically
  significant but of limited practical importance over short periods.

**Statistical significance is not practical significance.** A p-value indicates how
incompatible the data are with no association, not how large the association is. Years
working shows the distinction clearly.

**Association is not causation.** The data represent a cross-sectional design. The
coefficients describe differences between people, not the effect of changing a person's
activity or weight. In real data, low QoL could also lead to lower activity, and
unmeasured factors could affect both.

About 70% of the variation in QoL was not explained by the model, so predictions for
individuals are imprecise.

## 7. Assumptions

| Assumption | Verdict | Implication for inference |
|---|---|---|
| Linearity | Met | Straight-line effects describe the data adequately. The loess curves stayed within about 1.5 QoL points of zero over the middle 90% of values |
| Independence | Met | Each person was simulated separately, so the standard errors do not need a correction for clustering |
| Normality of residuals | Met | Shapiro–Wilk p = 0.548. The highest few residuals fell below the Q–Q line, which has little effect on inference at n = 400 |
| Equal variance | Met | Breusch–Pagan p = 0.695, so the usual standard errors are appropriate |
| No multicollinearity | Met | The highest VIF was 1.02, so the separate associations can be estimated reliably |
| No unduly influential points | Minor violation | 81 rows crossed at least one strict cut-off, but the largest Cook's distance was only 0.018 |

Values are for Model 1. Model 2 gave the same verdicts.

Influential points did not change the conclusions from Model 1. Removing any single
person never moved a coefficient across p = 0.05. Removing the four people whose QoL
had been cut off at 100 changed the coefficients by 1.7% to 13.5%, and all three
remained significant. The interaction also remained non-significant (p = 0.638).

## 8. Recovery of the true parameters

Because the data were simulated, the estimates can be compared with the values that
generated them.

| Quantity (Model 2) | True | Estimate | 95% CI | Covered |
|---|---|---|---|---|
| Intercept | 64.00 | 62.34 | 59.10 to 65.57 | Yes |
| Years working | −0.15 | −0.17 | −0.27 to −0.06 | Yes |
| Physical activity (not obese) | 2.50 | 2.83 | 2.24 to 3.41 | Yes |
| Obesity, at activity 0 | −15.00 | −5.92 | −11.67 to −0.17 | No |
| Interaction | 1.50 | −0.48 | −1.71 to 0.75 | No |
| Residual SD | 10.00 | 10.27 | 9.60 to 11.03 | Yes |
| Activity slope, obese† | 4.00 | 2.34 | 1.26 to 3.42 | No |
| Obesity gap at activity 2.5† | −11.25 | −7.12 | −10.34 to −3.89 | No |
| Obesity gap at activity 5† | −7.50 | −8.32 | −10.89 to −5.75 | Yes |
| Obesity gap at activity 7.5† | −3.75 | −9.52 | −14.17 to −4.87 | No |

Years working, the activity slope in non-obese people and the residual SD were recovered
well. The obesity gap was also recovered near the centre of the data, at an activity
score of 5.

The interaction was not recovered. A true interaction of 1.50 exists in the simulation,
so failing to detect it is a **Type II error**. The estimate lay 3.2 standard errors†
below the true value, which is unusual for sampling variation alone. The obesity
coefficient was missed for the same reason: the two estimates are strongly negatively
correlated (r = −0.91†), so an error in one is accompanied by an opposite error in the
other.

Limited power also played a part. In 2,000 simulated datasets of this design, the
interaction was significant in only 67% (`output/tables/design_check.csv`). The same
simulations gave an average interaction of 1.49, so the method itself is not biased.

Consequently, Model 1 is the correct choice under the pre-set rule, but it is not the
model that generated the data. It averages over a difference in slopes that this sample
does not show.

## 9. Prediction equation

The final model is†:

> Predicted QoL = 62.791 − 0.166 × years working + 2.716 × physical activity
> − 7.960 × obese

where obese = 1 for obese and 0 for not obese.

**Worked example.** Consider two people who have each worked for 15 years and have an
activity score of 5, calculated with `predict()`:

| Person | Predicted QoL† | 95% CI for the mean† | 95% prediction interval† |
|---|---|---|---|
| Not obese | 73.9 | 72.7 to 75.1 | 53.7 to 94.1 |
| Obese | 65.9 | 63.8 to 68.1 | 45.6 to 86.2 |

The difference between them is the obesity coefficient, 7.96 points. The confidence
interval refers to the average QoL of such people, and the much wider prediction
interval refers to one individual.

## 10. Limitations and suggestions for improvement

**Limitations**

1. **Simulated data.** The results illustrate the method and are not evidence about real
   workers. Several parameters were assumptions, not published estimates.
2. **Cross-sectional design.** Only associations can be described, not causes or changes
   over time.
3. **Ceiling effect.** Four QoL values were cut off at 100, which slightly weakens the
   estimated associations.
4. **Few obese participants at the extremes of activity.** Only 8 obese people scored
   above 7 and 4 scored below 1, so the slope in this group is imprecise.
5. **A single seed.** The results describe one random sample, and this sample happened to
   give an interaction far from its true value.
6. **Limited power** for the interaction (67%).
7. **Timing of decisions.** The hypotheses were written, and the rule for choosing the
   final model was set, after some exploration of the data, so they were not fully
   pre-specified.
8. **Few covariates.** Age, sex, income and chronic illness were not included.

**Suggestions**

1. Increase the sample size, or recruit similar numbers of obese and non-obese people, to
   raise the power for the interaction.
2. Repeat the analysis over many seeds and report the distribution of the estimates.
3. Fix the hypotheses and the analysis plan before looking at the data.
4. Use a model that allows for the ceiling, such as Tobit regression, if many values are
   cut off.
5. In a real study, use a longitudinal design, validated measures and a wider set of
   confounders.

## 11. Conclusion

Higher physical activity was associated with higher QoL, while obesity and more years of
working were associated with lower QoL, after adjustment for each other. The differences
for physical activity and obesity were large enough to be of practical interest, whereas
the difference for years working was small. There was no significant evidence that obesity
modified the association between physical activity and QoL, so the main-effects model was
retained. Because the simulation did contain an interaction, this result also shows that
a non-significant finding in one sample does not prove that an effect is absent.

## References (checked 21 December 2026)

Full records are in `references.bib`.

- Half a standard deviation as an illustrative benchmark (section 6): Norman et al. 2003;
  the 2004 follow-up notes that others argue for about 0.3 SD
- Change in the estimate as a sign of confounding (section 3): Mickey and Greenland 1989
- Linear regression with non-normal outcomes in large samples (section 7): Lumley et al. 2002
- Cut-offs for Cook's distance, DFBETAS, leverage and VIF (section 7): UCLA Statistical
  Methods and Data Analytics
- Low power of tests for interaction (sections 8 and 10): Brookes et al. 2004
- Tobit regression for outcomes with a ceiling (section 10): Austin et al. 2000
- Physical activity and QoL: Bize et al. 2007. Obesity and QoL: Ul-Haq et al. 2013. No
  source was checked for years working, so that direction is labelled an assumption.
