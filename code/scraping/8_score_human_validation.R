## Score the checks of the LLM coding against the human coding.
##
## 1. Fertility scripts holdout. The author hand-coded a stratified holdout of
##    200 posts (100 flagged by either LLM coding, 100 flagged by neither) on
##    the six script codes. Agreement with the LLM coding is reported two ways:
##    against the consensus code (both LLMs = 1) on all 200 posts, and against
##    the LLM code on the cells where the two LLMs agree with each other.
## 2. Stated ideals recall. The author hand-coded a simple random sample of 200
##    posts that neither LLM flagged as stating an ideal number of children.
##    The share that do state one is the miss rate of the LLM screen.
## 3. Stated ideals, LLM vs human. The analysis uses the reconciled human
##    coding of the 832 flagged posts. Both LLMs also recorded the stated
##    number and coded rationales, before the human coding and unseen by the
##    human coders. Agreement with the reconciled human coding is reported for
##    the number (intraclass correlation), for whether the post gives a
##    rationale, and for the rationale category (Cohen's kappa). The LLMs
##    used an earlier ten-category rationale scheme, so their categories are
##    mapped to the seven human categories by definition (see the crosswalk
##    below). Population and Societal Wellbeing has no LLM counterpart and is
##    left out of the category comparison.
##
## Inputs (data/nairaland/qualitative_coding/)
##   fertility_scripts/holdout/holdout_packet_v2_1137.csv   author codes
##   fertility_scripts/llm/scripts_coded_claude.csv, scripts_coded_codex.csv
##   ideals/recall/ideals_recall_packet.csv                 author codes
##   ideals/recall/ideals_recall_key.csv                    frame size
##   ideals/llm/stated_ideals_full.csv, stated_ideals_codex.csv        LLM numbers
##   ideals/llm/rationales_coded_claude.csv, rationales_coded_codex.csv
##   data/nairaland_ideals_master.csv                       reconciled human codes
## Outputs
##   fertility_scripts/holdout/holdout_agreement.csv
##   ideals/recall/ideals_recall_result.csv
##   ideals/ideals_llm_vs_human_agreement.csv
## Usage: Rscript code/scraping/8_score_human_validation.R

library(tidyverse)
library(here)

coding_dir <- here("data", "nairaland", "qualitative_coding")
scripts_dir <- file.path(coding_dir, "fertility_scripts")
recall_dir <- file.path(coding_dir, "ideals", "recall")
ideals_dir <- file.path(coding_dir, "ideals")

dims <- c("endorses_planning", "endorses_modern", "endorses_autonomy",
          "opposes_planning", "opposes_modern", "denies_autonomy")
key <- c("tid", "page", "k")

## Cohen's kappa for two 0/1 vectors
kappa <- function(a, b) {
  p_obs <- mean(a == b)
  p_exp <- mean(a) * mean(b) + (1 - mean(a)) * (1 - mean(b))
  if (p_exp >= 1) return(NA_real_)
  (p_obs - p_exp) / (1 - p_exp)
}

## intraclass correlation for two raters: two-way, absolute agreement, single
## rater, ICC(A,1). The same measure reported for the two human coders.
icc <- function(a, b) {
  ratings <- cbind(a, b)
  n <- nrow(ratings)
  grand_mean <- mean(ratings)
  ms_posts <- 2 * sum((rowMeans(ratings) - grand_mean)^2) / (n - 1)
  ms_raters <- n * sum((colMeans(ratings) - grand_mean)^2)
  residual <- ratings - rowMeans(ratings) -
    matrix(colMeans(ratings), n, 2, byrow = TRUE) + grand_mean
  ms_error <- sum(residual^2) / (n - 1)
  (ms_posts - ms_error) / (ms_posts + ms_error + 2 / n * (ms_raters - ms_error))
}

## ---- 1. fertility scripts holdout ----

## the packet was saved from Excel in latin1
author <- read_csv(file.path(scripts_dir, "holdout", "holdout_packet_v2_1137.csv"),
                   locale = locale(encoding = "latin1"), show_col_types = FALSE)
claude <- read_csv(file.path(scripts_dir, "llm", "scripts_coded_claude.csv"),
                   show_col_types = FALSE)
codex <- read_csv(file.path(scripts_dir, "llm", "scripts_coded_codex.csv"),
                  show_col_types = FALSE)

to_long <- function(df, name) {
  df %>%
    select(all_of(key), all_of(dims)) %>%
    pivot_longer(all_of(dims), names_to = "dimension", values_to = name)
}

