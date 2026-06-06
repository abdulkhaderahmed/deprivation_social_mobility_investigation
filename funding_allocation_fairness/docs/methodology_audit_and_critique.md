# Methodology Audit And Critique

## Purpose Of This Note

This note documents the current Recovery Grant fairness project from beginning to end. It explains the methodology, critiques each step, lists assumptions, and gives prescriptive recommendations for improving the analysis.

The central question is:

> Does Recovery Grant funding follow multidimensional deprivation need, or does a simple allocation analysis miss important policy and fiscal factors that government is likely accounting for?

The current answer is diagnostic, not causal. The project is useful because it tests allocation consistency under alternative definitions of need. It is not yet strong enough to claim that government has underfunded particular authorities, because the official Recovery Grant formula also accounts for resource capacity, service-tier responsibilities, caps and grant rules.

## Sources Used

- IoD2025 Technical Report: https://assets.publishing.service.gov.uk/media/68ff59c80f801e57b5bef907/ID_2025_Technical_Report.pdf
- Recovery Grant Determination 2026 to 2027: https://www.gov.uk/government/publications/recovery-grant-determination-2026-to-2027/recovery-grant-determination-2026-to-2027
- Recovery Grant methodology technical note 2025 to 2026: https://assets.publishing.service.gov.uk/media/679b3f68abe77b74cc146bbf/Recovery_Grant_Technical_Note_2024-25.pdf

The IoD technical report is important because it shows that the official IMD is not a simple data-driven PCA. The domain structure is conceptual, the domain weights are explicit and normative, and the methodology uses shrinkage, factor analysis, transformed ranks and quality assurance. The Recovery Grant technical note is important because it says the grant is based on the relationship between an authority's share of need and share of resource, where need is based on deprivation and population, and resource is based on council tax base.

## Process Summary

The current workflow is:

1. Start with IoD2025 LSOA-level data.
2. Join PCA scores from the earlier deprivation analysis.
3. Aggregate LSOA features to funding-authority level.
4. Scrape Recovery Grant 2026-27 allocations from GOV.UK Annex A.
5. Match funding authorities to deprivation features.
6. Define allocation per resident, allocation per deprived resident and allocation per deprived LSOA.
7. Fit simple linear models to explain allocation per deprived resident.
8. Produce residual-based diagnostic outputs and a static dashboard.

Current outputs:

- `data/processed/authority_deprivation_features.csv`
- `data/raw/allocation_targets/recovery_grant_2026_27.csv`
- `data/processed/allocation_modelling_panel.csv`
- `outputs/tables/model_comparison.csv`
- `outputs/tables/fairness_residual_audit.csv`
- `dashboard/recovery_grant_dashboard.html`

## Step 1: Research Framing

### What We Did

We moved from a pure deprivation measurement project to a funding allocation fairness audit. The research question became: does public money follow multidimensional need?

### Assumptions

- Funding fairness can be partly assessed by comparing allocation intensity with deprivation intensity.
- Deprivation is a reasonable proxy for social need.
- Authorities with similar levels of deprivation should receive broadly comparable need-adjusted funding unless the official formula justifies differences.

### Critique

This is a strong public policy framing, but it risks being too morally direct if not handled carefully. Recovery Grant is not simply a deprivation grant. It is a local government finance instrument, and local government finance is partly about spending need, partly about revenue capacity, partly about service responsibilities, and partly about transitional protection.

### Prescriptive Judgment

Keep the fairness framing, but define it as allocation consistency rather than distributive justice. The current project should say:

> Given observable deprivation need, which authorities appear unusual in the distribution of Recovery Grant?

It should not say:

> These authorities are unfairly funded.

That stronger claim requires full formula reconstruction and a causal counterfactual.

## Step 2: IoD2025 Data Selection

### What We Did

We used the official IoD2025 LSOA-level file as the deprivation base. The features include:

- IMD score and decile.
- Seven domain scores.
- LSOA population denominator.
- Income-health hotspot indicators from the earlier analysis.
- PCA-derived PC1, PC2 and PC3 scores.

### Assumptions

- IoD2025 is the best available current deprivation source.
- LSOA-level deprivation can be aggregated meaningfully to funding authorities.
- Population-weighted means are appropriate for authority-level summaries.

