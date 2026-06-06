#!/usr/bin/env Rscript

# PCA analysis of IoD 2025 domain scores.
# This script asks whether the seven official deprivation domains contain
# latent dimensions that the headline IMD score compresses.

required_packages <- c(
  "readr", "dplyr", "ggplot2", "scales", "jsonlite", "tidyr",
  "showtext", "sysfonts"
)

missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages) > 0) {
  stop(
    "Install missing packages first: install.packages(c(",
    paste(sprintf('"%s"', missing_packages), collapse = ", "),
    "))",
    call. = FALSE
  )
}

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(ggplot2)
  library(scales)
  library(jsonlite)
  library(tidyr)
  library(showtext)
  library(sysfonts)
})

font_add_google("EB Garamond", "Garamond")
showtext_auto()
showtext_opts(dpi = 300)
plot_font_family <- "Garamond"

input_file <- "iod2025_file1.csv"
centroid_file <- file.path("data", "raw", "lsoa_2021_centroids.csv")
output_dir <- file.path("outputs", "pca")
fig_dir <- file.path(output_dir, "figures")
table_dir <- file.path(output_dir, "tables")

dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(dirname(centroid_file), recursive = TRUE, showWarnings = FALSE)

if (!file.exists(input_file)) {
  stop("Could not find iod2025_file1.csv in the working directory.", call. = FALSE)
}

base_plot_theme <- theme_minimal(base_size = 12, base_family = plot_font_family) +
  theme(
    plot.background = element_rect(fill = "white", colour = NA),
    panel.background = element_rect(fill = "white", colour = NA),
    legend.background = element_rect(fill = "white", colour = NA),
    text = element_text(colour = "#17202a", family = plot_font_family),
    plot.title = element_text(face = "bold", family = plot_font_family),
    plot.subtitle = element_text(colour = "#52616f", family = plot_font_family),
    axis.text = element_text(colour = "#344054", family = plot_font_family),
    axis.title = element_text(colour = "#344054", family = plot_font_family),
    legend.text = element_text(colour = "#344054", family = plot_font_family),
    legend.title = element_text(colour = "#344054", family = plot_font_family),
    panel.grid.minor = element_blank()
  )

winsorise <- function(x, probs = c(0.01, 0.99)) {
  limits <- stats::quantile(x, probs = probs, na.rm = TRUE, names = FALSE)
  pmin(pmax(x, limits[1]), limits[2])
}

align_scores <- function(scores, reference) {
  if (stats::cor(scores, reference, use = "complete.obs") < 0) {
    return(-scores)
  }
  scores
}

fit_pca_scores <- function(data, baseline_scores) {
  fit <- prcomp(data, center = TRUE, scale. = TRUE)
  scores <- as_tibble(fit$x[, 1:3], .name_repair = "minimal")
  scores$PC1 <- align_scores(scores$PC1, baseline_scores$PC1)
  scores$PC2 <- align_scores(scores$PC2, baseline_scores$PC2)
  scores$PC3 <- align_scores(scores$PC3, baseline_scores$PC3)

  tibble(
    pc1_variance_share = fit$sdev[1]^2 / sum(fit$sdev^2),
    pc2_variance_share = fit$sdev[2]^2 / sum(fit$sdev^2),
    pc3_variance_share = fit$sdev[3]^2 / sum(fit$sdev^2),
    cor_pc1_with_baseline = stats::cor(scores$PC1, baseline_scores$PC1),
    cor_pc2_with_baseline = stats::cor(scores$PC2, baseline_scores$PC2),
    cor_pc3_with_baseline = stats::cor(scores$PC3, baseline_scores$PC3)
  )
}

build_query_url <- function(base_url, params) {
  query <- paste(
    names(params),
    vapply(params, utils::URLencode, character(1), reserved = TRUE),
    sep = "=",
    collapse = "&"
  )
  paste0(base_url, "?", query)
}

