## 5_build_consensus_coding.R
##
## Build the consensus fertility-script coding from two independent LLM codings
## of the same 16,282 posts under the same frozen codebook:
##
##   scripts_coded_claude.csv  Claude pass (endorsement + opposition)
##   scripts_coded_codex.csv   Codex pass (independent recode)
##   data/scripts_coded_consensus.csv  a post is 1 on a dimension only if BOTH
##                                codings scored it 1
##
## Consensus coding is high precision and low recall by construction: it
## discards every post the two coders disagreed about, so its counts are a
## lower bound on prevalence, not a point estimate. Disagreement rates differ
## by dimension (see the reliability table written at the end), so the
## discarded share differs by dimension too.
##
## Everything lives in data/nairaland/qualitative_coding/fertility_scripts/:
## the two codings in llm/ (the October 2026 recode: both coders worked from
## instructions/AGENT_INSTRUCTIONS.md and the 106 author-coded examples in
## instructions/training_examples_coded.csv), and the reliability table this
## script writes next to them. The consensus file is written to the top level
## of data/.

library(here)
library(tidyverse)

out_dir <- here("data", "nairaland", "qualitative_coding", "fertility_scripts")
llm_dir <- file.path(out_dir, "llm")
dims <- c("endorses_planning", "endorses_modern", "endorses_autonomy",
          "opposes_planning", "opposes_modern", "denies_autonomy")

claude <- read_csv(file.path(llm_dir, "scripts_coded_claude.csv"),
                   show_col_types = FALSE)
codex <- read_csv(file.path(llm_dir, "scripts_coded_codex.csv"),
                  show_col_types = FALSE)

stopifnot(all(dims %in% names(claude)), all(dims %in% names(codex)))

## both codings must cover exactly the same posts, one row each
key <- function(d) paste(d$tid, d$page, d$k)
stopifnot(!any(duplicated(key(claude))), !any(duplicated(key(codex))),
          setequal(key(claude), key(codex)))

j <- claude %>%
  select(tid, page, k, all_of(dims)) %>%
  inner_join(codex %>% select(tid, page, k, all_of(dims)),
             by = c("tid", "page", "k"), suffix = c("_cl", "_cx"))
stopifnot(nrow(j) == nrow(claude))

## ---- consensus: 1 only where both coders said 1 ----
consensus <- j %>%
  transmute(tid, page, k,
            !!!set_names(
              map(dims, ~expr(.data[[!!paste0(.x, "_cl")]] *
                                .data[[!!paste0(.x, "_cx")]])),
              dims))
stopifnot(nrow(consensus) == nrow(claude), !anyNA(consensus))
stopifnot(all(map_lgl(dims, ~all(consensus[[.x]] %in% c(0, 1)))))

## master file lives at the top level of data/
write_csv(consensus, here("data", "scripts_coded_consensus.csv"))

## ---- reliability of the two codings, which is what the consensus discards ----
kappa <- function(a, b) {
  po <- mean(a == b)
  pe <- mean(a) * mean(b) + (1 - mean(a)) * (1 - mean(b))
  (po - pe) / (1 - pe)
}

rel <- map_dfr(dims, function(d) {
  a <- j[[paste0(d, "_cl")]]; b <- j[[paste0(d, "_cx")]]
  tibble(dimension = d,
         n_claude = sum(a), n_codex = sum(b),
         n_consensus = sum(a & b),
         n_either = sum(a | b),
         pct_agree = 100 * mean(a == b),
         kappa = kappa(a, b),
         jaccard = sum(a & b) / sum(a | b),
         ## share of flagged posts the consensus rule throws away
         pct_discarded = 100 * (1 - sum(a & b) / sum(a | b)))
})
write_csv(rel, file.path(out_dir, "scripts_coding_reliability.csv"))

cat(sprintf("consensus coding: %d posts\n", nrow(consensus)))
print(as.data.frame(rel %>% mutate(across(where(is.numeric), ~round(.x, 3)))))
