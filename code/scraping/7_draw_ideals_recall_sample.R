## Draw the blind sample for the stated-ideals false-negative check.
##
## The 832 posts the first LLM coding flagged as stating an ideal were all
## hand-coded by two coders (data/nairaland_ideals_master.csv). This script
## draws a simple random sample of 200 from the 15,332 analysis-corpus posts
## that NEITHER LLM coding flagged as stating an ideal, so a human can check
## how many stated ideals both screens missed.
##
## Not covered: the 137 posts the second LLM coding (Codex) flagged but the
## first did not. They were never hand-coded and are outside this frame.
##
## Outputs (data/nairaland/qualitative_coding/ideals/recall/)
##   ideals_recall_packet.csv   200 posts, shuffled, blank code columns
##   ideals_recall_key.csv      the sampled post keys and the frame size
## The packet was drawn on 2026-11-10 and has since been hand-coded, so this
## script stops rather than overwrite it. Scored by
## 8_score_human_validation.R.
## Usage: Rscript code/scraping/7_draw_ideals_recall_sample.R

## Library packages
library(tidyverse)
library(here)

set.seed(20261110)
key <- c("tid", "page", "k")
coding_dir <- here("data", "nairaland", "qualitative_coding")
out_dir <- file.path(coding_dir, "ideals", "recall")

## analysis corpus, hand-coded packet, and the second LLM coding
corpus <- read_csv(file.path(coding_dir, "windowed_posts.csv"), show_col_types = FALSE)
packet_832 <- read_csv(here("data", "nairaland_ideals_master.csv"), show_col_types = FALSE)
codex <- read_csv(file.path(coding_dir, "ideals", "llm", "stated_ideals_codex.csv"),
                  show_col_types = FALSE)
stopifnot(nrow(corpus) == 16282, !anyDuplicated(corpus[key]))

## sampling frame: corpus posts flagged by neither LLM coding
frame <- corpus %>%
  anti_join(packet_832, by = key) %>%
  left_join(codex %>% select(all_of(key), has_ideal), by = key)
stopifnot(!anyNA(frame$has_ideal))
cat("not in the hand-coded packet:", nrow(frame),
    "| flagged by second coding only:", sum(frame$has_ideal == 1), "\n")

frame <- frame %>%
  filter(has_ideal == 0)
cat("frame, flagged by neither:", nrow(frame), "\n")

## simple random sample of 200; slice_sample also puts them in random order
sampled <- frame %>%
  slice_sample(n = 200) %>%
  mutate(item = row_number())
stopifnot(nrow(sampled) == 200)

## never overwrite a packet that may already hold human codes
packet_path <- file.path(out_dir, "ideals_recall_packet.csv")
if (file.exists(packet_path)) stop("packet already exists; move it before redrawing")

## blind packet: blank columns for the coder
packet <- sampled %>%
  transmute(item, tid, page, k, post_year, title, text,
            states_ideal = "", ideal_n = "", note = "")
write_excel_csv(packet, packet_path)

write_csv(sampled %>% transmute(item, tid, page, k, frame_n = nrow(frame)),
          file.path(out_dir, "ideals_recall_key.csv"))