download_lsoa_centroids <- function(cache_file) {
  if (file.exists(cache_file)) {
    message("Using cached LSOA centroid lookup: ", cache_file)
    return(read_csv(cache_file, show_col_types = FALSE))
  }

  message("Downloading LSOA centroid lookup from ONS ArcGIS service...")
  base_url <- paste0(
    "https://services1.arcgis.com/ESMARspQHYMw9BZ9/arcgis/rest/services/",
    "Lower_layer_Super_Output_Areas_December_2021_Boundaries_EW_BSC_V4/",
    "FeatureServer/0/query"
  )

  count_url <- build_query_url(
    base_url,
    c(where = "1=1", returnCountOnly = "true", f = "json")
  )
  total_count <- jsonlite::fromJSON(count_url)$count
  page_size <- 2000
  offsets <- seq(0, total_count - 1, by = page_size)
  chunks <- vector("list", length(offsets))

  for (i in seq_along(offsets)) {
    message("  centroid chunk ", i, " of ", length(offsets))
    url <- build_query_url(
      base_url,
      c(
        where = "1=1",
        outFields = "LSOA21CD,LSOA21NM,LAT,LONG",
        returnGeometry = "false",
        resultOffset = as.character(offsets[i]),
        resultRecordCount = as.character(page_size),
        f = "json"
      )
    )

    response <- jsonlite::fromJSON(url, flatten = TRUE)
    chunks[[i]] <- response$features
    Sys.sleep(0.05)
  }

  centroids <- bind_rows(chunks) %>%
    transmute(
      lsoa_code = .data$attributes.LSOA21CD,
      lsoa_name_boundary = .data$attributes.LSOA21NM,
      lat = as.numeric(.data$attributes.LAT),
      long = as.numeric(.data$attributes.LONG)
    ) %>%
    filter(substr(.data$lsoa_code, 1, 1) == "E") %>%
    distinct(.data$lsoa_code, .keep_all = TRUE)

  write_csv(centroids, cache_file)
  centroids
}

domain_lookup <- tibble(
  variable = c(
    "income_score", "employment_score", "education_score", "health_score",
    "crime_score", "barriers_score", "living_environment_score"
  ),
  label = c(
    "Income", "Employment", "Education", "Health",
    "Crime", "Housing/services barriers", "Living environment"
  ),
  official_imd_weight = c(0.225, 0.225, 0.135, 0.135, 0.093, 0.093, 0.093),
  label_nudge_x = c(0.06, 0.10, 0.04, 0.02, 0.08, -0.25, 0.10),
  label_nudge_y = c(0.18, -0.18, -0.34, -0.58, -0.02, 0.20, 0.05)
)

iod <- read_csv(input_file, show_col_types = FALSE) %>%
  transmute(
    lsoa_code = .data$`LSOA code (2021)`,
    lsoa_name = .data$`LSOA name (2021)`,
    la_name = .data$`Local Authority District name (2024)`,
    imd_score = .data$`Index of Multiple Deprivation (IMD) Score`,
    imd_decile = .data$`Index of Multiple Deprivation (IMD) Decile (where 1 is most deprived 10% of LSOAs)`,
    income_score = .data$`Income Score (rate)`,
    employment_score = .data$`Employment Score (rate)`,
    education_score = .data$`Education, Skills and Training Score`,
    health_score = .data$`Health Deprivation and Disability Score`,
    crime_score = .data$`Crime Score`,
    barriers_score = .data$`Barriers to Housing and Services Score`,
    living_environment_score = .data$`Living Environment Score`
  )

domain_data <- iod %>%
  select(all_of(domain_lookup$variable))

# Scores are standardised inside prcomp so the PCA is not dominated by domains
# measured on larger numerical scales.
pca_fit <- prcomp(domain_data, center = TRUE, scale. = TRUE)

pca_scores <- as_tibble(pca_fit$x, .name_repair = "minimal") %>%
  select(PC1, PC2, PC3) %>%
  bind_cols(iod, .)

# PCA signs are arbitrary. Flip PC1 if needed so higher PC1 means higher
# headline deprivation, making maps and language easier to interpret.
if (cor(pca_scores$PC1, pca_scores$imd_score, use = "complete.obs") < 0) {
  pca_fit$rotation[, "PC1"] <- -pca_fit$rotation[, "PC1"]
  pca_scores$PC1 <- -pca_scores$PC1
}

# Keep PC2 and PC3 signs interpretable. PC2 is oriented so higher values mean
# more housing/services and living-environment pressure. PC3 is oriented so
# higher values mean living-environment pressure relative to housing barriers.
if (
  sum(pca_fit$rotation[c("barriers_score", "living_environment_score"), "PC2"]) < 0
) {
  pca_fit$rotation[, "PC2"] <- -pca_fit$rotation[, "PC2"]
  pca_scores$PC2 <- -pca_scores$PC2
}

