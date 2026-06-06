old_wd <- getwd()

if (!file.exists("R/utils.R") && dir.exists("funding_allocation_fairness")) {
  setwd("funding_allocation_fairness")
}

on.exit(setwd(old_wd), add = TRUE)

source("R/01_build_deprivation_features.R")
source("R/02_download_recovery_grant_target.R")
source("R/02_collect_allocation_targets.R")
source("R/03_build_modelling_panel.R")
source("R/03b_join_social_mobility_proxies.R")
source("R/04_fit_models.R")
source("R/05_explain_and_audit_allocations.R")
source("R/06_generate_static_dashboard.R")

message("")
message("Funding allocation fairness scaffold run complete.")
