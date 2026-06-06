source("R/utils.R")
required_packages(c("readr", "dplyr", "rvest", "stringr"))

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(rvest)
  library(stringr)
})

source_url <- paste0(
  "https://www.gov.uk/government/publications/",
  "recovery-grant-determination-2026-to-2027/",
  "recovery-grant-determination-2026-to-2027"
)

features_file <- project_path("data", "processed", "authority_deprivation_features.csv")
output_file <- project_path("data", "raw", "allocation_targets", "recovery_grant_2026_27.csv")
match_audit_file <- project_path("outputs", "tables", "recovery_grant_name_match_audit.csv")

if (!file.exists(features_file)) {
  stop("Run R/01_build_deprivation_features.R before downloading Recovery Grant.", call. = FALSE)
}

features <- read_csv(features_file, show_col_types = FALSE) %>%
  select(
    authority_code,
    authority_name,
    authority_level,
    authority_key
  )

manual_key_rewrites <- c(
  "bristol" = "bristol city of",
  "durham" = "county durham",
  "kingston upon hull" = "kingston upon hull city of"
)

page <- read_html(source_url)
tables <- html_table(page, fill = TRUE)

if (length(tables) < 1) {
  stop("No HTML tables found on Recovery Grant determination page.", call. = FALSE)
}

recovery_grant <- tables[[1]] %>%
  transmute(
    source_authority_name = .data$`Local Authority`,
    allocation_gbp = readr::parse_number(.data$`Recovery Grant 2026-27 (£)`)
  ) %>%
  filter(.data$source_authority_name != "England") %>%
  mutate(
    source_authority_key = normalise_authority_name(.data$source_authority_name),
    authority_key = recode(
      .data$source_authority_key,
      !!!manual_key_rewrites,
      .default = .data$source_authority_key
    )
  ) %>%
  left_join(features, by = "authority_key") %>%
  mutate(
    programme = "Recovery Grant",
    year = "2026-27",
    geography_level = .data$authority_level,
    la_code = .data$authority_code,
    la_name = .data$authority_name,
    source_url = source_url,
    notes = "Scraped from Annex A of the Recovery Grant Determination 2026 to 2027."
  ) %>%
  select(
    programme,
    year,
    geography_level,
    authority_code,
    authority_name,
    la_code,
    la_name,
    allocation_gbp,
    source_authority_name,
    source_url,
    notes
  )

write_csv(
  recovery_grant %>%
    mutate(matched = !is.na(.data$authority_code)),
  match_audit_file
)

unmatched <- recovery_grant %>%
  filter(is.na(.data$authority_code))

if (nrow(unmatched) > 0) {
  warning(
    nrow(unmatched),
    " Recovery Grant rows did not match authority features. See ",
    match_audit_file
  )
}

write_csv(recovery_grant, output_file)
message("Wrote Recovery Grant allocation target: ", output_file)
message("Wrote Recovery Grant match audit: ", match_audit_file)