### Critique

The main weakness is temporal and methodological alignment. The Recovery Grant 2025-26 technical note refers to IMD2019 average scores, while this project uses IoD2025. The 2026-27 determination is current, but the project does not yet fully reconstruct the exact formula inputs used by government. This means the project is not measuring government formula compliance; it is measuring how the current allocation looks under a newer deprivation lens.

There is also an ecological risk. LSOA-level deprivation describes areas, not individuals. Saying "deprived resident" means "resident living in a highly deprived LSOA", not "person who is individually deprived".

### Prescriptive Judgment

The use of IoD2025 is defensible because the project is an updated diagnostic audit. However, the next refinement should run two parallel versions:

1. A formula-aligned version using IMD2019, matching the published Recovery Grant methodology.
2. A current-need version using IoD2025.

The difference between the two would itself become a useful finding: whether updated deprivation data changes the fairness story.

## Step 3: Geography And Aggregation

### What We Did

The first version used lower-tier local authority features. This was refined because Recovery Grant is paid to a mixture of lower-tier districts, unitary authorities, metropolitan districts, London boroughs and county councils.

The pipeline now downloads an ONS lookup from Local Authority Districts to County and Unitary Authorities, then builds:

- Lower-tier features.
- Funding-authority features.

### Assumptions

- County-level deprivation can be constructed by aggregating constituent LSOAs.
- A funding authority's deprivation profile can be summarised by its resident LSOAs.
- Matching by official authority codes and harmonised names is sufficient.

### Critique

This was an important correction. Without it, Lancashire County Council would have been incorrectly compared with West Lancashire district. However, the geography still has a structural weakness: service responsibilities differ by authority type. County councils provide different services from districts, and unitaries combine both. A single model across all authority types can mix unlike institutions.

### Prescriptive Judgment

The next model should include:

- Authority type indicators.
- Separate upper-tier and lower-tier models.
- Service responsibility weights, if available.
- Region controls.

The dashboard should also let users filter by authority type, because comparing county councils with districts without adjustment is methodologically weak.

## Step 4: Deprivation Feature Engineering

### What We Did

The pipeline aggregated LSOA features to authority level:

- Population total.
- Mean IMD score.
- Share of LSOAs in IMD decile 1.
- Share of LSOAs in IMD deciles 1-2.
- Domain score means.
- Income-health hotspot share.
- PC1, PC2 and PC3 means.
- PC2 policy-discordance share.

### Assumptions

- Population-weighted means reflect authority-level deprivation.
- IMD deciles 1-2 are a defensible threshold for "deprived".
- PC averages are meaningful at authority level.

### Critique

Mean deprivation can hide internal inequality. An authority with a few extremely deprived LSOAs and many affluent LSOAs may look moderate. This was the original critique of additive and average measures, so the project must not reproduce the same weakness at authority level.

The decile 1-2 threshold is also arbitrary. It is intuitive, but not inevitable. Government often uses more nuanced "extent" measures, including weighted populations in the most deprived 30 percent of LSOAs. The IoD technical report explicitly notes that different higher-area summaries describe different aspects of deprivation, and no single summary is the uniquely true measure.

### Prescriptive Judgment

Add distributional features:

- Extent-style measure: weighted population in the most deprived 30 percent of LSOAs.
- Share of population in IMD decile 1.
- Share of population in IMD deciles 1-2.
- 90th percentile IMD score.
- Within-authority IMD variance.
- Concentration index or Gini-style measure for deprivation.

This would make the analysis more faithful to the official IoD approach and less reliant on mean scores.

## Step 5: PCA Features

### What We Did

The earlier PCA projected LSOAs onto PC1, PC2 and PC3:

- PC1 captured broad deprivation intensity.
- PC2 separated housing/services and living environment pressures.
- PC3 contrasted living environment with housing/services barriers.

These PCA scores were averaged to funding-authority level.

### Assumptions

- PCA features contain useful latent structure not captured by headline IMD.
- PC averages remain interpretable after aggregation.
- Standardised raw domain scores are an appropriate feature space.

### Critique

This is the part most likely to be challenged. PCA is mathematically elegant but not necessarily policy-superior. It weights domains according to variance and covariance, not according to social harm, policy relevance, data reliability or democratic legitimacy.