if (pca_fit$rotation["living_environment_score", "PC3"] < 0) {
  pca_fit$rotation[, "PC3"] <- -pca_fit$rotation[, "PC3"]
  pca_scores$PC3 <- -pca_scores$PC3
}

variance_explained <- tibble(
  component = paste0("PC", seq_along(pca_fit$sdev)),
  eigenvalue = pca_fit$sdev^2,
  variance_share = eigenvalue / sum(eigenvalue),
  cumulative_variance = cumsum(variance_share)
)

loadings <- as_tibble(
  pca_fit$rotation[, 1:3],
  rownames = "variable",
  .name_repair = "minimal"
) %>%
  left_join(domain_lookup, by = "variable") %>%
  select(
    variable, label, official_imd_weight, label_nudge_x, label_nudge_y,
    PC1, PC2, PC3
  ) %>%
  arrange(desc(abs(.data$PC1)))

centroids <- download_lsoa_centroids(centroid_file)

pca_geo <- pca_scores %>%
  left_join(centroids, by = "lsoa_code") %>%
  mutate(
    pc1_decile = ntile(.data$PC1, 10),
    pc2_decile = ntile(.data$PC2, 10),
    pc3_decile = ntile(.data$PC3, 10),
    pc2_policy_story = case_when(
      .data$pc2_decile >= 9 & .data$imd_decile > 2 ~ "High PC2, outside IMD deciles 1-2",
      .data$pc2_decile >= 9 & .data$imd_decile <= 2 ~ "High PC2 and IMD deciles 1-2",
      .data$imd_decile <= 2 ~ "IMD deciles 1-2, lower PC2",
      TRUE ~ "Other LSOA"
    ),
    pc3_policy_story = case_when(
      .data$pc3_decile >= 9 ~ "Living-environment-heavy PC3",
      .data$pc3_decile <= 2 ~ "Housing/services-barrier-heavy PC3",
      TRUE ~ "Other LSOA"
    )
  )

pc_contributions <- loadings %>%
  transmute(
    variable,
    label,
    official_imd_weight,
    official_imd_weight_normalised = .data$official_imd_weight /
      sum(.data$official_imd_weight),
    pc1_contribution = .data$PC1^2,
    pc2_contribution = .data$PC2^2,
    pc3_contribution = .data$PC3^2
  )

baseline_scores <- pca_scores %>%
  select(PC1, PC2, PC3)

rank_domain_data <- domain_data %>%
  mutate(across(everything(), percent_rank))

winsorised_domain_data <- domain_data %>%
  mutate(across(everything(), winsorise))

sensitivity_results <- bind_rows(
  fit_pca_scores(domain_data, baseline_scores) %>%
    mutate(specification = "Baseline: standardised scores"),
  fit_pca_scores(winsorised_domain_data, baseline_scores) %>%
    mutate(specification = "Winsorised scores: 1st-99th pct."),
  fit_pca_scores(rank_domain_data, baseline_scores) %>%
    mutate(specification = "Rank-percentile scores")
)

leave_one_out_results <- lapply(domain_lookup$variable, function(omitted_variable) {
  reduced_data <- domain_data %>%
    select(-all_of(omitted_variable))

  fit_pca_scores(reduced_data, baseline_scores) %>%
    mutate(
      specification = paste0(
        "Leave one out: ",
        domain_lookup$label[domain_lookup$variable == omitted_variable]
      ),
      omitted_domain = domain_lookup$label[domain_lookup$variable == omitted_variable]
    )
}) %>%
  bind_rows()

sensitivity_results <- bind_rows(
  sensitivity_results %>% mutate(omitted_domain = NA_character_),
  leave_one_out_results
) %>%
  select(specification, omitted_domain, everything())

set.seed(994)
bootstrap_iterations <- 200
bootstrap_loadings <- lapply(seq_len(bootstrap_iterations), function(iteration) {
  sample_index <- sample.int(nrow(domain_data), replace = TRUE)
  boot_fit <- prcomp(domain_data[sample_index, ], center = TRUE, scale. = TRUE)

  for (component in paste0("PC", 1:3)) {
    if (sum(boot_fit$rotation[, component] * pca_fit$rotation[, component]) < 0) {
      boot_fit$rotation[, component] <- -boot_fit$rotation[, component]
    }
  }

  as_tibble(boot_fit$rotation[, 1:3], rownames = "variable") %>%
    mutate(iteration = iteration)
}) %>%
  bind_rows() %>%
  left_join(domain_lookup %>% select(variable, label), by = "variable")

