source("R/utils.R")
required_packages(c("readr", "dplyr", "tidyr", "jsonlite", "stringr"))

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(tidyr)
  library(jsonlite)
})

iod_file <- parent_path("iod2025_file1.csv")
pca_file <- parent_path("outputs", "pca", "tables", "pca_lsoa_scores.csv")
ltla_ctyua_lookup_file <- project_path("data", "raw", "lad24_ctyua24_lookup.csv")
lower_tier_output_file <- project_path("data", "processed", "la_deprivation_features.csv")
authority_output_file <- project_path("data", "processed", "authority_deprivation_features.csv")

if (!file.exists(iod_file)) {
  stop("Could not find IoD file: ", iod_file, call. = FALSE)
}

if (!file.exists(pca_file)) {
  stop("Could not find PCA scores file: ", pca_file, call. = FALSE)
}

download_lad_to_county_unitary_lookup <- function(cache_file) {
  if (file.exists(cache_file)) {
    return(read_csv(cache_file, show_col_types = FALSE))
  }

  url <- paste0(
    "https://services1.arcgis.com/ESMARspQHYMw9BZ9/arcgis/rest/services/",
    "LAD24_CTYUA24_EW_LU/FeatureServer/0/query?",
    "where=1%3D1&outFields=*&returnGeometry=false&f=json"
  )

  lookup <- jsonlite::fromJSON(url, flatten = TRUE)$features %>%
    transmute(
      la_code = .data$attributes.LAD24CD,
      la_name_lookup = .data$attributes.LAD24NM,
      county_unitary_code = .data$attributes.CTYUA24CD,
      county_unitary_name = .data$attributes.CTYUA24NM
    ) %>%
    filter(substr(.data$la_code, 1, 1) == "E")

  write_csv(lookup, cache_file)
  lookup
}

summarise_authority_features <- function(data, code_var, name_var, level_label) {
  data %>%
    group_by(
      authority_code = {{ code_var }},
      authority_name = {{ name_var }}
    ) %>%
    summarise(
      authority_level = level_label,
      lsoa_count = n(),
      population_total = sum(.data$population_total_lsoa, na.rm = TRUE),
      imd_score_mean = weighted_mean_safe(.data$imd_score, .data$population_total_lsoa),
      imd_score_sd = stats::sd(.data$imd_score, na.rm = TRUE),
      imd_decile_1_lsoa_count = sum(.data$imd_decile == 1, na.rm = TRUE),
      imd_decile_1_2_lsoa_count = sum(.data$imd_decile <= 2, na.rm = TRUE),
      imd_decile_1_population = sum(.data$population_total_lsoa[.data$imd_decile == 1], na.rm = TRUE),
      imd_decile_1_2_population = sum(.data$population_total_lsoa[.data$imd_decile <= 2], na.rm = TRUE),
      imd_decile_1_share = mean(.data$imd_decile == 1, na.rm = TRUE),
      imd_decile_1_2_share = mean(.data$imd_decile <= 2, na.rm = TRUE),
      income_score_mean = weighted_mean_safe(.data$income_score, .data$population_total_lsoa),
      employment_score_mean = weighted_mean_safe(.data$employment_score, .data$population_total_lsoa),
      education_score_mean = weighted_mean_safe(.data$education_score, .data$population_total_lsoa),
      health_score_mean = weighted_mean_safe(.data$health_score, .data$population_total_lsoa),
      crime_score_mean = weighted_mean_safe(.data$crime_score, .data$population_total_lsoa),
      barriers_score_mean = weighted_mean_safe(.data$barriers_score, .data$population_total_lsoa),
      living_environment_score_mean = weighted_mean_safe(.data$living_environment_score, .data$population_total_lsoa),
      income_health_hotspot_lsoa_count = sum(.data$income_health_hotspot, na.rm = TRUE),
      income_health_hotspot_population = sum(
        .data$population_total_lsoa[.data$income_health_hotspot],
        na.rm = TRUE
      ),
      income_health_hotspot_share = mean(.data$income_health_hotspot, na.rm = TRUE),
      pc1_mean = weighted_mean_safe(.data$PC1, .data$population_total_lsoa),
      pc2_mean = weighted_mean_safe(.data$PC2, .data$population_total_lsoa),
      pc3_mean = weighted_mean_safe(.data$PC3, .data$population_total_lsoa),
      pc2_top_quintile_lsoa_count = sum(.data$pc2_decile >= 9, na.rm = TRUE),
      pc3_top_quintile_lsoa_count = sum(.data$pc3_decile >= 9, na.rm = TRUE),
      pc2_top_quintile_population = sum(.data$population_total_lsoa[.data$pc2_decile >= 9], na.rm = TRUE),
      pc3_top_quintile_population = sum(.data$population_total_lsoa[.data$pc3_decile >= 9], na.rm = TRUE),
      pc2_top_quintile_share = mean(.data$pc2_decile >= 9, na.rm = TRUE),
      pc3_top_quintile_share = mean(.data$pc3_decile >= 9, na.rm = TRUE),
      pc2_outside_imd_top_quintile_lsoa_count = sum(
        .data$pc2_policy_story == "High PC2, outside IMD deciles 1-2",
        na.rm = TRUE
      ),
      pc2_outside_imd_top_quintile_population = sum(
        .data$population_total_lsoa[
          .data$pc2_policy_story == "High PC2, outside IMD deciles 1-2"
        ],
        na.rm = TRUE
      ),
      pc2_outside_imd_top_quintile_share = mean(
        .data$pc2_policy_story == "High PC2, outside IMD deciles 1-2",
        na.rm = TRUE
      ),
      .groups = "drop"
    ) %>%
    mutate(
      deprived_resident_count = .data$imd_decile_1_2_population,
      deprived_lsoa_count = .data$imd_decile_1_2_lsoa_count,
      authority_key = normalise_authority_name(.data$authority_name)
    )
}

