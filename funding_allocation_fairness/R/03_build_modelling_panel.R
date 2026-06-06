source("R/utils.R")
required_packages(c("readr", "dplyr"))

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
})

features_file <- project_path("data", "processed", "authority_deprivation_features.csv")
targets_file <- project_path("data", "interim", "allocation_targets_combined.csv")
panel_file <- project_path("data", "processed", "allocation_modelling_panel.csv")

if (!file.exists(features_file)) {
  stop("Run R/01_build_deprivation_features.R first.", call. = FALSE)
}

if (!file.exists(targets_file)) {
  stop("Run R/02_collect_allocation_targets.R first.", call. = FALSE)
}

features <- read_csv(features_file, show_col_types = FALSE)
targets <- read_csv(targets_file, show_col_types = FALSE)

if (nrow(targets) == 0) {
  panel <- targets %>%
    left_join(features, by = "authority_code")
  write_csv(panel, panel_file)
  message("Allocation target table is empty. Wrote empty panel: ", panel_file)
} else {
  panel <- targets %>%
    left_join(features, by = "authority_code", suffix = c("_target", "")) %>%
    mutate(
      authority_name = coalesce(.data$authority_name, .data$authority_name_target),
      allocation_per_resident = safe_divide(.data$allocation_gbp, .data$population_total),
      allocation_per_deprived_resident = safe_divide(
        .data$allocation_gbp,
        .data$deprived_resident_count
      ),
      allocation_per_deprived_lsoa = safe_divide(
        .data$allocation_gbp,
        .data$deprived_lsoa_count
      ),
      allocation_per_capita = ifelse(
        is.na(.data$allocation_per_capita),
        .data$allocation_per_resident,
        .data$allocation_per_capita
      )
    )

  unmatched <- panel %>%
    filter(is.na(.data$imd_score_mean)) %>%
    distinct(.data$programme, .data$authority_code, .data$authority_name)

  if (nrow(unmatched) > 0) {
    warning(
      nrow(unmatched),
      " allocation rows did not match deprivation features. Check geography codes."
    )
  }

  write_csv(panel, panel_file)
  message("Wrote modelling panel: ", panel_file)
}