holdout <- to_long(author, "author") %>%
  left_join(to_long(claude, "claude"), by = c(key, "dimension")) %>%
  left_join(to_long(codex, "codex"), by = c(key, "dimension")) %>%
  mutate(consensus = as.integer(claude == 1 & codex == 1),
         llm_agree = claude == codex)

stopifnot(nrow(holdout) == 200 * length(dims), !anyNA(holdout))

score <- function(df) {
  df %>%
    summarise(n_cells = n(),
              author_positive = sum(author),
              consensus_positive = sum(consensus),
              kappa_vs_consensus = kappa(author, consensus),
              n_llm_agree = sum(llm_agree),
              kappa_llm_agree = kappa(author[llm_agree], claude[llm_agree]),
              kappa_vs_claude = kappa(author, claude),
              kappa_vs_codex = kappa(author, codex))
}

by_dimension <- holdout %>%
  group_by(dimension) %>%
  score() %>%
  arrange(match(dimension, dims))

pooled_endorse <- holdout %>%
  filter(dimension %in% dims[1:3]) %>%
  score() %>%
  mutate(dimension = "pooled: three endorsing scripts")

pooled_all <- holdout %>%
  score() %>%
  mutate(dimension = "pooled: all six codes")

## post level: does the post carry any of the six codes
post_level <- holdout %>%
  group_by(tid, page, k) %>%
  summarise(author = as.integer(any(author == 1)),
            consensus = as.integer(any(consensus == 1)),
            .groups = "drop") %>%
  summarise(dimension = "post level: any script code",
            n_cells = n(),
            author_positive = sum(author),
            consensus_positive = sum(consensus),
            kappa_vs_consensus = kappa(author, consensus))

agreement <- bind_rows(by_dimension, pooled_endorse, pooled_all, post_level) %>%
  mutate(across(starts_with("kappa"), ~ round(.x, 3)))

write_csv(agreement, file.path(scripts_dir, "holdout", "holdout_agreement.csv"))
print(agreement, width = 200)

## ---- 2. stated ideals recall ----

recall <- read_csv(file.path(recall_dir, "ideals_recall_packet.csv"),
                   show_col_types = FALSE)
frame_n <- read_csv(file.path(recall_dir, "ideals_recall_key.csv"),
                    show_col_types = FALSE) %>%
  distinct(frame_n) %>%
  pull(frame_n)

stopifnot(length(frame_n) == 1, !anyNA(recall$states_ideal),
          all(recall$states_ideal %in% c(0, 1)))

## exact (Clopper-Pearson) one-sided 95% upper bound on the miss rate
recall_result <- recall %>%
  summarise(n_coded = n(),
            n_states_ideal = sum(states_ideal)) %>%
  mutate(miss_rate = n_states_ideal / n_coded,
         upper_95_one_sided = qbeta(0.95, n_states_ideal + 1, n_coded - n_states_ideal),
         frame_n = frame_n,
         implied_missed_upper = floor(upper_95_one_sided * frame_n))

write_csv(recall_result, file.path(recall_dir, "ideals_recall_result.csv"))
print(recall_result, width = 200)

## ---- 3. stated ideals: LLM vs reconciled human coding ----

## posts the human coders judged to state an ideal
master <- read_csv(here("data", "nairaland_ideals_master.csv"), show_col_types = FALSE) %>%
  filter(states_ideal)

human <- master %>%
  select(all_of(key), human_n = ideal_n, human_rationale = gives_rationale)

human_categories <- master %>%
  select(all_of(key), starts_with("category_")) %>%
  pivot_longer(starts_with("category_"), values_to = "category", values_drop_na = TRUE) %>%
  distinct(tid, page, k, category) %>%
  mutate(human = 1L)

## the ten LLM rationale categories, mapped to the human categories from the
## two sets of definitions; family_planning (contraception or spacing
## practicalities) and traditional_norm have no human counterpart
crosswalk <- tribble(
  ~llm_category,        ~category,
  "economic_cost",      "Economic Costs and Investment in Children",
  "child_quality",      "Economic Costs and Investment in Children",
  "career_aspiration",  "Parenting Burden, Career Tradeoffs",
  "womens_autonomy",    "Pregnancy and Childbirth Concerns",
  "religion_blessing",  "Religious Beliefs and Divine Will",
  "lineage_continuity", "Relational and Support Benefits of Children",
  "security_status",    "Relational and Support Benefits of Children",
  "modern_western",     "Modernity and Western or Elite Family Norms",
  "family_planning",    NA,
  "traditional_norm",   NA)

mapped_categories <- crosswalk %>%
  filter(!is.na(category)) %>%
  distinct(category) %>%
  pull(category)

