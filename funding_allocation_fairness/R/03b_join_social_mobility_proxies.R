source("R/utils.R")
required_packages(c("readr", "dplyr"))

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
})

panel_file <- project_path("data", "processed", "allocation_modelling_panel.csv")
proxy_file <- project_path("data", "raw", "social_mobility", "social_mobility_proxies.csv")
template_file <- project_path("data", "raw", "social_mobility", "social_mobility_proxies_template.csv")

template <- tibble(
  authority_code = character(),
  authority_name = character(),
  youth_claimant_rate_18_24 = numeric(),
  neet_rate_16_17 = numeric(),
  public_transport_access_minutes = numeric(),
  source_youth_claimant = character(),
  source_neet = character(),
  source_transport = character()
)

if (!file.exists(template_file)) {
  write_csv(template, template_file)
  message("Created social mobility proxy template: ", template_file)
}

if (!file.exists(panel_file)) {
  stop("Run R/03_build_modelling_panel.R first.", call. = FALSE)
}

panel <- read_csv(panel_file, show_col_types = FALSE)

if (!file.exists(proxy_file)) {
  panel <- panel %>%
    mutate(
      youth_claimant_rate_18_24 = NA_real_,
      neet_rate_16_17 = NA_real_,
      public_transport_access_minutes = NA_real_
    )

  write_csv(panel, panel_file)
  message("No social mobility proxy file found yet. Panel kept with placeholder columns.")
} else {
  proxies <- read_csv(proxy_file, show_col_types = FALSE)

  panel <- panel %>%
    left_join(
      proxies %>%
        select(
          authority_code,
          youth_claimant_rate_18_24,
          neet_rate_16_17,
          public_transport_access_minutes
        ),
      by = "authority_code"
    )

  write_csv(panel, panel_file)
  message("Joined social mobility proxies into modelling panel: ", panel_file)
}
