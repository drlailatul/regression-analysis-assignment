# Introduction (draft): question, objectives, hypotheses and variables

## 1. Research question

Among working adults, how are years working, physical activity and obesity
associated with quality of life (QoL), and does obesity modify the effect of
physical activity on QoL?

## 2. Objectives

**General objective**

To examine how years working, physical activity and obesity are associated with
QoL among working adults, and whether obesity modifies the effect of physical
activity.

**Specific objectives**

1. To estimate the crude association of years working, physical activity and
   obesity, each on its own, with QoL.
2. To estimate the adjusted association of each covariate with QoL, controlling
   for the other two.
3. To determine whether the association between physical activity and QoL differs
   between obese and non-obese adults (physical activity × obesity interaction).
4. To identify which model best explains QoL by comparing the models with and
   without the interaction.

## 3. Hypotheses

All tests are two-sided with a significance level of 0.05. β is a population
regression coefficient. Obesity is coded 1 = obese and 0 = not obese.

### 3.1 Crude associations

One simple linear regression per covariate: QoL = β₀ + βX + ε

| Covariate | H0 | H1 |
|---|---|---|
| Years working | β = 0: years working is not associated with QoL | β ≠ 0: years working is associated with QoL |
| Physical activity | β = 0: physical activity is not associated with QoL | β ≠ 0: physical activity is associated with QoL |
| Obesity | β = 0: mean QoL is the same in obese and non-obese adults | β ≠ 0: mean QoL differs between obese and non-obese adults |

### 3.2 Adjusted associations (Model 1)

QoL = β₀ + β₁ years working + β₂ physical activity + β₃ obesity + ε

| Covariate | H0 | H1 |
|---|---|---|
| Years working | β₁ = 0: not associated with QoL, controlling for physical activity and obesity | β₁ ≠ 0: associated with QoL, controlling for physical activity and obesity |
| Physical activity | β₂ = 0: not associated with QoL, controlling for years working and obesity | β₂ ≠ 0: associated with QoL, controlling for years working and obesity |
| Obesity | β₃ = 0: no difference in mean QoL, controlling for years working and physical activity | β₃ ≠ 0: a difference in mean QoL, controlling for years working and physical activity |

### 3.3 Interaction (Model 2)

QoL = β₀ + β₁ years working + β₂ physical activity + β₃ obesity
+ β₄ (physical activity × obesity) + ε

| H0 | H1 |
|---|---|
| β₄ = 0: the slope of QoL on physical activity is the same in obese and non-obese adults | β₄ ≠ 0: the slope differs, so obesity modifies the association |

In Model 2, β₂ is the physical activity slope in non-obese adults, β₂ + β₄ is the
slope in obese adults, and β₃ is the obesity difference when physical activity is
0. These are not the same quantities as β₂ and β₃ in Model 1.

### 3.4 Overall model (F-test)

| Model | H0 | H1 |
|---|---|---|
| Model 1 | β₁ = β₂ = β₃ = 0: the model explains no variation in QoL | At least one of these β ≠ 0 |
| Model 2 | β₁ = β₂ = β₃ = β₄ = 0: the model explains no variation in QoL | At least one of these β ≠ 0 |

## 4. Variables

| Name | Role | Type | Unit or levels | Reference category |
|---|---|---|---|---|
| Quality of life (`qol`) | Outcome | Continuous | Score, 0–100; higher is better | Not applicable |
| Physical activity (`phys_activity`) | Exposure | Continuous | Score, 0–10; higher is more active | Not applicable |
| Obesity (`obesity`) | Effect modifier; also a covariate | Categorical (binary) | Not obese, obese | Not obese |
| Years working (`years_working`) | Covariate | Continuous | Years, 0–40 | Not applicable |

## 5. Expected direction of effects

| Effect | Expected direction | Reason |
|---|---|---|
| Years working | Negative (small) | Longer working life goes with older age, accumulated work strain and more chronic illness. |
| Physical activity | Positive | Regular activity improves physical function, mood and sleep. |
| Obesity | Negative | Obesity is linked to chronic disease, pain, reduced mobility and stigma. |
| Physical activity × obesity | Positive (steeper slope in obese adults) | Obese adults tend to start from lower QoL, so they have more room to benefit from being active. |

The direction of the interaction is the least certain of the four. The slope could
instead be flatter in obese adults if pain or limited mobility reduces the benefit
of activity, which is why the test is two-sided.
