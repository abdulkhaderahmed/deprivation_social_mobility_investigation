#!/usr/bin/env Rscript

# Measuring opportunity beyond the dataset:
# IoD 2025 income-health compounding analysis at LSOA level.

required_packages <- c(
  "readr", "dplyr", "ggplot2", "broom", "scales", "jsonlite", "spdep",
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
  library(broom)
  library(scales)
  library(jsonlite)
  library(spdep)
  library(showtext)
  library(sysfonts)
})

font_add_google("EB Garamond", "Garamond")
showtext_auto()
showtext_opts(dpi = 300)
plot_font_family <- "Garamond"

input_file <- "iod2025_file1.csv"
centroid_file <- file.path("data", "raw", "lsoa_2021_centroids.csv")
fig_dir <- file.path("outputs", "figures")
table_dir <- file.path("outputs", "tables")

dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(dirname(centroid_file), recursive = TRUE, showWarnings = FALSE)

if (!file.exists(input_file)) {
  stop("Could not find iod2025_file1.csv in the working directory.", call. = FALSE)
}

rescale_01 <- function(x) {
  limits <- range(x, na.rm = TRUE)
  if (diff(limits) == 0) {
    return(rep(0, length(x)))
  }
  (x - limits[1]) / diff(limits)
}

fmt_int <- function(x) format(round(x), big.mark = ",", scientific = FALSE)
fmt_pct <- function(x, accuracy = 0.1) scales::percent(x, accuracy = accuracy)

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
    if (is.null(response$features) || nrow(response$features) == 0) {
      stop("No features returned by ArcGIS centroid query.", call. = FALSE)
    }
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

raw_iod <- read_csv(input_file, show_col_types = FALSE)

iod <- raw_iod %>%
  transmute(
    lsoa_code = .data$`LSOA code (2021)`,
    lsoa_name = .data$`LSOA name (2021)`,
    la_code = .data$`Local Authority District code (2024)`,
    la_name = .data$`Local Authority District name (2024)`,
    imd_score = .data$`Index of Multiple Deprivation (IMD) Score`,
    imd_rank = .data$`Index of Multiple Deprivation (IMD) Rank (where 1 is most deprived)`,
    imd_decile = .data$`Index of Multiple Deprivation (IMD) Decile (where 1 is most deprived 10% of LSOAs)`,
    income_score = .data$`Income Score (rate)`,
    income_rank = .data$`Income Rank (where 1 is most deprived)`,
    income_decile = .data$`Income Decile (where 1 is most deprived 10% of LSOAs)`,
    employment_score = .data$`Employment Score (rate)`,
    education_score = .data$`Education, Skills and Training Score`,
    health_score = .data$`Health Deprivation and Disability Score`,
    health_rank = .data$`Health Deprivation and Disability Rank (where 1 is most deprived)`,
    health_decile = .data$`Health Deprivation and Disability Decile (where 1 is most deprived 10% of LSOAs)`,
    crime_score = .data$`Crime Score`,
    barriers_score = .data$`Barriers to Housing and Services Score`,
    living_environment_score = .data$`Living Environment Score`,
    total_population = .data$`Total population: mid 2022`
  ) %>%
  mutate(
    income_quintile = ntile(.data$income_rank, 5),
    health_quintile = ntile(.data$health_rank, 5),
    sinkhole = .data$income_quintile == 1 & .data$health_quintile == 1,
    masked_by_top_two_imd_deciles = .data$sinkhole & .data$imd_decile > 2,
    masked_by_worst_imd_decile = .data$sinkhole & .data$imd_decile > 1,
    income_norm = rescale_01(.data$income_score),
    health_norm = rescale_01(.data$health_score),
    employment_norm = rescale_01(.data$employment_score),
    education_norm = rescale_01(.data$education_score),
    crime_norm = rescale_01(.data$crime_score),
    barriers_norm = rescale_01(.data$barriers_score),
    living_environment_norm = rescale_01(.data$living_environment_score),
    compound_score = .data$income_norm * .data$health_norm,
    compound_decile = ntile(desc(.data$compound_score), 10),
    compound_status = case_when(
      .data$masked_by_top_two_imd_deciles ~ "Sinkhole outside IMD deciles 1-2",
      .data$sinkhole ~ "Sinkhole inside IMD deciles 1-2",
      TRUE ~ "Other LSOA"
    )
  )

centroids <- download_lsoa_centroids(centroid_file)

iod_geo <- iod %>%
  left_join(centroids, by = "lsoa_code")