The official IoD weights diverge from a purely mathematical approach for good reasons. The IoD technical report states that there is no ultimate method for measuring multiple deprivation, and that weights should be explicit and based on clear criteria. It gives higher weights to income and employment partly because of conceptual importance and partly because the indicators are robust. It also notes empirical studies and consultations supported the existing weights.

Therefore, the PCA should not be presented as "better than government weighting". It should be presented as an audit lens:

> If we let the covariance structure speak, which secondary deprivation dimensions become visible?

### Prescriptive Judgment

Keep PCA as a secondary diagnostic, not a replacement index. Improve it by adding:

- PCA using transformed domain scores, not only raw domain scores.
- Factor analysis, to mirror parts of the official method.
- Confirmatory factor analysis testing whether the seven-domain structure holds.
- Sparse PCA or rotated factor loadings for interpretability.
- Comparison against official IMD average score, extent, scale and rank measures.

The most sophisticated claim is not "PCA proves government underweighted housing". It is:

> PCA reveals that housing/services and living environment form a distinct empirical axis, which may be relevant when analysing allocation formulas that rely heavily on average deprivation.

## Step 6: Recovery Grant Scraping And Matching

### What We Did

The pipeline scraped Annex A of the Recovery Grant Determination 2026 to 2027 and matched all 160 authorities to the authority-level deprivation features.

### Assumptions

- Annex A is the correct allocation table.
- The scraped table is complete.
- Name harmonisation and authority-code matching are sufficient.

### Critique

This part is strong as a data pipeline. The main weakness is not scraping but interpretation. Annex A gives the final allocation, but final allocation is not simply a function of deprivation. It reflects a formula that includes need, resources, authority tier, caps and de minimis rules. The Recovery Grant methodology note says need is based on deprivation and population, while resource is based on council tax base.

If the model omits resource capacity, then negative residuals may not mean deprivation was overlooked. They may mean the authority has a stronger council tax base, different service responsibilities, or is affected by formula caps.

### Prescriptive Judgment

The next version must add official fiscal variables:

- Council tax base.
- Council Tax Requirement.
- Core Spending Power.
- Settlement Funding Assessment.
- Revenue Support Grant.
- service-tier indicators.
- whether allocation was affected by caps, guarantee, uplift or de minimis rules.

Without these, the project is a deprivation audit of allocations, not a full local government finance model.

## Step 7: Fairness Denominators

### What We Did

The project defines:

- Allocation per resident: allocation divided by total population.
- Allocation per deprived resident: allocation divided by residents in IMD deciles 1-2.
- Allocation per deprived LSOA: allocation divided by LSOAs in IMD deciles 1-2.

### Assumptions

- Need-adjusted fairness should be evaluated relative to concentrated deprivation.
- IMD deciles 1-2 are the relevant deprivation denominator.
- A resident in a deprived LSOA is an acceptable proxy for a deprived resident.

### Critique

These measures are intuitive but blunt. "Allocation per deprived resident" can become unstable for authorities with small numbers of deprived LSOAs. It can also penalise authorities with broad, moderate deprivation rather than concentrated severe deprivation. "Allocation per deprived LSOA" ignores population differences between LSOAs.

The phrase "deprived resident" is also technically imprecise. It should be described as "resident living in an LSOA in IMD deciles 1-2".

### Prescriptive Judgment

Keep all three measures, but add sensitivity checks:

- Per resident.
- Per resident in IMD decile 1.
- Per resident in IMD deciles 1-2.
- Per resident in IMD deciles 1-3.
- Per IoD extent-weighted resident.
- Per income-deprived person using income scale.
- Per employment-deprived person using employment scale.

This would make the fairness conclusion less dependent on one threshold.

## Step 8: Social Mobility Proxies

### What We Did

The project now reserves columns for:

- Youth claimant rate age 18-24.
- NEET rate age 16-17.
- Public transport access minutes.

These have not yet been joined.

### Assumptions

- Social mobility is not captured fully by education deprivation.
- Youth labour-market disconnection and transport access are relevant opportunity constraints.

### Critique

This is conceptually strong, but it introduces a data alignment challenge. NEET, youth unemployment and transport access may be published at different geographies, time periods and denominators. Joining them without care could create false precision.

