source("R/utils.R")
required_packages(c("readr", "dplyr", "scales"))

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(scales)
})

panel_file <- project_path("data", "processed", "allocation_modelling_panel.csv")
audit_file <- project_path("outputs", "tables", "fairness_residual_audit.csv")
dashboard_file <- project_path("dashboard", "recovery_grant_dashboard.html")

if (!file.exists(panel_file)) {
  stop("Run R/03_build_modelling_panel.R first.", call. = FALSE)
}

panel <- read_csv(panel_file, show_col_types = FALSE)
audit <- if (file.exists(audit_file)) {
  read_csv(audit_file, show_col_types = FALSE)
} else {
  tibble()
}

format_money <- function(x) {
  dollar(x, prefix = "&pound;", accuracy = 1, big.mark = ",")
}

format_rate <- function(x) {
  dollar(x, prefix = "&pound;", accuracy = 0.01, big.mark = ",")
}

table_rows <- function(data, columns) {
  if (nrow(data) == 0) {
    return("<tr><td colspan='4'>No rows available yet.</td></tr>")
  }

  apply(data[, columns, drop = FALSE], 1, function(row) {
    paste0("<tr>", paste0("<td>", row, "</td>", collapse = ""), "</tr>")
  }) |>
    paste(collapse = "\n")
}

recovery <- panel %>%
  filter(.data$programme == "Recovery Grant")

summary_cards <- tibble(
  label = c(
    "Total allocation",
    "Funded authorities",
    "Median per resident",
    "Median per deprived resident",
    "Median per deprived LSOA"
  ),
  value = c(
    format_money(sum(recovery$allocation_gbp, na.rm = TRUE)),
    comma(nrow(recovery)),
    format_rate(median(recovery$allocation_per_resident, na.rm = TRUE)),
    format_rate(median(recovery$allocation_per_deprived_resident, na.rm = TRUE)),
    format_money(median(recovery$allocation_per_deprived_lsoa, na.rm = TRUE))
  )
)

top_deprived_resident <- recovery %>%
  arrange(desc(.data$allocation_per_deprived_resident)) %>%
  slice_head(n = 10) %>%
  transmute(
    Authority = .data$authority_name,
    `Per resident` = format_rate(.data$allocation_per_resident),
    `Per deprived resident` = format_rate(.data$allocation_per_deprived_resident),
    `IMD mean` = number(.data$imd_score_mean, accuracy = 0.1)
  )

bottom_deprived_resident <- recovery %>%
  filter(!is.na(.data$allocation_per_deprived_resident)) %>%
  arrange(.data$allocation_per_deprived_resident) %>%
  slice_head(n = 10) %>%
  transmute(
    Authority = .data$authority_name,
    `Per resident` = format_rate(.data$allocation_per_resident),
    `Per deprived resident` = format_rate(.data$allocation_per_deprived_resident),
    `IMD mean` = number(.data$imd_score_mean, accuracy = 0.1)
  )

residual_table <- audit %>%
  filter(.data$programme == "Recovery Grant") %>%
  arrange(.data$funding_gap) %>%
  slice_head(n = 10) %>%
  transmute(
    Authority = .data$authority_name,
    Outcome = .data$model_outcome,
    `Funding gap` = format_rate(.data$funding_gap),
    `IMD mean` = number(.data$imd_score_mean, accuracy = 0.1)
  )

cards_html <- summary_cards %>%
  mutate(
    html = paste0(
      "<article class='card'><span>",
      .data$label,
      "</span><strong>",
      .data$value,
      "</strong></article>"
    )
  ) %>%
  pull(.data$html) %>%
  paste(collapse = "\n")

html <- paste0(
  "<!doctype html>
<html lang='en'>
<head>
<meta charset='utf-8'>
<meta name='viewport' content='width=device-width, initial-scale=1'>
<title>Recovery Grant Fairness Audit</title>
<style>
body { margin: 0; font-family: Georgia, 'Times New Roman', serif; color: #17202a; background: #f6f7f8; }
header { background: #102a43; color: white; padding: 28px 36px; }
h1 { margin: 0 0 8px; font-size: 30px; }
p { max-width: 900px; line-height: 1.5; }
main { padding: 28px 36px 48px; }
.cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(190px, 1fr)); gap: 14px; margin-bottom: 26px; }
.card { background: white; border: 1px solid #d8dee4; border-radius: 8px; padding: 16px; }
.card span { display: block; color: #52616f; font-size: 13px; margin-bottom: 7px; }
.card strong { font-size: 24px; }
section { background: white; border: 1px solid #d8dee4; border-radius: 8px; padding: 18px; margin: 18px 0; overflow-x: auto; }
h2 { margin: 0 0 12px; font-size: 20px; }
table { border-collapse: collapse; width: 100%; font-size: 14px; }
th, td { border-bottom: 1px solid #e5e7eb; text-align: left; padding: 9px 8px; }
th { color: #344054; font-weight: 700; }
.note { color: #52616f; font-size: 14px; }
</style>
</head>
<body>
<header>
<h1>Recovery Grant Fairness Audit</h1>
<p>This dashboard compares Recovery Grant allocation per resident with allocation per deprived resident and per deprived LSOA. It is diagnostic: it tests allocation consistency under alternative definitions of need, rather than claiming causality.</p>
</header>
<main>
<div class='cards'>", cards_html, "</div>
<section>
<h2>Highest Allocation Per Deprived Resident</h2>
<table><thead><tr><th>Authority</th><th>Per resident</th><th>Per deprived resident</th><th>IMD mean</th></tr></thead><tbody>",
  table_rows(top_deprived_resident, names(top_deprived_resident)),
  "</tbody></table>
</section>
<section>
<h2>Lowest Allocation Per Deprived Resident</h2>
<table><thead><tr><th>Authority</th><th>Per resident</th><th>Per deprived resident</th><th>IMD mean</th></tr></thead><tbody>",
  table_rows(bottom_deprived_resident, names(bottom_deprived_resident)),
  "</tbody></table>
</section>
<section>
<h2>Model Residual Watchlist</h2>
<p class='note'>Negative gaps indicate authorities receiving less than the PCA-enhanced model predicts from deprivation need.</p>
<table><thead><tr><th>Authority</th><th>Outcome</th><th>Funding gap</th><th>IMD mean</th></tr></thead><tbody>",
  table_rows(residual_table, names(residual_table)),
  "</tbody></table>
</section>
</main>
</body>
</html>"
)

writeLines(html, dashboard_file)
message("Wrote static dashboard: ", dashboard_file)