missing_coordinates <- sum(is.na(iod_geo$lat) | is.na(iod_geo$long))
if (missing_coordinates > 0) {
  warning(missing_coordinates, " LSOAs did not join to centroid coordinates.")
}

sinkhole_count <- sum(iod$sinkhole)
masked_top_two_count <- sum(iod$masked_by_top_two_imd_deciles)
masked_worst_decile_count <- sum(iod$masked_by_worst_imd_decile)

summary_stats <- tibble(
  metric = c(
    "Total English LSOAs",
    "Income-health compound hotspots",
    "Hotspots as share of all LSOAs",
    "Hotspots outside IMD deciles 1-2",
    "Share of hotspots outside IMD deciles 1-2",
    "Hotspots outside the single worst IMD decile",
    "Share of hotspots outside the single worst IMD decile",
    "Median IMD decile among hotspots",
    "Median IMD score among hotspots",
    "Median IMD score among non-hotspots"
  ),
  value = c(
    fmt_int(nrow(iod)),
    fmt_int(sinkhole_count),
    fmt_pct(sinkhole_count / nrow(iod)),
    fmt_int(masked_top_two_count),
    fmt_pct(masked_top_two_count / sinkhole_count),
    fmt_int(masked_worst_decile_count),
    fmt_pct(masked_worst_decile_count / sinkhole_count),
    as.character(median(iod$imd_decile[iod$sinkhole], na.rm = TRUE)),
    number(median(iod$imd_score[iod$sinkhole], na.rm = TRUE), accuracy = 0.01),
    number(median(iod$imd_score[!iod$sinkhole], na.rm = TRUE), accuracy = 0.01)
  )
)

top_las <- iod %>%
  group_by(.data$la_code, .data$la_name) %>%
  summarise(
    total_lsoas = n(),
    hotspots = sum(.data$sinkhole),
    hotspots_outside_imd_deciles_1_2 = sum(.data$masked_by_top_two_imd_deciles),
    hotspot_share = .data$hotspots / .data$total_lsoas,
    masked_share_of_hotspots = if_else(
      .data$hotspots > 0,
      .data$hotspots_outside_imd_deciles_1_2 / .data$hotspots,
      NA_real_
    ),
    .groups = "drop"
  ) %>%
  arrange(desc(.data$hotspots), desc(.data$hotspot_share))

masked_examples <- iod %>%
  filter(.data$masked_by_top_two_imd_deciles) %>%
  arrange(desc(.data$compound_score)) %>%
  select(
    lsoa_code, lsoa_name, la_name, imd_decile,
    income_decile, health_decile, imd_score,
    income_score, health_score, compound_score,
    total_population
  )

write_csv(summary_stats, file.path(table_dir, "key_findings.csv"))
write_csv(top_las, file.path(table_dir, "local_authority_hotspots.csv"))
write_csv(masked_examples, file.path(table_dir, "masked_hotspot_examples.csv"))

interaction_model <- lm(
  imd_score ~ income_norm * health_norm +
    employment_norm + education_norm + crime_norm +
    barriers_norm + living_environment_norm,
  data = iod
)

model_results <- tidy(interaction_model, conf.int = TRUE) %>%
  mutate(
    estimate = round(.data$estimate, 5),
    std.error = round(.data$std.error, 5),
    statistic = round(.data$statistic, 3),
    p.value = signif(.data$p.value, 4),
    conf.low = round(.data$conf.low, 5),
    conf.high = round(.data$conf.high, 5)
  )

model_glance <- glance(interaction_model) %>%
  mutate(across(where(is.numeric), ~ round(.x, 5)))

write_csv(model_results, file.path(table_dir, "interaction_model_coefficients.csv"))
write_csv(model_glance, file.path(table_dir, "interaction_model_summary.csv"))

spatial_input <- iod_geo %>%
  filter(!is.na(.data$long), !is.na(.data$lat))

coords <- as.matrix(spatial_input[, c("long", "lat")])
# The coordinates are only used to define a local 6-nearest-neighbour graph for
# Moran's I. Planar KNN is much faster here than great-circle distance and gives
# the same kind of exploratory clustering diagnostic needed for this project.
knn <- knearneigh(coords, k = 6)
neighbors <- knn2nb(knn)
weights <- nb2listw(neighbors, style = "W")

moran_compound <- moran.test(spatial_input$compound_score, weights)
moran_sinkhole <- moran.test(as.numeric(spatial_input$sinkhole), weights)

