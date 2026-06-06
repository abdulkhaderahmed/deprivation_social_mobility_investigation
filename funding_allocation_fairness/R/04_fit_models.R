source("R/utils.R")
required_packages(c("readr", "dplyr", "purrr", "broom"))

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(purrr)
  library(broom)
})

panel_file <- project_path("data", "processed", "allocation_modelling_panel.csv")
model_dir <- project_path("outputs", "models")
table_dir <- project_path("outputs", "tables")

if (!file.exists(panel_file)) {
  stop("Run R/03_build_modelling_panel.R first.", call. = FALSE)
}

panel <- read_csv(panel_file, show_col_types = FALSE)

if (nrow(panel) == 0) {
  message("No allocation rows available yet. Add funding CSVs before fitting models.")
  write_csv(tibble(), file.path(table_dir, "model_comparison.csv"))
} else {
	  candidate_features <- c(
	    "population_total",
	    "deprived_resident_count",
	    "deprived_lsoa_count",
	    "lsoa_count",
    "imd_score_mean",
    "imd_score_sd",
    "imd_decile_1_share",
    "imd_decile_1_2_share",
    "income_score_mean",
    "employment_score_mean",
    "education_score_mean",
    "health_score_mean",
    "crime_score_mean",
    "barriers_score_mean",
    "living_environment_score_mean",
    "income_health_hotspot_share",
    "pc1_mean",
	    "pc2_mean",
	    "pc3_mean",
	    "pc2_top_quintile_share",
	    "pc3_top_quintile_share",
	    "pc2_outside_imd_top_quintile_share",
	    "youth_claimant_rate_18_24",
	    "neet_rate_16_17",
	    "public_transport_access_minutes"
	  )

	  available_features <- intersect(candidate_features, names(panel))
	  available_features <- available_features[
	    vapply(panel[available_features], function(x) !all(is.na(x)), logical(1))
	  ]

	  fit_programme_models <- function(programme_data) {
	    programme_name <- unique(programme_data$programme)
	    outcome <- "allocation_per_deprived_resident"

	    if (!outcome %in% names(programme_data) || all(is.na(programme_data[[outcome]]))) {
	      outcome <- "allocation_per_resident"
	    }
	
	    modelling_data <- programme_data %>%
	      filter(!is.na(.data[[outcome]])) %>%
	      select(all_of(c(outcome, available_features))) %>%
	      tidyr::drop_na()

    if (nrow(modelling_data) < 25) {
      return(tibble(
	        programme = programme_name,
	        model = "not fitted",
	        outcome = outcome,
	        n = nrow(modelling_data),
        r_squared = NA_real_,
        adj_r_squared = NA_real_,
        rmse = NA_real_,
        note = "Fewer than 25 complete rows"
      ))
    }

	    imd_formula <- stats::as.formula(
	      paste0(
	        outcome,
	        " ~ population_total + deprived_resident_count + imd_score_mean + imd_decile_1_2_share"
	      )
	    )
	
	    domain_formula <- stats::as.formula(paste(
	      paste0(outcome, " ~"),
	      paste(
        c(
          "population_total",
          "income_score_mean",
          "employment_score_mean",
          "education_score_mean",
          "health_score_mean",
          "crime_score_mean",
          "barriers_score_mean",
          "living_environment_score_mean"
        ),
        collapse = " + "
      )
    ))

	    pca_formula <- stats::as.formula(paste(
	      paste0(outcome, " ~"),
	      paste(
        c(
          "population_total",
          "imd_score_mean",
          "pc1_mean",
          "pc2_mean",
          "pc3_mean",
          "pc2_top_quintile_share",
          "income_health_hotspot_share"
        ),
        collapse = " + "
      )
    ))

    models <- list(
      imd_baseline = lm(imd_formula, data = modelling_data),
      domain_linear = lm(domain_formula, data = modelling_data),
      pca_enhanced = lm(pca_formula, data = modelling_data)
    )

    walk2(models, names(models), function(model, model_name) {
      saveRDS(
        model,
        file.path(
          model_dir,
          paste0(gsub("[^A-Za-z0-9]+", "_", programme_name), "_", model_name, ".rds")
        )
      )
    })

    map_dfr(names(models), function(model_name) {
	      model <- models[[model_name]]
	      fitted <- predict(model, newdata = modelling_data)
	      rmse <- sqrt(mean((modelling_data[[outcome]] - fitted)^2))
	
	      glance(model) %>%
	        transmute(
	          programme = programme_name,
	          model = model_name,
	          outcome = outcome,
          n = nrow(modelling_data),
          r_squared = .data$r.squared,
          adj_r_squared = .data$adj.r.squared,
          rmse = rmse,
          note = NA_character_
        )
    })
  }

  model_comparison <- panel %>%
    group_by(.data$programme) %>%
    group_split() %>%
    map_dfr(fit_programme_models) %>%
    arrange(.data$programme, desc(.data$adj_r_squared))

  write_csv(model_comparison, file.path(table_dir, "model_comparison.csv"))
  message("Wrote model comparison table: ", file.path(table_dir, "model_comparison.csv"))
}
