# Fetch KO/PEP market data into data/ (run once or to refresh)
# Usage: Rscript scripts/fetch_ko_pep_data.R

library(quantmod)
library(zoo)

DATA_DIR <- "data"

getSymbols(c("KO", "PEP"), from = "2001-01-01", to = "2007-12-31")
pair_is <- merge(Ad(KO), Ad(PEP), all = FALSE)
colnames(pair_is) <- c("KO", "PEP")
write.zoo(pair_is, file = file.path(DATA_DIR, "ko_pep_is.csv"), sep = ",")

getSymbols(c("KO", "PEP"), from = "2008-01-01", to = "2023-12-31")
write.zoo(Ad(KO), file = file.path(DATA_DIR, "KO_OS.csv"), sep = ",")
write.zoo(Ad(PEP), file = file.path(DATA_DIR, "PEP_OS.csv"), sep = ",")

cat("Saved ko_pep_is.csv, KO_OS.csv, PEP_OS.csv to", DATA_DIR, "\n")