spatial_results <- tibble(
  test = c("Moran's I: compound score", "Moran's I: hotspot indicator"),
  moran_i = c(
    unname(moran_compound$estimate[["Moran I statistic"]]),
    unname(moran_sinkhole$estimate[["Moran I statistic"]])
  ),
  expectation = c(
    unname(moran_compound$estimate[["Expectation"]]),
    unname(moran_sinkhole$estimate[["Expectation"]])
  ),
  variance = c(
    unname(moran_compound$estimate[["Variance"]]),
    unname(moran_sinkhole$estimate[["Variance"]])
  ),
  statistic = c(unname(moran_compound$statistic), unname(moran_sinkhole$statistic)),
  p_value = c(moran_compound$p.value, moran_sinkhole$p.value)
) %>%
  mutate(
    across(
      c("moran_i", "expectation", "variance", "statistic", "p_value"),
      ~ signif(.x, 5)
    )
  )

write_csv(spatial_results, file.path(table_dir, "spatial_clustering_tests.csv"))

status_colours <- c(
  "Other LSOA" = "#a7a7a7",
  "Sinkhole inside IMD deciles 1-2" = "#1f7a8c",
  "Sinkhole outside IMD deciles 1-2" = "#c1121f"
)

p_imd_distribution <- iod %>%
  ggplot(aes(x = factor(imd_decile), fill = compound_status)) +
  geom_bar(width = 0.78) +
  scale_fill_manual(values = status_colours) +
  scale_y_continuous(labels = comma) +
  labs(
    title = "Income-health compound hotspots across the official IMD deciles",
    subtitle = "Hotspots are LSOAs in the worst national quintile for both income and health deprivation",
    x = "Official IMD decile, where 1 is most deprived",
    y = "Number of LSOAs",
    fill = NULL
  ) +
  base_plot_theme +
  theme(
    legend.position = "bottom"
  )

ggsave(
  file.path(fig_dir, "01_hotspots_by_imd_decile.png"),
  p_imd_distribution,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)

p_interaction <- iod %>%
  ggplot(aes(x = income_norm, y = health_norm, colour = compound_status)) +
  geom_point(alpha = 0.55, size = 0.9) +
  geom_vline(
    xintercept = min(iod$income_norm[iod$income_quintile == 1], na.rm = TRUE),
    colour = "#333333",
    linewidth = 0.35,
    linetype = "dashed"
  ) +
  geom_hline(
    yintercept = min(iod$health_norm[iod$health_quintile == 1], na.rm = TRUE),
    colour = "#333333",
    linewidth = 0.35,
    linetype = "dashed"
  ) +
  scale_colour_manual(values = status_colours) +
  scale_x_continuous(labels = percent_format(accuracy = 1)) +
  scale_y_continuous(labels = percent_format(accuracy = 1)) +
  labs(
    title = "The non-linearity appears where income and health deprivation overlap",
    subtitle = "Scores are min-max normalised; dashed lines mark the threshold for the most deprived quintile",
    x = "Income deprivation score, normalised",
    y = "Health deprivation and disability score, normalised",
    colour = NULL
  ) +
  base_plot_theme +
  guides(colour = guide_legend(override.aes = list(size = 1.35, alpha = 1))) +
  theme(
    legend.position = "bottom"
  )

ggsave(
  file.path(fig_dir, "02_income_health_interaction.png"),
  p_interaction,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)

p_top_las <- top_las %>%
  slice_head(n = 15) %>%
  mutate(la_name = reorder(.data$la_name, .data$hotspots)) %>%
  ggplot(aes(x = la_name, y = hotspots, fill = hotspot_share)) +
  geom_col(width = 0.72) +
  coord_flip() +
  scale_y_continuous(labels = comma) +
  scale_fill_gradient(low = "#b7e4c7", high = "#1b4332", labels = percent) +
  labs(
    title = "Local authorities with the most income-health compound hotspots",
    x = NULL,
    y = "Number of hotspot LSOAs",
    fill = "Share of local LSOAs"
  ) +
  base_plot_theme

ggsave(
  file.path(fig_dir, "03_top_local_authorities.png"),
  p_top_las,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)

map_points <- iod_geo %>%
  filter(.data$sinkhole, !is.na(.data$lat), !is.na(.data$long)) %>%
  transmute(
    lsoa_code,
    lsoa_name,
    la_name,
    lat = round(.data$lat, 6),
    long = round(.data$long, 6),
    imd_decile,
    income_decile,
    health_decile,
    compound_score = round(.data$compound_score, 4),
    status = if_else(
      .data$masked_by_top_two_imd_deciles,
      "Outside IMD deciles 1-2",
      "Inside IMD deciles 1-2"
    )
  )

