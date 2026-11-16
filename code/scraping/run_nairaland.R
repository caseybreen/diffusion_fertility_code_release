## Rebuild every Nairaland data product and exhibit, in dependency order.
##
##   Rscript code/scraping/run_nairaland.R
##
## Run after code/10_nairaland_data_prep.Rmd (00_run_all.Rmd does this).
##
## 1. Script coding consensus (two LLM codings -> consensus + reliability)
## 2. Ideals master list (human coding + all reconciliation sheets)
## 3. Human validation of the LLM coding (script holdout, ideals recall)
## 4. Exhibits that read them
##
## All coding inputs live in data/nairaland/qualitative_coding/ (see the
## README there).

library(here)
source(here("code", "helpers.R"))

step <- function(label, expr) {
  message("\n== ", label)
  force(expr)
}

step("1. script consensus",
     source(here("code", "scraping", "5_build_consensus_coding.R")))
step("2. ideals master list",
     source(here("code", "scraping", "6_build_human_reconciled_ideals.R")))
step("3. human validation",
     source(here("code", "scraping", "8_score_human_validation.R")))

rmds <- c("12_nairaland_ideals_plot.Rmd",   # Figure 9 (both panels)
          "13_nairaland_tables.Rmd")        # Table 1, Tables A1 and A5, reliability table

for (f in rmds) step(paste("4.", f), source_rmd(here("code", f)))

message("\nAll Nairaland exhibits rebuilt.")
