# Policy Memo Outline

## Title

Does Recovery Grant Funding Follow Multidimensional Need?

## One-Sentence Finding

Recovery Grant can be assessed not only by pounds per resident, but by pounds per deprived resident and pounds per deprived LSOA; those need-adjusted rates reveal whether authorities with concentrated deprivation receive comparable funding intensity.

## Background

Recovery Grant is designed to support authorities affected by historic funding cuts. The official methodology uses deprivation and population as the need side of the formula and council tax base as the resource side. This project does not claim to reverse-engineer the official decision causally. It audits whether the resulting allocation is consistent with alternative definitions of multidimensional need.

## Method

- Scrape Annex A Recovery Grant allocations from GOV.UK.
- Build authority-level deprivation features from IoD2025 LSOA data.
- Add PCA-derived deprivation measures from the earlier analysis.
- Calculate allocation per resident, per deprived resident and per deprived LSOA.
- Fit baseline, domain-level and PCA-enhanced models.
- Use residuals to identify high-need authorities receiving less than modelled need would suggest.

## Diagnostic Rather Than Causal

The claim is diagnostic because we observe the allocation and authority characteristics, but not a complete causal counterfactual. A causal version would require the full formula inputs, council tax base, Core Spending Power, caps, de minimis rules, pre-Recovery funding baselines and a credible identification strategy.

## Social Mobility Extension

The next iteration will add:

- NEET rates for 16-17 year olds.
- Youth claimant rates for 18-24 year olds.
- Public transport access to employment, further education and key services.

These measures test whether Recovery Grant aligns with opportunity constraints, not only standard deprivation.

