# Research Design

## Working Title

Does Public Money Follow Multidimensional Need? A Machine Learning Audit of Deprivation-Based Funding Allocation in England

## Motivation

The English Indices of Deprivation are often used as a compact measure of need. That compactness is useful for policy, but it creates a measurement problem: a local authority can have a moderate average IMD score while containing specific deprivation structures that matter for social mobility, housing access or local service pressure.

The earlier PCA analysis showed that PC1 closely tracks broad deprivation intensity, while PC2 and PC3 isolate housing, service-access and living-environment structures. This project asks whether actual funding formulas respond to those secondary structures or mainly follow the headline deprivation dimension.

## Main Research Questions

1. How much of actual funding allocation per capita can be explained by headline IMD alone?
2. Do domain-level features and PCA-derived features improve prediction of allocation?
3. Which deprivation domains appear most influential in allocation patterns?
4. Which local authorities have high multidimensional need but low actual allocation relative to modelled need?
5. Do PC2 and PC3 profiles reveal places that average IMD-based formulas are less likely to prioritise?

## Unit Of Analysis

Primary unit:

- Funding authority, because Recovery Grant is paid to a mixture of lower-tier districts, unitary authorities, metropolitan districts, London boroughs and shire county councils.

Secondary unit:

- LSOA, used only to construct distributional features within each local authority.

## Outcome Variables

Baseline descriptive outcome:

- Allocation per resident.

Definition:

> Total Recovery Grant allocation divided by the total resident population of the funding authority.

This answers a simple descriptive question: how much Recovery Grant money is attached to each resident if the grant were spread evenly across the whole authority?

Fairness outcomes:

- Allocation per deprived resident.
- Allocation per deprived LSOA.

Definitions:

> Allocation per deprived resident = total Recovery Grant allocation divided by the number of residents living in LSOAs in IMD deciles 1-2.

> Allocation per deprived LSOA = total Recovery Grant allocation divided by the number of LSOAs in IMD deciles 1-2.

These are not official government formulas. They are diagnostic denominators. They ask whether areas with concentrated deprivation receive comparable funding intensity once the denominator is need rather than total population.

Alternative:

- Eligibility or non-eligibility for targeted funding.
- Allocation share of national programme budget.
- Binary high-allocation indicator.

## Core Predictors

Headline measures:

- Average IMD score.
- Share of LSOAs in IMD decile 1.
- Share of LSOAs in IMD deciles 1-2.

Domain measures:

- Population-weighted mean income score.
- Population-weighted mean employment score.
- Population-weighted mean education score.
- Population-weighted mean health score.
- Population-weighted mean crime score.
- Population-weighted mean barriers to housing and services score.
- Population-weighted mean living environment score.

Distributional measures:

- LSOA count.
- Population.
- Within-authority standard deviation of IMD.
- Share of LSOAs that are income-health hotspots.
- Share of LSOAs that are high PC2 outside IMD deciles 1-2.

PCA measures:

- Mean PC1.
- Mean PC2.
- Mean PC3.
- Share of LSOAs in top PC2 quintile.
- Share of LSOAs in top PC3 quintile.

Social mobility measures to add:

- Youth claimant rate, preferably age 18-24.
- NEET rate for 16-17 year olds.
- Public transport access, preferably average journey time to employment centres, further education or key services by public transport/walking.

## Identification Caution

This is not a causal estimate of government decision-making. It is a predictive and diagnostic audit. The strongest claim is:

> Different operational definitions of need would change which places appear under-recognised by allocation formulas.

The claim should be diagnostic because the project observes an allocation and a set of area characteristics at roughly the same point in time. It can show whether the allocation is consistent with different definitions of need, but it cannot prove that one variable caused the allocation without stronger evidence about the decision process.

A causal version would require:

- The exact formula inputs used by government, including council tax base, Core Spending Power, tier weights, caps and de minimis rules.
- A clear policy timeline showing which data were available before the allocation decision.
- Historical allocations before and after Recovery Grant introduction.
- Comparable authorities that were differentially exposed to the formula.
- A credible identification strategy, such as a formula-threshold design, difference-in-differences around the introduction of the grant, or a full formula reconstruction with counterfactual simulations.

The most ambitious causal question would be:

> Did the Recovery Grant formula cause funding to move toward places with higher multidimensional deprivation, relative to the previous local government finance baseline?

That would require pre-Recovery baseline funding data, the official resource-side inputs and a defensible counterfactual.

## Fairness Definition

The fairness lens is allocation consistency:

> Authorities with similar or higher multidimensional need should not receive systematically lower funding per deprived resident or deprived LSOA, unless the programme's stated policy rules justify that difference.

This can be tested by residuals:

- Positive residual: actual need-adjusted allocation exceeds modelled allocation.
- Negative residual: actual need-adjusted allocation falls below modelled allocation.

The most important cases are high-need authorities with large negative residuals.
