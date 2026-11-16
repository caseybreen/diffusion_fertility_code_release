## Build the reconciled human coding of the 832 machine-flagged ideal posts.
##
## Two coders (CB, LSC) coded the packet blind. Disagreements were then
## reconciled in three steps, all archived in
## data/nairaland/qualitative_coding/ideals/reconciliation/:
##   1. Ideal number / whether an ideal is stated: 109 disagreements resolved by
##      CB on 2026-10-22 (column "resolution - Casey"; "-" = no ideal stated).
##   2. Rationale category: 38 posts where both coders recorded a rationale but
##      chose different categories, discussed to consensus on 2026-10-23 (one or
##      two agreed categories per post).
##   3. Rationale presence: the 111 ideal-stating posts where only one coder
##      recorded a rationale (CB only 11, LSC only 100), reviewed by CB on
##      2026-10-26; 94 kept with agreed categories, 17 judged not explicit.
## Eleven further one-sided posts state no ideal after step 1 and were not
## reviewed; they keep source = cb_only / lsc_only and enter no exhibit.
##
## Inputs (data/nairaland/qualitative_coding/ideals/)
##   human/stated_ideals_blind_packet_cb_coded.csv                 CB, 2026-10-20
##   human/stated_ideals_blind_packet_lsc_coded_2026-10-22.csv     LSC, revised
##   reconciliation/ideals_number_disagreements_resolved_cb_2026-10-22.xlsx
##   reconciliation/rationale_category_reconciled_2026-10-23.csv
##   reconciliation/rationale_presence_reconciled_2026-10-26.csv
## Outputs (data/nairaland/qualitative_coding/ideals/)
##   human_reconciliation_summary.csv     counts behind the paper's reporting
##   data/nairaland_ideals_master.csv     MASTER LIST: one row per packet post with
##                                        every final code; the figures read this

library(tidyverse)
library(readxl)
library(here)

out_dir <- here("data", "nairaland", "qualitative_coding", "ideals")
rec_dir <- file.path(out_dir, "reconciliation")

cb  <- read_csv(file.path(out_dir, "human", "stated_ideals_blind_packet_cb_coded.csv"), show_col_types = FALSE)
lsc <- read_csv(file.path(out_dir, "human", "stated_ideals_blind_packet_lsc_coded_2026-10-22.csv"), show_col_types = FALSE)
num_res <- read_excel(file.path(rec_dir, "ideals_number_disagreements_resolved_cb_2026-10-22.xlsx"))
cat_res <- read_csv(file.path(rec_dir, "rationale_category_reconciled_2026-10-23.csv"), show_col_types = FALSE) %>%
  rename(resolution_1 = resolution, resolution_2 = 13)

stopifnot(nrow(cb) == 832, nrow(lsc) == 832, all(cb$item == lsc$item))

## ---- 1. ideal number -------------------------------------------------------

both <- cb %>%
  transmute(item, tid, page, k, post_year,
            cb_states = str_to_lower(str_trim(states_ideal)) == "y",
            cb_n = ideal_n_recode) %>%
  left_join(lsc %>%
              transmute(item,
                        lsc_n = suppressWarnings(as.numeric(ideal_n_recode)),
                        ## one row (item 377) has a blank states cell but a number
                        lsc_states = if_else(is.na(`states_ideal?`), !is.na(lsc_n),
                                             str_to_upper(str_trim(`states_ideal?`)) == "Y")),
            by = "item") %>%
  left_join(num_res %>% transmute(item, resolution = `resolution - Casey`), by = "item")

ideals <- both %>%
  mutate(
    number_source = case_when(
      !is.na(resolution)                              ~ "cb_resolved",
      cb_states & lsc_states & cb_n == lsc_n          ~ "agree",
      !cb_states & !lsc_states                        ~ "agree_no_ideal",
      TRUE                                            ~ "UNRESOLVED"),
    states_ideal = case_when(
      number_source == "cb_resolved"    ~ resolution != "-",
      number_source == "agree"          ~ TRUE,
      number_source == "agree_no_ideal" ~ FALSE),
    ideal_n = case_when(
      number_source == "cb_resolved" & resolution != "-" ~ as.numeric(resolution),
      number_source == "agree"                           ~ cb_n,
      TRUE                                               ~ NA_real_))

