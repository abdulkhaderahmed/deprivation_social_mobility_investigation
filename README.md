# Deprivation And Funding Allocation Fairness Audit

Author: Abdul Khader Ahmed  
Email: abdulkhaderahmed7@gmail.com

This repository documents a staged data science and public policy project using the English Indices of Deprivation 2025 and Recovery Grant 2026-27 allocations.

The project began as a question about social mobility and measurement:

> How do we measure opportunity when much of it arrives as hidden scaffolding?

It then became a technical project about deprivation measurement, spatial inequality and funding allocation fairness.

## Project Stages

### 1. Income-Health Compounding

Script:

- [`01_iod2025_analysis.R`](01_iod2025_analysis.R)

Main idea:

- Identify LSOAs that are in the worst national quintile for both income deprivation and health deprivation.
- Test whether this overlap is spatially clustered.
- Build an interactive Leaflet map of income-health compound hotspots.

Key outputs:

- [`outputs/figures/02_income_health_interaction.png`](outputs/figures/02_income_health_interaction.png)
- [`outputs/figures/04_interactive_map_snapshot.png`](outputs/figures/04_interactive_map_snapshot.png)
- [`outputs/iod2025_interactive_map.html`](outputs/iod2025_interactive_map.html)
- [`outputs/tables/key_findings.csv`](outputs/tables/key_findings.csv)
- [`outputs/tables/spatial_clustering_tests.csv`](outputs/tables/spatial_clustering_tests.csv)

### 2. PCA Deprivation Structure

Script:

- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R)

Main idea:

- Use principal component analysis on the seven IoD domains to test whether the headline IMD score compresses distinct deprivation structures.
- Compare PCA-derived domain contributions with official IMD weights.
- Add sensitivity checks, leave-one-domain-out checks and bootstrap loading stability.

Key outputs:

- [`outputs/pca/figures/10_pc2_policy_discordance_map.png`](outputs/pca/figures/10_pc2_policy_discordance_map.png)
- [`outputs/pca/figures/11_pc3_loading_contrast.png`](outputs/pca/figures/11_pc3_loading_contrast.png)
- [`outputs/pca/figures/08_bootstrap_loading_stability.png`](outputs/pca/figures/08_bootstrap_loading_stability.png)
- [`outputs/pca/tables/pca_domain_loadings.csv`](outputs/pca/tables/pca_domain_loadings.csv)
- [`outputs/pca/tables/pca_component_correlations.csv`](outputs/pca/tables/pca_component_correlations.csv)
- [`outputs/pca/pca_interpretation_note.md`](outputs/pca/pca_interpretation_note.md)

### 3. Recovery Grant Funding Fairness Audit

Folder:

- [`funding_allocation_fairness`](funding_allocation_fairness)

Main idea:

- Scrape Recovery Grant 2026-27 allocations from GOV.UK.
- Aggregate LSOA deprivation features to the correct funding-authority geography.
- Calculate allocation per resident, allocation per deprived resident and allocation per deprived LSOA.
- Fit baseline, domain-level and PCA-enhanced models.
- Use residuals as diagnostic flags for high-need, low-allocation authorities.

Key outputs:

- [`funding_allocation_fairness/dashboard/recovery_grant_dashboard.html`](funding_allocation_fairness/dashboard/recovery_grant_dashboard.html)
- [`funding_allocation_fairness/outputs/tables/model_comparison.csv`](funding_allocation_fairness/outputs/tables/model_comparison.csv)
- [`funding_allocation_fairness/outputs/tables/fairness_residual_audit.csv`](funding_allocation_fairness/outputs/tables/fairness_residual_audit.csv)
- [`funding_allocation_fairness/docs/methodology_audit_and_critique.md`](funding_allocation_fairness/docs/methodology_audit_and_critique.md)
- [`funding_allocation_fairness/outputs/memo/recovery_grant_policy_memo_outline.md`](funding_allocation_fairness/outputs/memo/recovery_grant_policy_memo_outline.md)

## Master Walkthrough

The tutorial-style explanation of the whole project is here:

- [`MASTER_WALKTHROUGH.md`](MASTER_WALKTHROUGH.md)

It explains the project chronologically, describes the technical methods, critiques the assumptions, and points to the specific code sections that made the analysis more sophisticated.

## Running The Project

Install the core R packages:

```r
source("requirements.R")
```

Run the first-stage LSOA analysis:

```bash
Rscript 01_iod2025_analysis.R
```

Run the PCA analysis:

```bash
Rscript 02_iod2025_pca_deprivation.R
```

Run the Recovery Grant funding audit:

```bash
cd funding_allocation_fairness
Rscript R/99_run_all.R
```

## Main Caveat

This project is diagnostic, not causal. It can show whether Recovery Grant allocations look unusual under alternative definitions of deprivation need. It cannot prove that government underfunded specific authorities unless the full formula is reconstructed, including council tax base, fiscal capacity, service-tier responsibilities, caps, guarantees and historical baselines.

That caveat is part of the point: measurement choices shape which places the state sees first.

