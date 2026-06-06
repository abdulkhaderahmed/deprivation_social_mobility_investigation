source("R/utils.R")
required_packages(c("readr", "dplyr", "purrr"))

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(purrr)
})

raw_dir <- project_path("data", "raw", "allocation_targets")
interim_file <- project_path("data", "interim", "allocation_targets_combined.csv")
template_file <- file.path(raw_dir, "allocation_template.csv")

if (!file.exists(template_file)) {
  template <- tibble(
    programme = character(),
    year = character(),
    geography_level = character(),
    authority_code = character(),
    authority_name = character(),
    la_code = character(),
    la_name = character(),
    allocation_gbp = numeric(),
    population = numeric(),
    allocation_per_capita = numeric(),
    source_url = character(),
    notes = character()
  )
  write_csv(template, template_file)
  message("Created allocation template: ", template_file)
}

raw_files <- list.files(raw_dir, pattern = "\\.csv$", full.names = TRUE)
raw_files <- raw_files[basename(raw_files) != "allocation_template.csv"]

if (length(raw_files) == 0) {
  empty <- read_csv(template_file, show_col_types = FALSE)
  write_csv(empty, interim_file)
  message("No raw allocation files found yet. Wrote empty combined target file: ", interim_file)
} else {
  allocations <- map_dfr(raw_files, function(path) {
    read_csv(path, show_col_types = FALSE) %>%
      mutate(source_file = basename(path))
  })

  if (!"authority_code" %in% names(allocations) && "la_code" %in% names(allocations)) {
    allocations$authority_code <- allocations$la_code
  }

  if (!"authority_name" %in% names(allocations) && "la_name" %in% names(allocations)) {
    allocations$authority_name <- allocations$la_name
  }

  if (!"la_code" %in% names(allocations)) {
    allocations$la_code <- allocations$authority_code
  }

  if (!"la_name" %in% names(allocations)) {
    allocations$la_name <- allocations$authority_name
  }

  required_cols <- c("programme", "year", "authority_code", "authority_name", "allocation_gbp")
  missing_cols <- setdiff(required_cols, names(allocations))

  if (length(missing_cols) > 0) {
    stop(
      "Allocation files are missing required columns: ",
      paste(missing_cols, collapse = ", "),
      call. = FALSE
    )
  }

  if (!"allocation_per_capita" %in% names(allocations)) {
    allocations$allocation_per_capita <- NA_real_
  }

  if (!"population" %in% names(allocations)) {
    allocations$population <- NA_real_
  }

  allocations <- allocations %>%
    mutate(
      allocation_per_capita = ifelse(
        is.na(.data$allocation_per_capita),
        safe_divide(.data$allocation_gbp, .data$population),
        .data$allocation_per_capita
      )
    )

  write_csv(allocations, interim_file)
  message("Wrote combined allocation target file: ", interim_file)
}