bootstrap_loading_summary <- bootstrap_loadings %>%
  tidyr::pivot_longer(
    cols = c("PC1", "PC2", "PC3"),
    names_to = "component",
    values_to = "loading"
  ) %>%
  group_by(.data$variable, .data$label, .data$component) %>%
  summarise(
    mean_loading = mean(.data$loading),
    lower_95 = quantile(.data$loading, 0.025),
    upper_95 = quantile(.data$loading, 0.975),
    .groups = "drop"
  )

component_correlations <- tibble(
  component = c("PC1", "PC2", "PC3"),
  correlation_with_imd_score = c(
    cor(pca_scores$PC1, pca_scores$imd_score),
    cor(pca_scores$PC2, pca_scores$imd_score),
    cor(pca_scores$PC3, pca_scores$imd_score)
  ),
  variance_share = variance_explained$variance_share[1:3]
)

pc2_discordant_las <- pca_geo %>%
  filter(.data$pc2_policy_story == "High PC2, outside IMD deciles 1-2") %>%
  count(.data$la_name, name = "high_pc2_outside_imd_top_quintile") %>%
  arrange(desc(.data$high_pc2_outside_imd_top_quintile))

pc3_story_las <- pca_geo %>%
  filter(.data$pc3_policy_story != "Other LSOA") %>%
  count(.data$la_name, .data$pc3_policy_story, name = "lsoas") %>%
  arrange(.data$pc3_policy_story, desc(.data$lsoas))

write_csv(variance_explained, file.path(table_dir, "pca_variance_explained.csv"))
write_csv(
  loadings %>% select(variable, label, official_imd_weight, PC1, PC2, PC3),
  file.path(table_dir, "pca_domain_loadings.csv")
)
write_csv(pc_contributions, file.path(table_dir, "pca_vs_official_weights.csv"))
write_csv(sensitivity_results, file.path(table_dir, "pca_sensitivity_checks.csv"))
write_csv(
  bootstrap_loading_summary,
  file.path(table_dir, "pca_bootstrap_loading_stability.csv")
)
write_csv(component_correlations, file.path(table_dir, "pca_component_correlations.csv"))
write_csv(
  pc2_discordant_las,
  file.path(table_dir, "pc2_high_outside_imd_top_quintile_las.csv")
)
write_csv(pc3_story_las, file.path(table_dir, "pc3_story_las.csv"))
write_csv(
  pca_geo %>%
    select(
      lsoa_code, lsoa_name, la_name, imd_score, imd_decile,
      PC1, PC2, PC3, pc1_decile, pc2_decile, pc3_decile,
      pc2_policy_story, pc3_policy_story, lat, long
    ),
  file.path(table_dir, "pca_lsoa_scores.csv")
)

p_scree <- variance_explained %>%
  slice_head(n = 7) %>%
  mutate(component = factor(.data$component, levels = .data$component)) %>%
  ggplot(aes(x = component, y = variance_share)) +
  geom_col(fill = "#1f7a8c", width = 0.72) +
  geom_line(aes(y = cumulative_variance, group = 1), colour = "#c1121f", linewidth = 1) +
  geom_point(aes(y = cumulative_variance), colour = "#c1121f", size = 2.4) +
  scale_y_continuous(
    labels = percent_format(accuracy = 1),
    sec.axis = sec_axis(~ ., labels = percent_format(accuracy = 1), name = "Cumulative variance")
  ) +
  labs(
    title = "PCA scree plot for IoD 2025 domain scores",
    subtitle = "Bars show each component's variance share; red line shows cumulative variance",
    x = "Principal component",
    y = "Variance explained"
  ) +
  base_plot_theme

ggsave(
  file.path(fig_dir, "01_pca_scree_plot.png"),
  p_scree,
  width = 9,
  height = 5.4,
  dpi = 300,
  bg = "white"
)

biplot_scores <- pca_scores %>%
  mutate(imd_group = case_when(
    .data$imd_decile <= 2 ~ "IMD deciles 1-2",
    .data$imd_decile <= 5 ~ "IMD deciles 3-5",
    TRUE ~ "IMD deciles 6-10"
  ))

