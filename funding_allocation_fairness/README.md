# Funding Allocation Fairness Audit

This project extends the IoD2025 deprivation analysis into a machine learning and public finance audit.

Core question:

> Do local government funding allocations follow multidimensional deprivation need, or do average IMD-based formulas miss places with distinct deprivation profiles?

The project is designed around local authority funding, social mobility and local government finance. It builds on the earlier LSOA-level PCA work by aggregating deprivation features to local authority level, joining those features to programme-level funding allocations, then modelling allocation per head as a function of need.

## Project Logic

1. Build local-authority deprivation features from IoD2025 LSOA data.
2. Add PCA-derived measures from the earlier analysis: PC1, PC2 and PC3.
3. Join those features to funding allocation data.
4. Calculate allocation per resident, per deprived resident and per deprived LSOA.
5. Fit transparent and machine-learning models to predict need-adjusted allocation.
6. Use model residuals and feature importance to identify potential allocation blind spots.

## Main Outputs

- Local authority deprivation feature table.
- Combined allocation target table.
- Modelling panel.
- Model comparison table using allocation per deprived resident as the first fairness outcome.
- Residual fairness audit table.
- Maps and charts showing high-need, low-allocation areas.
- Dashboard and policy memo.

## Recommended First Funding Targets

1. Recovery Grant 2026-27: strongest local government finance fit and current first target.
2. UK Shared Prosperity Fund 2025-26: strong social mobility and local growth fit.
3. Changing Futures 2026-29: clear deprivation-population formula.
4. Gambling harms prevention funding 2026-27: useful example of IMD-adjusted population.

## Execution Order

Run from this folder:

```r
source("R/99_run_all.R")
```

The first script can run immediately because it uses local IoD and PCA outputs. The allocation and modelling scripts become fully active once raw funding allocation CSVs are added to `data/raw/allocation_targets/`.

The Recovery Grant target is now scraped automatically from GOV.UK Annex A.
