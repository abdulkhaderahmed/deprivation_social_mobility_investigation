# Data Sources

## Existing Local Data

- `../iod2025_file1.csv`
  - Official IoD2025 LSOA-level ranks, scores, deciles and population denominators.

- `../outputs/pca/tables/pca_lsoa_scores.csv`
  - LSOA-level PC1, PC2 and PC3 scores from the earlier PCA project.

## Official Methodology Context

- IoD2025 Technical Report:
  - https://assets.publishing.service.gov.uk/media/68ff59c80f801e57b5bef907/ID_2025_Technical_Report.pdf

Key methodological point:

The official IMD is not a simple PCA result. It is a conceptual composite index using domain-specific indicators, shrinkage, factor analysis in parts of the pipeline, transformation of ranks and explicit domain weights.

## Candidate Funding Targets

The first modelling target should be one programme with a clear allocation table and a stated formula. Start with one, then add more.

### Recovery Grant 2026-27

Use case:

- Local government finance.
- Strong fit for fiscal capacity, deprivation and local authority funding fairness.

Source:

- https://www.gov.uk/government/publications/recovery-grant-determination-2026-to-2027/recovery-grant-determination-2026-to-2027

Methodology source:

- https://assets.publishing.service.gov.uk/media/679b3f68abe77b74cc146bbf/Recovery_Grant_Technical_Note_2024-25.pdf

Important methodological point:

The Recovery Grant technical note says the grant targets authorities where the share of need is greater than the share of resource. Need is based on deprivation and population; resource is based on council tax base. Final allocations are also affected by caps, redistribution and a de minimis rule. This is why the project should be diagnostic unless the full formula is reconstructed.

The current pipeline scrapes Annex A from the 2026-27 determination and stores it as:

`data/raw/allocation_targets/recovery_grant_2026_27.csv`

### UK Shared Prosperity Fund 2025-26

Use case:

- Social mobility, local growth and place-based opportunity.

Source:

- https://www.gov.uk/government/publications/uk-shared-prosperity-fund-prospectus/ukspf-2025-26-allocations-methodology-note

### Changing Futures 2026-29

Use case:

- Clear deprivation-population formula.
- Useful benchmark for how government turns deprivation into place-based allocation.

Source:

- https://www.gov.uk/government/publications/phase-2-of-changing-futures-2026-to-2029-allocations-to-areas/phase-2-of-changing-futures-allocations-to-areas

### Gambling Harm Prevention Funding 2026-27

Use case:

- Simple and interpretable formula using population and IMD-adjusted population.

Source:

- https://www.gov.uk/government/publications/preventing-gambling-harms-local-council-funding-2026-to-2027/gambling-harm-prevention-local-council-funding-2026-to-2027

## Raw Allocation File Requirements

Place one CSV per funding programme in:

`data/raw/allocation_targets/`

Each CSV should contain, at minimum:

- `programme`
- `year`
- `authority_code`
- `authority_name`
- `allocation_gbp`

Optional but useful:

- `population`
- `allocation_per_capita`
- `source_url`
- `notes`

## Social Mobility Data To Add

### NEET

Source:

- https://www.gov.uk/government/publications/neet-and-participation-local-authority-figures

Use:

- 16-17 year olds not in education, employment or training by local authority.

### Youth unemployment proxy

Source:

- https://www.nomisweb.co.uk/datasets/ucjsa

Use:

- Claimant Count by age, especially age 18-24.

### Public transport access

Source:

- https://www.gov.uk/government/statistical-data-sets/journey-time-statistics-data-tables-jts

Use:

- Journey time to employment centres, further education and key services by public transport/walking.