map_json <- jsonlite::toJSON(map_points, dataframe = "rows", auto_unbox = TRUE, digits = 7)

map_html <- sprintf(
'<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>IoD 2025 Income-Health Compound Hotspots</title>
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css">
  <style>
    html, body { height: 100%%; margin: 0; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; color: #17202a; }
    #map { height: 100%%; width: 100%%; }
    .panel {
      position: absolute; z-index: 1000; top: 18px; left: 18px; width: min(360px, calc(100%% - 36px));
      background: rgba(255, 255, 255, 0.94); border: 1px solid #d7dde2; border-radius: 8px;
      box-shadow: 0 12px 28px rgba(0,0,0,0.13); padding: 16px;
    }
    h1 { font-size: 18px; line-height: 1.2; margin: 0 0 8px; }
    p { font-size: 13px; line-height: 1.42; margin: 0 0 12px; color: #3a4651; }
    .stats { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-bottom: 12px; }
    .stat { border: 1px solid #e1e6ea; border-radius: 6px; padding: 8px; background: #f8fafb; }
    .stat strong { display: block; font-size: 18px; }
    .stat span { display: block; font-size: 11px; color: #52616f; }
    .controls { display: flex; gap: 7px; flex-wrap: wrap; }
    button {
      border: 1px solid #cbd5de; background: white; color: #17202a; border-radius: 6px;
      padding: 7px 9px; font-size: 12px; cursor: pointer;
    }
    button.active { background: #102a43; color: white; border-color: #102a43; }
    .legend {
      position: absolute; z-index: 1000; right: 18px; bottom: 24px; background: rgba(255,255,255,0.94);
      border: 1px solid #d7dde2; border-radius: 8px; padding: 10px 12px; font-size: 12px;
      box-shadow: 0 8px 20px rgba(0,0,0,0.11);
    }
    .key { display: flex; align-items: center; gap: 7px; margin: 5px 0; }
    .dot { width: 10px; height: 10px; border-radius: 50%%; display: inline-block; }
    @media (max-width: 720px) {
      .panel { left: 10px; top: 10px; width: calc(100%% - 20px); box-sizing: border-box; }
      .legend { left: 10px; right: auto; bottom: 18px; }
    }
  </style>
</head>
<body>
  <div id="map"></div>
  <section class="panel">
    <h1>IoD 2025 income-health compound hotspots</h1>
    <p>Each point is an LSOA in the worst national quintile for both Income deprivation and Health Deprivation and Disability.</p>
    <div class="stats">
      <div class="stat"><strong>%s</strong><span>compound hotspots</span></div>
      <div class="stat"><strong>%s</strong><span>outside IMD deciles 1-2</span></div>
      <div class="stat"><strong>%s</strong><span>visible points</span></div>
      <div class="stat"><strong>%s</strong><span>all English LSOAs</span></div>
    </div>
    <div class="controls">
      <button class="active" data-filter="all">All hotspots</button>
      <button data-filter="outside">Outside IMD 1-2</button>
      <button data-filter="inside">Inside IMD 1-2</button>
    </div>
  </section>
  <section class="legend">
    <div class="key"><span class="dot" style="background:#c1121f"></span> Outside IMD deciles 1-2</div>
    <div class="key"><span class="dot" style="background:#1f7a8c"></span> Inside IMD deciles 1-2</div>
  </section>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <script>
    const points = %s;
    const map = L.map("map", { preferCanvas: true }).setView([52.7, -1.6], 6);
    L.tileLayer("https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png", {
      attribution: "&copy; OpenStreetMap contributors &copy; CARTO",
      maxZoom: 18
    }).addTo(map);

    const layer = L.layerGroup().addTo(map);
    const buttons = document.querySelectorAll("button[data-filter]");
    const visibleCount = document.querySelector(".stat:nth-child(3) strong");

    function escapeHtml(value) {
      return String(value).replace(/[&<>"\']/g, function(character) {
        return ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", "\\"": "&quot;", "\'": "&#39;" })[character];
      });
    }

    function colour(status) {
      return status === "Outside IMD deciles 1-2" ? "#c1121f" : "#1f7a8c";
    }

    function radius(status) {
      return status === "Outside IMD deciles 1-2" ? 5.2 : 3.6;
    }

    function render(filter) {
      layer.clearLayers();
      const selected = points.filter(function(point) {
        if (filter === "outside") return point.status === "Outside IMD deciles 1-2";
        if (filter === "inside") return point.status === "Inside IMD deciles 1-2";
        return true;
      });

      selected.forEach(function(point) {
        const popup = `
          <strong>${escapeHtml(point.lsoa_name)}</strong><br>
          ${escapeHtml(point.la_name)}<br>
          IMD decile: ${point.imd_decile}<br>
          Income decile: ${point.income_decile}<br>
          Health decile: ${point.health_decile}<br>
          Compound score: ${point.compound_score}<br>
          <strong>${escapeHtml(point.status)}</strong>
        `;

        L.circleMarker([point.lat, point.long], {
          radius: radius(point.status),
          color: colour(point.status),
          weight: 1,
          fillColor: colour(point.status),
          fillOpacity: 0.68
        }).bindPopup(popup).addTo(layer);
      });

      visibleCount.textContent = selected.length.toLocaleString("en-GB");
    }

    buttons.forEach(function(button) {
      button.addEventListener("click", function() {
        buttons.forEach(function(b) { b.classList.remove("active"); });
        button.classList.add("active");
        render(button.dataset.filter);
      });
    });

    render("all");
  </script>
</body>
</html>',
  fmt_int(nrow(map_points)),
  fmt_int(sum(map_points$status == "Outside IMD deciles 1-2")),
  fmt_int(nrow(map_points)),
  fmt_int(nrow(iod)),
  map_json
)

writeLines(map_html, file.path("outputs", "iod2025_interactive_map.html"))

interaction_term <- model_results %>%
  filter(.data$term == "income_norm:health_norm") %>%
  slice(1)

essay_note <- c(
  "# IoD 2025 analysis evidence note",
  "",
  "## Definition",
  "",
  "I defined an income-health compound hotspot as an LSOA in the most deprived national quintile for both the Income domain and the Health Deprivation and Disability domain. This keeps the argument grounded in the official IoD ranks while letting the analysis ask whether the overlap of domains reveals additional policy signal.",
  "",
  "## Findings you can cite",
  "",
  paste0("- Total English LSOAs analysed: ", fmt_int(nrow(iod)), "."),
  paste0("- Income-health compound hotspots: ", fmt_int(sinkhole_count), " LSOAs, or ", fmt_pct(sinkhole_count / nrow(iod)), " of all English LSOAs."),
  paste0("- Hotspots outside the two most deprived IMD deciles: ", fmt_int(masked_top_two_count), ", or ", fmt_pct(masked_top_two_count / sinkhole_count), " of hotspots."),
  paste0("- Hotspots outside the single most deprived IMD decile: ", fmt_int(masked_worst_decile_count), ", or ", fmt_pct(masked_worst_decile_count / sinkhole_count), " of hotspots."),
  paste0("- Interaction model term for income x health: coefficient ", number(interaction_term$estimate, accuracy = 0.00001), ", p-value ", signif(interaction_term$p.value, 3), "."),
  paste0("- Spatial clustering: Moran's I for the compound score is ", signif(spatial_results$moran_i[1], 4), " with p-value ", signif(spatial_results$p_value[1], 3), "."),
  "",
  "## Careful wording for the personal statement",
  "",
  paste0(
    "Using the English Indices of Deprivation 2025, I treated the overlap between income deprivation and health deprivation as a measurement problem rather than a simple ranking exercise. ",
    "At LSOA level, I identified ", fmt_int(sinkhole_count), " areas in the worst national quintile on both domains; ",
    fmt_int(masked_top_two_count), " of these did not sit within the two most deprived IMD deciles. ",
    "The result did not show that the official index is wrong. It showed something more useful for policy: additive deprivation measures can make the interaction between poor health and low income harder to see unless the analyst tests the domains jointly and spatially."
  ),
  "",
  "## Caveat",
  "",
  "This is an exploratory measurement project, not a causal estimate. The strongest claim is about how different operational definitions of deprivation alter the areas a policymaker would inspect first."
)

writeLines(essay_note, file.path("outputs", "essay_evidence.md"))

message("")
message("Analysis complete.")
message("Key findings: ", file.path(table_dir, "key_findings.csv"))
message("Figures: ", fig_dir)
message("Interactive map: ", file.path("outputs", "iod2025_interactive_map.html"))
message("Essay evidence note: ", file.path("outputs", "essay_evidence.md"))
