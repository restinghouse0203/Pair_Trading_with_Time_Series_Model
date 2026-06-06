# Local launcher for the Pair Trading Shiny app
# Usage (from project root): source("run.R")

required_packages <- c("shiny", "urca", "zoo", "tseries")
missing <- required_packages[!required_packages %in% installed.packages()[, "Package"]]
if (length(missing) > 0) {
  install.packages(missing)
}

data_files <- c("data/d-bhp0206.txt", "data/d-vale0206.txt")
if (!all(file.exists(data_files))) {
  stop("Missing data files in data/. See README.md.")
}

cat("Starting Pair Trading Shiny app...\n")
cat("Open http://127.0.0.1:3838 in Chrome or Firefox if browser does not open.\n\n")
shiny::runApp("app.R", host = "127.0.0.1", port = 3838, launch.browser = TRUE)