if (any(ideals$number_source == "UNRESOLVED")) {
  print(filter(ideals, number_source == "UNRESOLVED"))
  stop("posts that disagree on the ideal but have no recorded resolution")
}

## ---- 2. rationale categories ---------------------------------------------

norm_cat <- function(x) {
  x <- str_squish(x)
  x[str_detect(x, "^Religious Beliefs")] <- "Religious Beliefs and Divine Will"
  x[x == ""] <- NA
  x
}

cb_cats <- cb %>%
  select(item, `Category 1`, `Category 2`) %>%
  pivot_longer(-item, values_to = "category") %>%
  mutate(category = norm_cat(category)) %>%
  filter(!is.na(category)) %>%
  distinct(item, category) %>%
  mutate(coder = "cb")

lsc_cats <- lsc %>%
  select(item, rationale_category) %>%
  separate_rows(rationale_category, sep = ";") %>%
  mutate(category = norm_cat(rationale_category)) %>%
  filter(!is.na(category)) %>%
  distinct(item, category) %>%
  mutate(coder = "lsc")

sets <- bind_rows(cb_cats, lsc_cats) %>%
  group_by(item, coder) %>%
  summarise(set = list(sort(category)), .groups = "drop") %>%
  pivot_wider(names_from = coder, values_from = set) %>%
  right_join(tibble(item = cb$item), by = "item") %>%
  mutate(cb_any = map_lgl(cb, ~ length(.x) > 0),
         lsc_any = map_lgl(lsc, ~ length(.x) > 0),
         same = map2_lgl(cb, lsc, identical),
         status = case_when(
           !cb_any & !lsc_any ~ "none",
           same               ~ "agree",
           cb_any & lsc_any   ~ "both_differ",
           cb_any             ~ "cb_only",
           TRUE               ~ "lsc_only"))

## every both-coded disagreement must have been discussed, and nothing else
stopifnot(setequal(sets$item[sets$status == "both_differ"], cat_res$item))

resolved <- cat_res %>%
  select(item, resolution_1, resolution_2) %>%
  pivot_longer(-item, values_to = "category") %>%
  mutate(category = norm_cat(category)) %>%
  filter(!is.na(category)) %>%
  distinct(item, category) %>%
  mutate(source = "reconciled")

## step 3: the one-sided posts (only one coder recorded a rationale), restricted
## to posts that state an ideal, reviewed by CB in
## rationale_presence_reconciled_2026-10-26.csv. The agreed categories are in
## resolution_1 and resolution_2, several per cell separated by semicolons; a
## post with both resolution cells blank gives no explicit rationale. The
## unlabelled column next to them holds two entries left from a first pass
## (2026-10-25, items 142 and 264) and is ignored; the resolution columns govern.
presence_file <- file.path(rec_dir, "rationale_presence_reconciled_2026-10-26.csv")
presence <- read_csv(presence_file, show_col_types = FALSE, col_types = cols(.default = "c")) %>%
  mutate(item = as.numeric(item))

one_sided <- sets$item[sets$status %in% c("cb_only", "lsc_only")]
stopifnot(nrow(presence) == 111, !anyDuplicated(presence$item),
          all(presence$item %in% one_sided))

presence_resolved <- presence %>%
  select(item, resolution_1, resolution_2) %>%
  pivot_longer(-item, values_to = "category") %>%
  separate_rows(category, sep = ";") %>%
  mutate(category = norm_cat(category)) %>%
  filter(!is.na(category)) %>%
  distinct(item, category) %>%
  mutate(source = "reconciled_presence")

settled <- presence$item  # NULL until the file exists

rationales <- bind_rows(
  sets %>% filter(status == "agree") %>% select(item, category = cb) %>% unnest(category) %>% mutate(source = "agree"),
  resolved,
  presence_resolved,
  sets %>% filter(status == "cb_only", !item %in% settled) %>% select(item, category = cb) %>% unnest(category) %>% mutate(source = "cb_only"),
  sets %>% filter(status == "lsc_only", !item %in% settled) %>% select(item, category = lsc) %>% unnest(category) %>% mutate(source = "lsc_only")
) %>%
  left_join(ideals %>% select(item, tid, page, k, post_year, states_ideal, ideal_n), by = "item") %>%
  select(item, tid, page, k, post_year, states_ideal, ideal_n, category, source) %>%
  arrange(item, category)

