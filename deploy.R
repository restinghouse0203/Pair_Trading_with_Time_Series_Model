# Deploy to shinyapps.io
# Prerequisites: rsconnect configured via setAccountInfo()
# Usage: source("deploy.R")

if (!requireNamespace("rsconnect", quietly = TRUE)) {
  install.packages("rsconnect")
}
library(rsconnect)

app_files <- c(
  "app.R",
  "R/johansen_helpers.R",
  "R/pair_config.R",
  "data/d-bhp0206.txt",
  "data/d-vale0206.txt",
  "data/BHP_OS.csv",
  "data/VALE_OS.csv",
  "data/ko_pep_is.csv",
  "data/KO_OS.csv",
  "data/PEP_OS.csv"
)

existing <- app_files[file.exists(app_files)]
missing <- app_files[!file.exists(app_files)]

cat("=== DEPLOYMENT FILE CHECK ===\n")
for (f in existing) cat("✓", f, "\n")
if (length(missing) > 0) {
  cat("\nMissing (will be skipped):\n")
  for (f in missing) cat("⚠", f, "\n")
}

cat("\nDeploying to shinyapps.io...\n")
rsconnect::deployApp(
  appName = "pair-trading-bhp-vale",
  appTitle = "Pair Trading Analysis: BHP vs VALE",
  appFiles = existing,
  forceUpdate = TRUE,
  launch.browser = TRUE
)

cat("\nDone. Live app: https://tyau0203.shinyapps.io/pair-trading-bhp-vale/\n")
