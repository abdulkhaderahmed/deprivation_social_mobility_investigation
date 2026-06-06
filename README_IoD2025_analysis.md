# Measuring Opportunity Beyond the Dataset

This R project analyses the English Indices of Deprivation 2025 at LSOA level, focusing on whether income deprivation and health deprivation compound in ways that are less visible in the headline IMD ranking.

## Files

- `iod2025_file1.csv` is the downloaded File 7 IoD 2025 dataset.
- `01_iod2025_analysis.R` runs the full analysis.
- `data/raw/lsoa_2021_centroids.csv` is created automatically from the ONS ArcGIS boundary service.
- `outputs/tables/` contains the key findings, local authority summary, masked examples, model output, and spatial clustering tests.
- `outputs/figures/` contains three PNG charts.
- `outputs/iod2025_interactive_map.html` is the interactive Leaflet map.
- `outputs/essay_evidence.md` gives compact wording and numbers for the personal statement.

## How to Run

Open this folder in RStudio, then run:

```r
source("01_iod2025_analysis.R")
```

If R says a package is missing, install it once:

```r
install.packages(c("readr", "dplyr", "ggplot2", "broom", "scales", "jsonlite", "spdep"))
```

## Method

The analysis defines an income-health compound hotspot as an LSOA in the worst national quintile for both the Income domain and the Health Deprivation and Disability domain. It then checks how many of those hotspots sit outside the two most deprived official IMD deciles.

This framing is deliberately cautious: the project does not claim that the official IMD is wrong. It shows how a domain interaction can change which places deserve closer policy attention.

## Sources

- IoD 2025 File 7: https://assets.publishing.service.gov.uk/media/691ded56d140bbbaa59a2a7d/File_7_IoD2025_All_Ranks_Scores_Deciles_Population_Denominators.csv
- ONS LSOA 2021 centroids via boundary service: https://services1.arcgis.com/ESMARspQHYMw9BZ9/arcgis/rest/services/Lower_layer_Super_Output_Areas_December_2021_Boundaries_EW_BSC_V4/FeatureServer