seven <- c("Economic Costs and Investment in Children",
           "Parenting Burden, Career Tradeoffs",
           "Population and Societal Wellbeing",
           "Relational and Support Benefits of Children",
           "Modernity and Western or Elite Family Norms",
           "Pregnancy and Childbirth Concerns",
           "Religious Beliefs and Divine Will")
stopifnot(all(rationales$category %in% seven))

## ---- 3. summary ------------------------------------------------------------

summary_tbl <- bind_rows(
  tibble(block = "ideal number", quantity = "posts in packet", n = nrow(ideals)),
  count(ideals, number_source, name = "n") %>% transmute(block = "ideal number", quantity = number_source, n),
  tibble(block = "ideal number", quantity = "states an ideal after reconciliation", n = sum(ideals$states_ideal)),
  tibble(block = "ideal number", quantity = "mean ideal after reconciliation", n = round(mean(ideals$ideal_n, na.rm = TRUE), 3)),
  count(sets, status, name = "n") %>% transmute(block = "rationale presence", quantity = status, n),
  tibble(block = "rationale presence", quantity = "posts with a rationale both coders recorded (agree + reconciled)",
         n = sum(sets$status %in% c("agree", "both_differ"))),
  tibble(block = "rationale presence", quantity = "posts with a rationale from either coder",
         n = sum(sets$status != "none")),
  count(rationales, source, name = "n") %>% transmute(block = "rationale rows", quantity = source, n)
)

## ---- 4. master list: one row per packet post, every final code ----------

final_sources <- c("agree", "reconciled", "reconciled_presence")
final_cats <- rationales %>%
  filter(source %in% final_sources) %>%
  group_by(item) %>%
  summarise(rationale_source = first(source),
            n_categories = n(),
            category_1 = category[1],
            category_2 = if (n() >= 2) category[2] else NA_character_,
            category_3 = if (n() >= 3) category[3] else NA_character_,
            category_4 = if (n() >= 4) category[4] else NA_character_,
            .groups = "drop")
stopifnot(max(final_cats$n_categories) <= 4)

master <- cb %>%
  select(item, tid, page, k, post_year, title, text) %>%
  left_join(ideals %>% select(item, states_ideal, ideal_n, number_source,
                              cb_states, cb_n, lsc_states, lsc_n), by = "item") %>%
  left_join(final_cats, by = "item") %>%
  left_join(sets %>% select(item, rationale_agreement = status), by = "item") %>%
  mutate(ideal_group = case_when(!states_ideal ~ NA_character_,
                                 ideal_n <= 3 ~ "Low ideal (0-3)",
                                 ideal_n >= 5 ~ "High ideal (5+)",
                                 TRUE ~ "Middle (between 3 and 5)"),
         gives_rationale = !is.na(category_1),
         rationale_source = case_when(gives_rationale ~ rationale_source,
                                      rationale_agreement == "none" ~ "neither coder",
                                      !states_ideal ~ "no ideal stated (not reviewed)",
                                      TRUE ~ "reviewed: no explicit rationale"),
         n_categories = replace_na(n_categories, 0L)) %>%
  select(item, tid, page, k, post_year, title, states_ideal, ideal_n, ideal_group,
         gives_rationale, n_categories, category_1, category_2, category_3, category_4,
         number_source, rationale_agreement, rationale_source,
         cb_states, cb_n, lsc_states, lsc_n, text)

stopifnot(nrow(master) == 832, !anyDuplicated(master$item))
## a post can only carry a final rationale if it states an ideal
stopifnot(!any(master$gives_rationale & !master$states_ideal))

## master file lives at the top level of data/
write_csv(master, here("data", "nairaland_ideals_master.csv"))

summary_tbl <- bind_rows(
  summary_tbl,
  tibble(block = "master", quantity = "posts stating an ideal", n = sum(master$states_ideal)),
  tibble(block = "master", quantity = "posts giving an explicit rationale (final)", n = sum(master$gives_rationale)),
  count(master %>% filter(gives_rationale), ideal_group, name = "n") %>%
    transmute(block = "master", quantity = paste("explicit rationale,", ideal_group), n)
)

write_csv(summary_tbl, file.path(out_dir, "human_reconciliation_summary.csv"))

print(summary_tbl, n = Inf)
print(rationales %>% filter(source %in% final_sources) %>% count(category, sort = TRUE))