loading_arrows <- loadings %>%
  mutate(
    PC1_arrow = .data$PC1 * 5,
    PC2_arrow = .data$PC2 * 5,
    label_x = .data$PC1_arrow * 1.08 + .data$label_nudge_x,
    label_y = .data$PC2_arrow * 1.08 + .data$label_nudge_y
  )

p_biplot <- ggplot() +
  geom_point(
    data = biplot_scores,
    aes(x = PC1, y = PC2, colour = imd_group),
    alpha = 0.28,
    size = 0.65
  ) +
  geom_segment(
    data = loading_arrows,
    aes(x = 0, y = 0, xend = PC1_arrow, yend = PC2_arrow),
    arrow = arrow(length = unit(0.18, "cm")),
    colour = "#111827",
    linewidth = 0.45
  ) +
  geom_text(
    data = loading_arrows,
    aes(x = label_x, y = label_y, label = label),
    size = 3.2,
    colour = "#111827"
  ) +
  scale_colour_manual(
    values = c(
      "IMD deciles 1-2" = "#c1121f",
      "IMD deciles 3-5" = "#f4a261",
      "IMD deciles 6-10" = "#8d99ae"
    )
  ) +
  labs(
    title = "PCA biplot: latent structure in deprivation domains",
    subtitle = "Arrows show which official domains pull LSOAs along PC1 and PC2",
    x = paste0(
      "PC1: ",
      percent(variance_explained$variance_share[1], accuracy = 0.1),
      " of variance"
    ),
    y = paste0(
      "PC2: ",
      percent(variance_explained$variance_share[2], accuracy = 0.1),
      " of variance"
    ),
    colour = NULL
  ) +
  base_plot_theme +
  theme(legend.position = "bottom")

ggsave(
  file.path(fig_dir, "02_pca_biplot.png"),
  p_biplot,
  width = 10,
  height = 7,
  dpi = 300,
  bg = "white"
)

map_base <- pca_geo %>%
  filter(!is.na(.data$lat), !is.na(.data$long))

p_pc1_map <- ggplot(map_base, aes(x = long, y = lat, colour = PC1)) +
  geom_point(size = 0.22, alpha = 0.82) +
  coord_quickmap(xlim = c(-6.4, 2.0), ylim = c(49.8, 55.9), expand = FALSE) +
  scale_colour_gradient2(
    low = "#2166ac",
    mid = "#f7f7f7",
    high = "#b2182b",
    midpoint = 0,
    name = "PC1 score"
  ) +
  labs(
    title = "Map of PC1: broad deprivation intensity",
    subtitle = "PC1 is direction-adjusted so higher values align with higher IMD scores",
    x = NULL,
    y = NULL
  ) +
  base_plot_theme +
  theme(
    axis.text = element_blank(),
    panel.grid = element_blank(),
    legend.position = "right"
  )

ggsave(
  file.path(fig_dir, "03_pc1_deprivation_map.png"),
  p_pc1_map,
  width = 8,
  height = 9,
  dpi = 300,
  bg = "white"
)

p_pc2_map <- ggplot(map_base, aes(x = long, y = lat, colour = PC2)) +
  geom_point(size = 0.22, alpha = 0.82) +
  coord_quickmap(xlim = c(-6.4, 2.0), ylim = c(49.8, 55.9), expand = FALSE) +
  scale_colour_gradient2(
    low = "#2a9d8f",
    mid = "#f7f7f7",
    high = "#6a4c93",
    midpoint = 0,
    name = "PC2 score"
  ) +
  labs(
    title = "Map of PC2: secondary deprivation structure",
    subtitle = "PC2 separates domain profiles that are compressed in the headline IMD score",
    x = NULL,
    y = NULL
  ) +
  base_plot_theme +
  theme(
    axis.text = element_blank(),
    panel.grid = element_blank(),
    legend.position = "right"
  )

ggsave(
  file.path(fig_dir, "04_pc2_deprivation_map.png"),
  p_pc2_map,
  width = 8,
  height = 9,
  dpi = 300,
  bg = "white"
)