## first LLM: one row per flagged post; rationales are semicolon-separated,
## NA when the post gives none
claude_n <- read_csv(file.path(ideals_dir, "llm", "stated_ideals_full.csv"),
                     show_col_types = FALSE) %>%
  select(all_of(key), llm_n = ideal_n)

claude_rationales <- read_csv(file.path(ideals_dir, "llm", "rationales_coded_claude.csv"),
                              show_col_types = FALSE) %>%
  select(all_of(key), rationales) %>%
  separate_rows(rationales, sep = ";") %>%
  rename(llm_category = rationales)

## second LLM: numbers for the posts it judged to state an ideal; rationales
## are one 0/1 column per category, coded for 741 of the 832 posts
codex_n <- read_csv(file.path(ideals_dir, "llm", "stated_ideals_codex.csv"),
                    show_col_types = FALSE) %>%
  filter(has_ideal == 1) %>%
  select(all_of(key), llm_n = ideal_n)

codex_rationales <- read_csv(file.path(ideals_dir, "llm", "rationales_coded_codex.csv"),
                             show_col_types = FALSE) %>%
  select(all_of(key), all_of(crosswalk$llm_category)) %>%
  pivot_longer(all_of(crosswalk$llm_category), names_to = "llm_category") %>%
  mutate(llm_category = if_else(value == 1, llm_category, NA_character_)) %>%
  select(-value)

stopifnot(all(na.omit(claude_rationales$llm_category) %in% crosswalk$llm_category))

## llm_rationales: one row per post x LLM category, llm_category NA when the
## post has no rationale
score_ideals <- function(llm_n, llm_rationales, coder) {

  ## stated number
  number <- human %>%
    inner_join(llm_n, by = key) %>%
    summarise(measure = "stated number of children",
              statistic = "ICC(A,1)",
              n = n(),
              value = icc(llm_n, human_n),
              pct_agree = 100 * mean(llm_n == human_n),
              human_positive = NA, llm_positive = NA,
              human_mean = mean(human_n), llm_mean = mean(llm_n))

  ## whether the post gives a rationale
  posts <- llm_rationales %>%
    group_by(tid, page, k) %>%
    summarise(llm_rationale = any(!is.na(llm_category)), .groups = "drop") %>%
    inner_join(human, by = key)

  presence <- posts %>%
    summarise(measure = "gives a rationale",
              statistic = "Cohen's kappa",
              n = n(),
              value = kappa(llm_rationale, human_rationale),
              pct_agree = 100 * mean(llm_rationale == human_rationale),
              human_positive = sum(human_rationale), llm_positive = sum(llm_rationale))

  ## rationale category: one cell per post x mapped human category
  llm_categories <- llm_rationales %>%
    inner_join(crosswalk, by = "llm_category") %>%
    filter(!is.na(category)) %>%
    distinct(tid, page, k, category) %>%
    mutate(llm = 1L)

  cells <- posts %>%
    crossing(category = mapped_categories) %>%
    left_join(human_categories, by = c(key, "category")) %>%
    left_join(llm_categories, by = c(key, "category")) %>%
    replace_na(list(human = 0L, llm = 0L))

  score_cells <- function(df, label) {
    df %>%
      summarise(statistic = "Cohen's kappa",
                n = n(),
                value = kappa(llm, human),
                pct_agree = 100 * mean(llm == human),
                human_positive = sum(human), llm_positive = sum(llm),
                .groups = "drop") %>%
      mutate(measure = if ("category" %in% names(.)) paste0(label, ": ", category) else paste0(label, ": pooled"),
             .before = 1) %>%
      select(-any_of("category"))
  }

  both <- cells %>%
    filter(human_rationale, llm_rationale)

  bind_rows(number, presence,
            score_cells(cells, "rationale category, all posts"),
            score_cells(both, "rationale category, both record a rationale"),
            score_cells(cells %>% group_by(category), "rationale category, all posts"),
            score_cells(both %>% group_by(category), "rationale category, both record a rationale")) %>%
    mutate(coder = coder, .before = 1)
}

llm_vs_human <- bind_rows(score_ideals(claude_n, claude_rationales, "first LLM (Claude)"),
                          score_ideals(codex_n, codex_rationales, "second LLM (Codex)")) %>%
  mutate(across(c(value, human_mean, llm_mean), ~ round(.x, 3)),
         pct_agree = round(pct_agree, 1))

write_csv(llm_vs_human, file.path(ideals_dir, "ideals_llm_vs_human_agreement.csv"))
print(llm_vs_human %>% select(coder:llm_positive), n = 40, width = 200)
