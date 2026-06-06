# Modelling Plan

## Modelling Philosophy

This project should not hide behind a black-box model. The best design is a ladder:

1. Start with a transparent baseline.
2. Add richer deprivation features.
3. Add machine learning only when it reveals nonlinear or interaction effects.
4. Explain the model with feature importance and residual diagnostics.

## Model Ladder

### Model 1: IMD-only baseline

Purpose:

- Tests how much allocation is explained by average deprivation alone.

Formula:

`allocation_per_deprived_resident ~ population_total + deprived_resident_count + imd_score_mean + imd_decile_1_2_share`

Keep `allocation_per_resident` as the descriptive baseline, but use `allocation_per_deprived_resident` as the first fairness outcome.

### Model 2: Domain-level linear model

Purpose:

- Tests whether individual domains improve on headline IMD.

Features:

- Income, employment, education, health, crime, barriers and living environment.
- Population.
- Share of LSOAs in most deprived deciles.
- Deprived resident count.
- Deprived LSOA count.

### Model 3: PCA-enhanced model

Purpose:

- Tests whether latent deprivation structures matter.

Features:

- PC1, PC2, PC3.
- High-PC2 share.
- High-PC3 share.

### Model 4: Social-mobility-enhanced model

Purpose:

- Tests whether opportunity-relevant variables add signal beyond standard deprivation.

Features:

- Youth claimant rate age 18-24.
- NEET rate age 16-17.
- Public transport journey time to employment, further education or key services.

### Model 5: Elastic net

Purpose:

- Handles correlated features while preserving interpretability.

R package:

- `tidymodels`

### Model 6: Random forest or boosted trees

Purpose:

- Detects nonlinearities and interactions.

R packages:

- `ranger`
- `xgboost`

### Model Explanation

Recommended outputs:

- Permutation feature importance.
- SHAP values if using XGBoost.
- Partial dependence for PC2 and PC3.
- Residual maps.

## Cross-Validation

Use repeated cross-validation where possible. If spatial leakage becomes a concern, use region-blocked cross-validation so that nearby local authorities do not appear in both train and test folds.

## Main Fairness Diagnostic

Create a residual score:

`funding_gap = actual_need_adjusted_allocation - predicted_need_adjusted_allocation`

Flag authorities with:

- high multidimensional need;
- high PC2 or PC3;
- below-median allocation per deprived resident or deprived LSOA;
- large negative residuals.

These are the strongest candidates for "under-recognised need".