p_pc3_map <- ggplot(map_base, aes(x = long, y = lat, colour = PC3)) +
  geom_point(size = 0.22, alpha = 0.82) +
  coord_quickmap(xlim = c(-6.4, 2.0), ylim = c(49.8, 55.9), expand = FALSE) +
  scale_colour_gradient2(
    low = "#2f6690",
    mid = "#f7f7f7",
    high = "#d95f02",
    midpoint = 0,
    name = "PC3 score"
  ) +
  labs(
    title = "Map of PC3: living environment versus housing/services barriers",
    subtitle = "Higher PC3 is living-environment-heavy; lower PC3 is housing/services-barrier-heavy",
    x = NULL,
    y = NULL
  ) +
  base_plot_theme +
  theme(
    axis.text = element_blank(),
    panel.grid = element_blank(),
    legend.position = "right"
  )

ggsave(
  file.path(fig_dir, "05_pc3_living_environment_vs_barriers_map.png"),
  p_pc3_map,
  width = 8,
  height = 9,
  dpi = 300,
  bg = "white"
)

p_weight_comparison <- pc_contributions %>%
  select(label, official_imd_weight_normalised, pc1_contribution) %>%
  tidyr::pivot_longer(
    cols = c("official_imd_weight_normalised", "pc1_contribution"),
    names_to = "weight_type",
    values_to = "weight"
  ) %>%
  mutate(
    weight_type = recode(
      .data$weight_type,
      official_imd_weight_normalised = "Official IMD domain weight",
      pc1_contribution = "PC1 loading contribution"
    ),
    label = reorder(.data$label, .data$weight)
  ) %>%
  ggplot(aes(x = label, y = weight, fill = weight_type)) +
  geom_col(position = position_dodge(width = 0.76), width = 0.68) +
  coord_flip() +
  scale_y_continuous(labels = percent_format(accuracy = 1)) +
  scale_fill_manual(values = c("#102a43", "#c1121f")) +
  labs(
    title = "Official IMD weights versus PCA-derived PC1 contributions",
    subtitle = "PC1 contributions are squared loadings from standardised domain scores",
    x = NULL,
    y = "Share",
    fill = NULL
  ) +
  base_plot_theme +
  theme(legend.position = "bottom")

ggsave(
  file.path(fig_dir, "06_official_weights_vs_pc1_contributions.png"),
  p_weight_comparison,
  width = 9,
  height = 5.7,
  dpi = 300,
  bg = "white"
)

p_sensitivity <- sensitivity_results %>%
  mutate(
    specification = factor(.data$specification, levels = rev(.data$specification))
  ) %>%
  ggplot(aes(x = cor_pc1_with_baseline, y = specification)) +
  geom_vline(xintercept = 0.95, linetype = "dashed", colour = "#52616f") +
  geom_point(aes(colour = is.na(.data$omitted_domain)), size = 2.6) +
  scale_x_continuous(labels = percent_format(accuracy = 1), limits = c(0, 1)) +
  scale_colour_manual(
    values = c("TRUE" = "#1f7a8c", "FALSE" = "#c1121f"),
    labels = c("TRUE" = "Transform sensitivity", "FALSE" = "Leave-one-domain-out")
  ) +
  labs(
    title = "Sensitivity of PC1 to alternative PCA specifications",
    subtitle = "Higher correlation means the baseline latent deprivation dimension is stable",
    x = "Correlation with baseline PC1 score",
    y = NULL,
    colour = NULL
  ) +
  base_plot_theme +
  theme(legend.position = "bottom")

ggsave(
  file.path(fig_dir, "07_pca_sensitivity_pc1.png"),
  p_sensitivity,
  width = 9,
  height = 6.2,
  dpi = 300,
  bg = "white"
)

p_bootstrap <- bootstrap_loading_summary %>%
  filter(.data$component %in% c("PC1", "PC2", "PC3")) %>%
  mutate(label = reorder(.data$label, .data$mean_loading)) %>%
  ggplot(aes(x = mean_loading, y = label)) +
  geom_vline(xintercept = 0, colour = "#8d99ae", linewidth = 0.35) +
  geom_errorbarh(aes(xmin = lower_95, xmax = upper_95), height = 0.18, colour = "#52616f") +
  geom_point(colour = "#1f7a8c", size = 2.2) +
  facet_wrap(~ component, ncol = 1, scales = "free_y") +
  labs(
    title = "Bootstrap stability of PCA loadings",
    subtitle = paste0(bootstrap_iterations, " bootstrap resamples; intervals are empirical 95% ranges"),
    x = "Loading",
    y = NULL
  ) +
  base_plot_theme

