# Dashboard Specification

## Purpose

The dashboard should let a reader inspect whether Recovery Grant allocations look fair when scaled by need rather than by total population.

## Main Views

### 1. Overview

Cards:

- Total Recovery Grant allocation.
- Number of funded authorities.
- Median allocation per resident.
- Median allocation per deprived resident.
- Median allocation per deprived LSOA.

### 2. Allocation Rates

Charts:

- Top and bottom authorities by allocation per resident.
- Top and bottom authorities by allocation per deprived resident.
- Top and bottom authorities by allocation per deprived LSOA.

Interpretation:

Per-resident allocation asks how much funding is attached to the average resident. Per-deprived-resident allocation asks how much funding is attached to residents living in highly deprived LSOAs. Per-deprived-LSOA allocation asks how funding intensity changes when the denominator is concentrated local need.

### 3. Need And Allocation

Charts:

- Scatterplot of IMD mean score against allocation per deprived resident.
- Scatterplot of PC2 mean against allocation per deprived resident.
- Scatterplot of income-health hotspot share against allocation per deprived resident.

### 4. Residual Audit

Charts:

- Model residual chart.
- Table of high-need authorities with negative funding residuals.

### 5. Social Mobility Layer

Charts to add once source data are joined:

- NEET rate versus allocation per deprived resident.
- Youth claimant rate versus allocation per deprived resident.
- Public transport access time versus allocation per deprived resident.

## Implementation

First version:

- Static HTML dashboard generated from R outputs.

Later version:

- Shiny dashboard with filters for geography type, deprivation definition and model outcome.