Public transport access is especially complex: an average journey time can hide whether poor access affects the most deprived neighbourhoods or only rural areas. It also matters what destination is used: employment centres, further education, hospitals or key services.

### Prescriptive Judgment

Add these variables, but document:

- geography;
- year;
- denominator;
- whether values are resident-weighted;
- whether the variable is an outcome, a need proxy or a contextual constraint.

For social mobility, the best model would separate:

- deprivation need;
- opportunity infrastructure;
- fiscal resource capacity.

## Step 9: Modelling

### What We Did

The current model ladder fits linear models:

- IMD baseline model.
- domain-level model.
- PCA-enhanced model.

The first outcome is allocation per deprived resident.

Current first-pass result:

- Domain-level model explains more variation than the IMD-only baseline.
- PCA-enhanced model improves on IMD-only but does not outperform the domain-level model.

### Assumptions

- Allocation per deprived resident is a meaningful modelling target.
- Linear models are a useful baseline.
- Residuals can identify authorities that merit closer inspection.

### Critique

The modelling is currently too simplified. It omits the "resource" half of the Recovery Grant methodology. It also models a final allocation without reconstructing the formula. A low R-squared is not necessarily a failure of deprivation features; it may indicate that the government is considering fiscal capacity, tier weights and caps.

There is also a sample-size issue. With 160 authorities, complex machine learning may overfit quickly. XGBoost or random forests may look impressive but be less defensible unless cross-validation and interpretability are handled carefully.

### Prescriptive Judgment

Use model complexity in this order:

1. Formula reconstruction model: need plus resource.
2. Transparent linear model.
3. Elastic net for correlated predictors.
4. Random forest only for nonlinear diagnostic checks.
5. XGBoost only if cross-validated performance justifies it.

Do not lead with black-box ML. For this project, interpretability is more valuable than prediction.

## Step 10: Residual Fairness Audit

### What We Did

The residual audit compares actual need-adjusted allocation against predicted need-adjusted allocation from the PCA-enhanced model. Large negative residuals are treated as potential high-need, low-allocation cases.

### Assumptions

- Negative residuals are useful diagnostic flags.
- High multidimensional need can be summarised by a combination of PC1, PC2 and income-health hotspot share.

### Critique

Residuals can be misleading if the model is underspecified. If resource capacity is omitted, a negative residual may reflect a legitimate formula feature. If service responsibilities are omitted, residuals may reflect institutional differences rather than unfairness.

The current high-need flag is also crude. It uses a constructed multidimensional need rank rather than a validated need index.

### Prescriptive Judgment

Rename the residual output from "under-recognised" to "review flag" or "diagnostic flag". Add columns explaining possible reasons:

- high council tax base;
- low deprived resident denominator;
- lower-tier vs upper-tier status;
- cap or guarantee effect;
- unusual PC2/PC3 profile;
- high social mobility constraint.

This would make the dashboard more honest and more useful.

## Structural Weaknesses

The main structural weaknesses are:

1. Omitted resource side: council tax base and fiscal capacity are central to Recovery Grant.
2. Service-tier heterogeneity: districts, counties and unitaries have different responsibilities.
3. Temporal mismatch: IoD2025 may not be the same data used to determine Recovery Grant.
4. Threshold dependence: IMD deciles 1-2 are only one definition of concentrated deprivation.
5. Ecological inference risk: area deprivation is not individual deprivation.
6. Mean aggregation: authority averages can hide concentrated pockets of deprivation.
7. PCA interpretability: empirical components are not moral or policy weights.
8. No causal counterfactual: the project cannot yet say what would have happened under a different formula.

## Is The Methodology Too Simplified?

Yes, for a final policy claim. No, for a first diagnostic project.

It is too simplified if the claim is:

> Government allocation is unfair because some deprived places receive less than the model predicts.

It is acceptable if the claim is:

> A deprivation-only diagnostic model highlights authorities whose allocation looks unusual under alternative definitions of need.

The simplicity is currently useful because it makes the measurement problem visible. But the next version must account for fiscal capacity and formula design.

## Why Government Weightings May Diverge From Mathematical Weightings

A mathematical approach such as PCA weights variables according to covariance. It asks:

