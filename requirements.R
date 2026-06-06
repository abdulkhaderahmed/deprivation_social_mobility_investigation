packages <- c(
  "readr",
  "dplyr",
  "tidyr",
  "ggplot2",
  "broom",
  "scales",
  "jsonlite",
  "spdep",
  "showtext",
  "sysfonts",
  "rvest",
  "stringr"
)

missing_packages <- packages[
  !vapply(packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages) > 0) {
  install.packages(missing_packages)
} else {
  message("All required packages are already installed.")
}

