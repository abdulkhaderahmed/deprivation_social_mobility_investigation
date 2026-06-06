# Master Walkthrough: From Deprivation Measurement To Funding Allocation Fairness

Author: Abdul Khader Ahmed  
Email: abdulkhaderahmed7@gmail.com

## What This Repository Shows

This repository is a staged data science and public policy project. It starts with a simple but policy-relevant question:

> If government uses deprivation data to see places, what does it miss when that data is compressed into a single score?

The project develops in three stages:

1. LSOA-level income-health compounding.
2. PCA analysis of latent deprivation structure.
3. Recovery Grant funding allocation fairness audit.

The point is not to claim that the official Index of Multiple Deprivation is wrong. The stronger claim is that different operational definitions of need change which places a policymaker inspects first.

## Stage 1: Income-Health Compounding

### File

- [`01_iod2025_analysis.R`](01_iod2025_analysis.R)

### What The Code Does

The script loads the official IoD2025 LSOA file and reduces it to a tidy analysis dataset. The important section is the `transmute()` block, which selects the LSOA code, local authority name, IMD score, income score, health score and other domain variables.

Important code:

- [`01_iod2025_analysis.R`](01_iod2025_analysis.R#L148-L192): reads and cleans the raw IoD file.
- [`01_iod2025_analysis.R`](01_iod2025_analysis.R#L172-L191): creates quintiles, hotspot flags, normalised scores and the compound score.

The key feature-engineering decision is:

```r
sinkhole = income_quintile == 1 & health_quintile == 1
```

This defines a compound hotspot as an LSOA in the worst national quintile for both income deprivation and health deprivation.

### Why This Was Useful

The official IMD is an additive composite index. That is useful for ranking places, but it can make domain interactions harder to see. The income-health overlap turns the project from "where is deprivation high?" into "where do two forms of deprivation reinforce each other?"

### Econometric And Spatial Layer

The script fits an interaction model:

- [`01_iod2025_analysis.R`](01_iod2025_analysis.R#L265-L286)

The model includes:

```r
imd_score ~ income_norm * health_norm + other_domain_controls
```

The interaction term tests whether the relationship between income and IMD depends on the level of health deprivation.

The script also uses Moran's I to test whether compound deprivation is spatially clustered:

- [`01_iod2025_analysis.R`](01_iod2025_analysis.R#L288-L326)

This is what makes the analysis more than a scatterplot. It tests whether the identified pattern has spatial structure.

### Key Outputs

- [`outputs/figures/02_income_health_interaction.png`](outputs/figures/02_income_health_interaction.png)
- [`outputs/tables/key_findings.csv`](outputs/tables/key_findings.csv)
- [`outputs/tables/interaction_model_coefficients.csv`](outputs/tables/interaction_model_coefficients.csv)
- [`outputs/tables/spatial_clustering_tests.csv`](outputs/tables/spatial_clustering_tests.csv)
- [`outputs/iod2025_interactive_map.html`](outputs/iod2025_interactive_map.html)

### Main Finding

The analysis identified 4,670 income-health compound hotspots. Of these, 1,618 did not sit within the single most deprived IMD decile. This did not prove that IMD is wrong. It showed that domain overlap can change the policy story.

### Critique

The hotspot threshold is simple. Worst quintile on both domains is interpretable, but arbitrary. A stronger version would test multiple thresholds and use local indicators of spatial association rather than only global Moran's I.

## Stage 2: PCA Deprivation Structure

### File

- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R)

### What The Code Does

The script uses PCA on the seven IoD domain scores:

- income;
- employment;
- education;
- health;
- crime;
- barriers to housing and services;
- living environment.

Important code:

- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R#L164-L176): defines the seven domains and official weights.
- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R#L178-L199): reads the IoD file and runs `prcomp()`.

The PCA call is:

```r
pca_fit <- prcomp(domain_data, center = TRUE, scale. = TRUE)
```

`center = TRUE` subtracts each domain mean. `scale. = TRUE` standardises the variables so PCA is not dominated by domains measured on larger numerical scales.

### Why PCA Was Added

The official IMD is a weighted policy index. PCA is different. PCA asks: what latent dimensions explain the covariance structure of the data?

That is useful because it lets the project ask whether deprivation has empirical axes that the headline index compresses.

### Sign Orientation

PCA signs are arbitrary. The script flips components for interpretation:

- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R#L205-L225)

This makes higher PC1 correspond to higher deprivation, higher PC2 correspond to housing/services and living-environment pressure, and higher PC3 correspond to living-environment-heavy deprivation.

### Variance And Loadings

Important code:

- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R#L227-L245): computes variance explained and extracts loadings.

Key results:

- PC1 explains 60.6 percent of variation.
- PC2 explains 16.8 percent.
- PC3 explains 12.5 percent.

The strongest PC1 loadings are employment, income, health, education and crime. PC2 is mainly housing/services barriers and living environment. PC3 contrasts living environment against housing/services barriers.

### Sophistication Added

The first PCA would have been too simple on its own. The stronger version adds:

1. Comparison with official IMD weights.
2. Winsorised PCA.
3. Rank-percentile PCA.
4. Leave-one-domain-out checks.
5. Bootstrap loading stability.
6. PC2 policy-discordance mapping.
7. PC3 interpretation.

Important code:

- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R#L267-L277): compares official weights and squared PCA loading contributions.
- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R#L282-L316): sensitivity checks.
- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R#L318-L348): bootstrap loading intervals.
- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R#L688-L771): PC2 policy-discordance chart and map.
- [`02_iod2025_pca_deprivation.R`](02_iod2025_pca_deprivation.R#L773-L795): PC3 loading contrast.

### Key Outputs

- [`outputs/pca/figures/02_pca_biplot.png`](outputs/pca/figures/02_pca_biplot.png)
- [`outputs/pca/figures/10_pc2_policy_discordance_map.png`](outputs/pca/figures/10_pc2_policy_discordance_map.png)
- [`outputs/pca/figures/11_pc3_loading_contrast.png`](outputs/pca/figures/11_pc3_loading_contrast.png)
- [`outputs/pca/figures/08_bootstrap_loading_stability.png`](outputs/pca/figures/08_bootstrap_loading_stability.png)
- [`outputs/pca/tables/pca_domain_loadings.csv`](outputs/pca/tables/pca_domain_loadings.csv)
- [`outputs/pca/tables/pca_vs_official_weights.csv`](outputs/pca/tables/pca_vs_official_weights.csv)

### Main Finding

PC1 is highly correlated with headline IMD, but PC2 and PC3 reveal distinct housing, access and living-environment structures. This matters because a place can look moderate on broad deprivation intensity while still having a deprivation profile that matters for policy.

### Critique

PCA does not create morally superior weights. It weights domains according to variance and covariance, not social harm, democratic legitimacy or policy importance. This is why the project should not say "PCA proves the official weights are wrong." It should say "PCA reveals secondary deprivation structures worth auditing."

## Stage 3: Recovery Grant Funding Allocation Fairness

### Folder

- [`funding_allocation_fairness`](funding_allocation_fairness)

### Why This Stage Was Added

The PCA analysis was a measurement critique. The next question was whether measurement choices matter when public money is allocated.

The funding audit asks:

> Does Recovery Grant allocation follow multidimensional need, or does it look different when scaled by deprived residents and deprived LSOAs?

### Pipeline Overview

Run it with:

```bash
cd funding_allocation_fairness
Rscript R/99_run_all.R
```

The orchestrating script is:

- [`funding_allocation_fairness/R/99_run_all.R`](funding_allocation_fairness/R/99_run_all.R)

It runs:

1. Feature engineering.
2. Recovery Grant scraping.
3. Allocation target collection.
4. Modelling panel construction.
5. Social mobility proxy placeholders.
6. Model fitting.
7. Residual audit.
8. Static dashboard generation.

### Geography Correction

Recovery Grant is paid to a mixture of districts, unitary authorities, metropolitan districts, London boroughs and county councils. A naive lower-tier-only join would be wrong.

The more sophisticated version adds an ONS lower-tier-to-county/unitary lookup and builds features at funding-authority level.

Important code:

- [`funding_allocation_fairness/R/01_build_deprivation_features.R`](funding_allocation_fairness/R/01_build_deprivation_features.R): downloads the ONS lookup and creates both lower-tier and funding-authority features.

This was a major methodological correction. It prevents comparing Lancashire County Council with West Lancashire district, which would be a geography error.

### Recovery Grant Scraping

The script scrapes Annex A of the GOV.UK Recovery Grant determination:

- [`funding_allocation_fairness/R/02_download_recovery_grant_target.R`](funding_allocation_fairness/R/02_download_recovery_grant_target.R)

It uses `rvest` to read the HTML table, harmonises authority names, and writes:

- [`funding_allocation_fairness/data/raw/allocation_targets/recovery_grant_2026_27.csv`](funding_allocation_fairness/data/raw/allocation_targets/recovery_grant_2026_27.csv)

All 160 funded authorities matched to deprivation geography.

### Fairness Denominators

The modelling panel creates three allocation measures:

- allocation per resident;
- allocation per deprived resident;
- allocation per deprived LSOA.

Important code:

- [`funding_allocation_fairness/R/03_build_modelling_panel.R`](funding_allocation_fairness/R/03_build_modelling_panel.R)

Definitions:

```r
allocation_per_resident = allocation_gbp / population_total
allocation_per_deprived_resident = allocation_gbp / deprived_resident_count
allocation_per_deprived_lsoa = allocation_gbp / deprived_lsoa_count
```

The descriptive baseline is allocation per resident. The fairness lens is allocation per deprived resident and allocation per deprived LSOA.

### Modelling

The first modelling stage uses allocation per deprived resident as the outcome:

- [`funding_allocation_fairness/R/04_fit_models.R`](funding_allocation_fairness/R/04_fit_models.R)

The model ladder is:

1. IMD baseline.
2. Domain-level linear model.
3. PCA-enhanced model.

The current first-pass result:

- Domain model: R-squared around 0.243.
- PCA-enhanced model: R-squared around 0.196.
- IMD baseline: R-squared around 0.174.

This suggests that domain-level deprivation features explain more variation in allocation per deprived resident than headline IMD alone.

### Residual Audit

The residual audit compares actual need-adjusted allocation against predicted allocation:

- [`funding_allocation_fairness/R/05_explain_and_audit_allocations.R`](funding_allocation_fairness/R/05_explain_and_audit_allocations.R)

Output:

- [`funding_allocation_fairness/outputs/tables/fairness_residual_audit.csv`](funding_allocation_fairness/outputs/tables/fairness_residual_audit.csv)

Negative residuals are diagnostic flags. They do not prove underfunding. They identify authorities that merit closer inspection.

### Dashboard

The dashboard generator is:

- [`funding_allocation_fairness/R/06_generate_static_dashboard.R`](funding_allocation_fairness/R/06_generate_static_dashboard.R)

Output:

- [`funding_allocation_fairness/dashboard/recovery_grant_dashboard.html`](funding_allocation_fairness/dashboard/recovery_grant_dashboard.html)

The dashboard shows:

- total allocation;
- funded authorities;
- median allocation per resident;
- median allocation per deprived resident;
- median allocation per deprived LSOA;
- highest and lowest allocation per deprived resident;
- model residual watchlist.

## Methodology Critique

The full critique is here:

- [`funding_allocation_fairness/docs/methodology_audit_and_critique.md`](funding_allocation_fairness/docs/methodology_audit_and_critique.md)

The most important critique is that the current analysis is still too deprivation-focused to reconstruct Recovery Grant fully. Recovery Grant also depends on resource capacity, including council tax base. It may also be affected by caps, guarantees, de minimis rules and service-tier responsibilities.

The project is therefore diagnostic rather than causal.

## Why Diagnostic Rather Than Causal?

The project can answer:

> Under alternative definitions of need, which authorities look unusual?

It cannot yet answer:

> Did the government formula cause certain places to be underfunded?

A causal version would require:

- exact formula inputs;
- council tax base;
- Core Spending Power;
- service-tier responsibilities;
- caps and guarantees;
- historical funding baselines;
- multiple years of allocations;
- a credible counterfactual.

Possible causal strategies include formula reconstruction, difference-in-differences, threshold analysis or counterfactual simulations.

## Social Mobility Extension

The next version should add:

- NEET rates for 16-17 year olds;
- youth claimant rates for 18-24 year olds;
- public transport access to employment, education and services.

The placeholder template is:

- [`funding_allocation_fairness/data/raw/social_mobility/social_mobility_proxies_template.csv`](funding_allocation_fairness/data/raw/social_mobility/social_mobility_proxies_template.csv)

This matters because social mobility is not captured by education deprivation alone. Opportunity also depends on labour-market access, transport connectivity and youth disconnection from education or work.

## Application Materials

The application materials generated during the project are stored separately:

- [`application_materials/ucl_dspp_application.tex`](application_materials/ucl_dspp_application.tex)
- [`application_materials/ucl_dspp_application.pdf`](application_materials/ucl_dspp_application.pdf)

These are not the main research output, but they show how the analysis was translated into an MSc Data Science and Public Policy narrative.

## Best Current Project Claim

The strongest defensible claim is:

> This project does not prove that Recovery Grant is unfair. It shows how different definitions of deprivation need change the authorities a policymaker would inspect, and why allocation formulas should be audited not only against headline IMD, but against multidimensional and opportunity-related measures of disadvantage.

## Next Technical Improvements

Priority improvements:

1. Add council tax base and fiscal capacity variables.
2. Reconstruct more of the official Recovery Grant formula.
3. Compare IoD2019 and IoD2025 versions.
4. Add official higher-area IoD summaries: extent, scale and local concentration.
5. Add NEET, youth claimant and public transport access data.
6. Add authority-type and region controls.
7. Add elastic net and random forest models only after the formula-aware baseline is stronger.

The next move is not simply "more machine learning." It is better policy modelling first, then machine learning where it actually helps.