> Which combinations of variables explain the most variation in the dataset?

Government weighting asks a different question:

> Which domains should count more in an official measure of deprivation, given conceptual importance, robustness, policy continuity and public legitimacy?

This explains why government may not follow PCA weights. PCA might downweight housing barriers in PC1 because housing barriers do not covary strongly with income, employment and health. But that does not mean housing barriers are unimportant. It means they form a different axis of deprivation. The official IMD is not trying only to maximise explained variance; it is trying to measure multiple deprivation in a defensible and stable way.

The IoD technical report explicitly states that there is no ultimate method for combining domains. It says the weights are not arbitrary, but based on clear criteria: income and employment receive higher weights, and more robust indicators receive greater weight. The report also notes empirical work using survey, revealed preference and discrete choice methods, as well as consultation support for retaining weights.

Therefore, the right critique is not:

> The government ignored the mathematics.

The sharper critique is:

> A single official weighting scheme is necessary for policy administration, but alternative empirical decompositions can reveal secondary deprivation structures that matter for specific funding questions.

## What Would Improve The Analysis Most

Priority 1: Reconstruct The Official Formula

Add:

- council tax base;
- council tax support adjustment;
- Core Spending Power;
- service-tier expenditure weights;
- caps and de minimis rules;
- uplift and guarantee components.

Purpose:

- Separate "need not recognised" from "resource capacity accounted for".

Priority 2: Add Official Higher-Area IoD Summary Measures

Add:

- average score;
- average rank;
- extent;
- local concentration;
- income scale;
- employment scale.

Purpose:

- Avoid relying only on mean score and decile thresholds.

Priority 3: Add Social Mobility Variables

Add:

- NEET rate;
- youth claimant count;
- public transport access;
- adult skills;
- IDACI;
- school attainment or progression, if available.

Purpose:

- Move from deprivation intensity to opportunity constraint.

Priority 4: Add Sensitivity Checks

Test:

- IMD decile 1 only;
- IMD deciles 1-2;
- IMD deciles 1-3;
- extent-weighted population;
- income scale denominator;
- employment scale denominator;
- IoD2019 versus IoD2025.

Purpose:

- Check whether findings depend on one arbitrary definition of "deprived".

Priority 5: Improve Modelling

Use:

- authority-type fixed effects;
- region fixed effects;
- elastic net;
- random forest feature importance;
- spatial cross-validation;
- bootstrap confidence intervals around residual rankings.

Purpose:

- Improve robustness without sacrificing interpretability.

## What A Causal Version Would Require

A causal version would ask:

> Did the Recovery Grant formula cause funding to move toward authorities with greater multidimensional need, compared with the previous local government finance baseline?

To answer that, the project would need:

- pre-Recovery funding baseline;
- exact formula variables;
- authorities' exposure to the formula;
- information on caps, guarantees and transitional protections;
- multiple years of allocations;
- a credible comparison group;
- outcome data after allocation, such as service outcomes, youth unemployment, NEET rates or mobility-related indicators.

Possible causal strategies:

- Difference-in-differences: compare high-exposure and low-exposure authorities before and after Recovery Grant.
- Formula simulation: reconstruct official allocations and simulate counterfactual weights.
- Threshold design: use discontinuities if eligibility or caps create sharp thresholds.
- Panel model: track funding and outcomes over time with authority and year fixed effects.

Until then, the analysis should remain a diagnostic audit.

## Final Prescriptive Judgment

The project is promising because it connects measurement, machine learning and public finance in a way that is genuinely relevant to data science and public policy. Its strongest current contribution is not the model itself; it is the reframing of deprivation data as an allocation audit.

However, the methodology must become more formula-aware before it can make strong fairness claims. The immediate next step is not a more complex machine learning model. It is a better policy model:

1. Reconstruct more of the Recovery Grant formula.
2. Add council tax base and resource capacity.
3. Compare IoD2019 and IoD2025 need measures.
4. Add social mobility constraints.
5. Then use machine learning to test nonlinearities and interactions.

The best final claim would be:

> This project does not prove that Recovery Grant is unfair. It shows how different definitions of need change the authorities a policymaker would inspect, and why allocation formulas should be audited not only against headline IMD, but against multidimensional and opportunity-related measures of deprivation.

