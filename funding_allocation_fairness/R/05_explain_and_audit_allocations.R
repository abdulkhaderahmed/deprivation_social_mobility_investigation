source("R/utils.R")
required_packages(c("readr", "dplyr", "ggplot2", "scales", "broom"))

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(ggplot2)
  library(scales)
  library(broom)
})

panel_file <- project_path("data", "processed", "allocation_modelling_panel.csv")
table_dir <- project_path("outputs", "tables")
fig_dir <- project_path("outputs", "figures")
model_dir <- project_path("outputs", "models")

panel <- read_csv(panel_file, show_col_types = FALSE)

if (nrow(panel) == 0) {
  message("No allocation rows available yet. Add funding CSVs before running the fairness audit.")
  write_csv(tibble(), file.path(table_dir, "fairness_residual_audit.csv"))
} else {
  model_files <- list.files(model_dir, pattern = "_pca_enhanced\\.rds$", full.names = TRUE)

  if (length(model_files) == 0) {
    message("No fitted PCA-enhanced models found. Run R/04_fit_models.R first.")
    write_csv(tibble(), file.path(table_dir, "fairness_residual_audit.csv"))
  } else {
    audit_rows <- lapply(model_files, function(model_file) {
      model <- readRDS(model_file)
      programme_stub <- sub("_pca_enhanced\\.rds$", "", basename(model_file))

      programme_data <- panel %>%
        filter(gsub("[^A-Za-z0-9]+", "_", .data$programme) == programme_stub)

      needed <- all.vars(stats::formula(model))
      complete_programme_data <- programme_data %>%
        filter(if_all(all_of(needed), ~ !is.na(.x)))

	      if (nrow(complete_programme_data) == 0) {
	        return(tibble())
	      }

	      outcome <- all.vars(stats::formula(model))[1]
	
	      complete_programme_data %>%
	        mutate(
	          model_outcome = outcome,
	          predicted_model_outcome = predict(model, newdata = complete_programme_data),
	          funding_gap = .data[[outcome]] - .data$predicted_model_outcome,
	          multidimensional_need_rank = percent_rank(desc(.data$pc1_mean + .data$pc2_mean + .data$income_health_hotspot_share)),
	          under_recognised_flag = .data$funding_gap < quantile(.data$funding_gap, 0.1, na.rm = TRUE) &
	            .data$multidimensional_need_rank <= 0.25
	        ) %>%
	        select(
	          programme,
	          year,
	          authority_code,
	          authority_name,
	          authority_level,
	          model_outcome,
	          allocation_per_resident,
	          allocation_per_deprived_resident,
	          allocation_per_deprived_lsoa,
	          allocation_per_capita,
	          predicted_model_outcome,
	          funding_gap,
	          imd_score_mean,
          pc1_mean,
          pc2_mean,
          pc3_mean,
          income_health_hotspot_share,
          pc2_outside_imd_top_quintile_share,
          multidimensional_need_rank,
          under_recognised_flag
        )
    }) %>%
      bind_rows() %>%
      arrange(.data$programme, .data$funding_gap)

    write_csv(audit_rows, file.path(table_dir, "fairness_residual_audit.csv"))

	    if (nrow(audit_rows) > 0) {
	      p_residuals <- audit_rows %>%
	        ggplot(aes(x = predicted_model_outcome, y = funding_gap)) +
        geom_hline(yintercept = 0, colour = "#52616f", linewidth = 0.4) +
        geom_point(aes(colour = under_recognised_flag), alpha = 0.75, size = 2) +
        facet_wrap(~ programme, scales = "free") +
        scale_y_continuous(labels = label_currency(prefix = "GBP ")) +
        scale_x_continuous(labels = label_currency(prefix = "GBP ")) +
        scale_colour_manual(values = c("FALSE" = "#8d99ae", "TRUE" = "#c1121f")) +
        labs(
	          title = "Funding residual audit",
	          subtitle = "Negative residuals indicate authorities receiving less than the model predicts from multidimensional need",
	          x = "Predicted model outcome",
	          y = "Actual minus predicted model outcome",
          colour = "High-need,\nlow-allocation flag"
        ) +
        theme_minimal(base_size = 12) +
        theme(legend.position = "bottom")

      ggsave(
        file.path(fig_dir, "funding_residual_audit.png"),
        p_residuals,
        width = 10,
        height = 6,
        dpi = 300,
        bg = "white"
      )
    }

    message("Wrote fairness residual audit: ", file.path(table_dir, "fairness_residual_audit.csv"))
  }
}