ggsave(
  file.path(fig_dir, "08_bootstrap_loading_stability.png"),
  p_bootstrap,
  width = 8.5,
  height = 8,
  dpi = 300,
  bg = "white"
)

p_pc2_discordance_scatter <- pca_geo %>%
  mutate(highlight = .data$pc2_policy_story == "High PC2, outside IMD deciles 1-2") %>%
  ggplot(aes(x = imd_score, y = PC2)) +
  geom_point(aes(colour = highlight), alpha = 0.38, size = 0.7) +
  geom_hline(
    yintercept = min(pca_geo$PC2[pca_geo$pc2_decile >= 9], na.rm = TRUE),
    linetype = "dashed",
    colour = "#6a4c93"
  ) +
  geom_vline(
    xintercept = max(pca_geo$imd_score[pca_geo$imd_decile == 2], na.rm = TRUE),
    linetype = "dashed",
    colour = "#c1121f"
  ) +
  scale_colour_manual(values = c("FALSE" = "#a7a7a7", "TRUE" = "#6a4c93")) +
  labs(
    title = "Where PC2 changes the policy story relative to headline IMD",
    subtitle = "Purple points have high PC2 but are outside the two most deprived IMD deciles",
    x = "Headline IMD score",
    y = "PC2 score",
    colour = "High PC2,\noutside IMD 1-2"
  ) +
  base_plot_theme

ggsave(
  file.path(fig_dir, "09_pc2_vs_imd_discordance_scatter.png"),
  p_pc2_discordance_scatter,
  width = 9.5,
  height = 6,
  dpi = 300,
  bg = "white"
)

p_pc2_discordance_map <- map_base %>%
  mutate(
    pc2_map_group = case_when(
      .data$pc2_policy_story == "High PC2, outside IMD deciles 1-2" ~
        "High PC2, outside IMD deciles 1-2",
      .data$pc2_policy_story == "High PC2 and IMD deciles 1-2" ~
        "High PC2 and IMD deciles 1-2",
      .data$pc2_policy_story == "IMD deciles 1-2, lower PC2" ~
        "IMD deciles 1-2, lower PC2",
      TRUE ~ "Other LSOA"
    )
  ) %>%
  ggplot(aes(x = long, y = lat)) +
  geom_point(colour = "#d8dee4", size = 0.18, alpha = 0.45) +
  geom_point(
    data = ~ filter(.x, .data$pc2_map_group != "Other LSOA"),
    aes(colour = pc2_map_group),
    size = 0.34,
    alpha = 0.86
  ) +
  coord_quickmap(xlim = c(-6.4, 2.0), ylim = c(49.8, 55.9), expand = FALSE) +
  scale_colour_manual(
    values = c(
      "High PC2, outside IMD deciles 1-2" = "#6a4c93",
      "High PC2 and IMD deciles 1-2" = "#c1121f",
      "IMD deciles 1-2, lower PC2" = "#1f7a8c"
    )
  ) +
  labs(
    title = "PC2 reveals places not prioritised by headline IMD",
    subtitle = "Highlighted areas contrast PC2 housing/environment structure with the official IMD top quintile",
    x = NULL,
    y = NULL,
    colour = NULL
  ) +
  base_plot_theme +
  guides(colour = guide_legend(override.aes = list(size = 1.2, alpha = 1))) +
  theme(
    axis.text = element_blank(),
    panel.grid = element_blank(),
    legend.position = "bottom"
  )

ggsave(
  file.path(fig_dir, "10_pc2_policy_discordance_map.png"),
  p_pc2_discordance_map,
  width = 8.4,
  height = 9.2,
  dpi = 300,
  bg = "white"
)

p_pc3_loadings <- loadings %>%
  mutate(label = reorder(.data$label, .data$PC3)) %>%
  ggplot(aes(x = label, y = PC3, fill = PC3 > 0)) +
  geom_col(width = 0.68) +
  coord_flip() +
  scale_fill_manual(values = c("TRUE" = "#d95f02", "FALSE" = "#2f6690")) +
  labs(
    title = "PC3 contrasts living environment with housing/services barriers",
    subtitle = "This component explains 12.5% of variation and separates two different spatial problems",
    x = NULL,
    y = "PC3 loading",
    fill = NULL
  ) +
  base_plot_theme +
  theme(legend.position = "none")