iod <- read_csv(iod_file, show_col_types = FALSE) %>%
  transmute(
    lsoa_code = .data$`LSOA code (2021)`,
    lsoa_name = .data$`LSOA name (2021)`,
    la_code = .data$`Local Authority District code (2024)`,
    la_name = .data$`Local Authority District name (2024)`,
    imd_score = .data$`Index of Multiple Deprivation (IMD) Score`,
    imd_decile = .data$`Index of Multiple Deprivation (IMD) Decile (where 1 is most deprived 10% of LSOAs)`,
    income_score = .data$`Income Score (rate)`,
    income_rank = .data$`Income Rank (where 1 is most deprived)`,
    employment_score = .data$`Employment Score (rate)`,
    education_score = .data$`Education, Skills and Training Score`,
    health_score = .data$`Health Deprivation and Disability Score`,
    health_rank = .data$`Health Deprivation and Disability Rank (where 1 is most deprived)`,
    crime_score = .data$`Crime Score`,
    barriers_score = .data$`Barriers to Housing and Services Score`,
    living_environment_score = .data$`Living Environment Score`,
    population_total_lsoa = .data$`Total population: mid 2022`
  ) %>%
  mutate(
    income_quintile = ntile(.data$income_rank, 5),
    health_quintile = ntile(.data$health_rank, 5),
    income_health_hotspot = .data$income_quintile == 1 & .data$health_quintile == 1
  )

pca_scores <- read_csv(pca_file, show_col_types = FALSE) %>%
  select(
    lsoa_code,
    PC1,
    PC2,
    PC3,
    pc1_decile,
    pc2_decile,
    pc3_decile,
    pc2_policy_story,
    pc3_policy_story
  )

lookup <- download_lad_to_county_unitary_lookup(ltla_ctyua_lookup_file)

iod_geo_features <- iod %>%
  left_join(pca_scores, by = "lsoa_code") %>%
  left_join(lookup, by = "la_code")

lower_tier_features <- iod_geo_features %>%
  summarise_authority_features(.data$la_code, .data$la_name, "lower_tier") %>%
  arrange(desc(.data$imd_score_mean))

county_unitary_features <- iod_geo_features %>%
  summarise_authority_features(
    .data$county_unitary_code,
    .data$county_unitary_name,
    "county_unitary"
  ) %>%
  filter(!is.na(.data$authority_code)) %>%
  arrange(desc(.data$imd_score_mean))

authority_features <- bind_rows(lower_tier_features, county_unitary_features) %>%
  distinct(.data$authority_code, .keep_all = TRUE) %>%
  arrange(desc(.data$imd_score_mean))

write_csv(
  lower_tier_features %>%
    rename(la_code = authority_code, la_name = authority_name),
  lower_tier_output_file
)
write_csv(authority_features, authority_output_file)

message("Wrote lower-tier local authority deprivation features: ", lower_tier_output_file)
message("Wrote funding-authority deprivation features: ", authority_output_file)