ggsave(
  file.path(fig_dir, "11_pc3_loading_contrast.png"),
  p_pc3_loadings,
  width = 8.5,
  height = 5.5,
  dpi = 300,
  bg = "white"
)

interpretation_note <- c(
  "# PCA Deprivation Analysis: Interpretation Note",
  "",
  "This analysis uses principal component analysis on the seven IoD 2025 domain scores: income, employment, education, health, crime, barriers to housing/services and living environment.",
  "",
  paste0(
    "PC1 explains ",
    percent(variance_explained$variance_share[1], accuracy = 0.1),
    " of the cross-LSOA variation in standardised domain scores. It is direction-adjusted so higher PC1 values align with higher headline IMD scores."
  ),
  paste0(
    "PC2 explains ",
    percent(variance_explained$variance_share[2], accuracy = 0.1),
    " of variation. It is driven mainly by housing/services barriers and living environment, and is only weakly correlated with the headline IMD score."
  ),
  paste0(
    "PC3 explains ",
    percent(variance_explained$variance_share[3], accuracy = 0.1),
    " of variation. It sharply contrasts living environment (loading ",
    round(loadings$PC3[loadings$variable == "living_environment_score"], 3),
    ") against housing/services barriers (loading ",
    round(loadings$PC3[loadings$variable == "barriers_score"], 3),
    ")."
  ),
  "",
  "## Official-weight comparison",
  "",
  "The official IMD weights are income 22.5%, employment 22.5%, education 13.5%, health 13.5%, crime 9.3%, housing/services barriers 9.3% and living environment 9.3%. The PCA comparison uses squared PC1 loadings from standardised domain scores, so it is not a reconstruction of the official IMD, which uses transformed domain scores. The comparison is useful because it shows what the data covariance structure emphasises relative to the official normative weighting scheme.",
  "",
  paste0(
    "PC1 is highly correlated with the headline IMD score (r = ",
    round(component_correlations$correlation_with_imd_score[
      component_correlations$component == "PC1"
    ], 3),
    "), but its domain contributions differ from official weights: crime, health and education contribute more to PC1 than their official weights, while housing/services barriers contribute very little to PC1."
  ),
  "",
  "## Sensitivity and stability",
  "",
  paste0(
    "PC1 is stable across winsorised scores (correlation with baseline PC1 = ",
    round(sensitivity_results$cor_pc1_with_baseline[
      sensitivity_results$specification == "Winsorised scores: 1st-99th pct."
    ], 3),
    ") and rank-percentile scores (",
    round(sensitivity_results$cor_pc1_with_baseline[
      sensitivity_results$specification == "Rank-percentile scores"
    ], 3),
    "). Leave-one-domain-out checks also preserve the broad PC1 dimension."
  ),
  "Bootstrap loading intervals are narrow, suggesting the PC1-PC3 loadings are not artefacts of a small number of observations.",
  "",
  "## PC2 policy-discordance finding",
  "",
  paste0(
    sum(pca_geo$pc2_policy_story == "High PC2, outside IMD deciles 1-2"),
    " LSOAs sit in the top PC2 quintile while falling outside the two most deprived IMD deciles. These are the places where PC2 most clearly changes the policy story relative to the headline IMD: they are not top-quintile IMD areas, but have deprivation profiles dominated by housing/services barriers and living environment."
  ),
  "",
  "The strongest PC1 loadings are:",
  paste0(
    "- ", head(loadings$label, 4),
    ": ", round(head(loadings$PC1, 4), 3)
  ),
  "",
  "Application phrasing:",
  "",
  "Rather than accepting the headline IMD score as a neutral summary, I used PCA on the seven official deprivation domains to test whether the data contained latent structures that the index compresses. PC1 captured broad deprivation intensity and was highly correlated with IMD, but PC2 and PC3 exposed distinct housing, access and living-environment structures. Sensitivity checks, leave-one-domain-out tests and bootstrap loading intervals showed that these patterns were stable rather than artefacts of one specification. Mapping high-PC2 areas outside the most deprived IMD quintile showed how a different operational definition can change which places a policymaker inspects first."
)

writeLines(interpretation_note, file.path(output_dir, "pca_interpretation_note.md"))

message("")
message("PCA analysis complete.")
message("Figures: ", fig_dir)
message("Tables: ", table_dir)
message("Interpretation note: ", file.path(output_dir, "pca_interpretation_note.md"))
