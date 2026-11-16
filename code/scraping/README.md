# Nairaland scraping (all R)

Self-contained scripts that collect and stage everything the Nairaland
analysis uses. Run in order, from the repository root. The shipped dataset in
`data/nairaland/` was collected with these scripts on **August 18, 2026**
(the canonical collection).

| Script | Does | Output (data/nairaland/) | Runtime |
|---|---|---|---|
| `1_scrape_census.R` | Every Family-board thread listing: id, title, creator, post/view counts | `raw/family_listings.jsonl` | ~35 min |
| `2_scrape_calibration.R` | OPTIONAL: first-post timestamps of ~75 threads across the ID range, for ID-interpolated thread dates (kept as a comparison; thread years come primarily from observed first posts) | `raw/calibration.jsonl` | ~3 min |
| `3_classify_and_date.R` | Classify every census title into family-life domains; add ID-interpolated dates when calibration exists (no network) | `prep/threads_dated.csv` | ~2 min |
| `4_scrape_threads.R` | Full text of EVERY page of the topic-selected threads (~1,285 threads) | `raw/threads_fulltext.jsonl` | ~1 h |
| `5_build_consensus_coding.R` | Combine the two independent LLM codings of the fertility scripts into the consensus coding (a code is 1 only when both codings assigned it) and the inter-LLM reliability table (no network) | `data/scripts_coded_consensus.csv`, `qualitative_coding/fertility_scripts/scripts_coding_reliability.csv` | seconds |
| `6_build_human_reconciled_ideals.R` | Build the ideals master list from the two human codings of the 832 flagged posts and the three reconciliation sheets (no network) | `data/nairaland_ideals_master.csv`, `qualitative_coding/ideals/*_human_reconciled.csv`, `human_reconciliation_summary.csv` | seconds |
| `7_draw_ideals_recall_sample.R` | Draw the 200-post random sample of posts flagged by neither LLM, for the ideals false-negative check. Already drawn and hand-coded; the script stops rather than overwrite the packet | `qualitative_coding/ideals/recall/ideals_recall_packet.csv`, `ideals_recall_key.csv` | seconds |
| `8_score_human_validation.R` | Score the checks of the LLM coding against the human coding: author vs LLM agreement on the 200-post script holdout, the miss rate in the ideals recall sample, and each LLM against the reconciled human coding of stated ideals and rationales | `qualitative_coding/fertility_scripts/holdout/holdout_agreement.csv`, `qualitative_coding/ideals/recall/ideals_recall_result.csv`, `qualitative_coding/ideals/ideals_llm_vs_human_agreement.csv` | seconds |

Scripts 1 to 4 collect the data. Scripts 5, 6 and 8 are rerun, together with
the exhibits, by `Rscript code/scraping/run_nairaland.R`.

## Qualitative coding

The coding itself (two LLM codings of the fertility scripts, an LLM screen and
two human codings of stated ideals, the reconciliation sheets, and the human
validation checks) lives in `data/nairaland/qualitative_coding/`. The README
there lists every file and what reads it; `CODING_LOG.md` there is the dated
record of every coding decision. The scripts that staged
and assembled earlier coding passes, which the analysis no longer uses, were
removed.

## Session mechanics

Nairaland is served behind Cloudflare, so plain HTTP clients are blocked.
Each scraper uses {chromote} to hold a real Chrome session (the challenge
clears automatically, with no CAPTCHA) and issues lightweight `fetch()` calls
through it; parsing is rvest, pacing ~1 request/second with jitter and 429
backoff; census and thread scrapes checkpoint per page/thread so interrupted
runs resume. All scripts create their output directories.

If the Cloudflare check does not clear in headless Chrome (common), start a
visible Chrome and attach to it:

```
/Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome \
  --remote-debugging-port=9222 --user-data-dir=/tmp/chromote-profile \
  https://www.nairaland.com/family
```

then rerun with `CHROMOTE_PORT=9222`. Keep that window open for the whole run.

## Collection-date discipline

The census APPENDS (that is how checkpointed resume works), so a fresh run
refuses to start if `family_listings.jsonl` already exists. Move the old
frame aside first (e.g. `family_listings_2026-08-18.jsonl`). Rerunning any
scraper collects *today's* Nairaland: counts and page numbers drift as the
forum grows and posts are deleted. Never mix files from different collection
dates in one dataset.

## Data layout (data/nairaland/)

- `raw/`: as-collected material: `family_listings.jsonl` (census),
  `calibration.jsonl`, `threads_fulltext.jsonl`, scrape checkpoint ledgers.
- `prep/`: deterministic transforms: `threads_dated.csv`,
  `threads_analysis.csv`, `posts_complete.csv`.
- `qualitative_coding/`: coding instructions, LLM and human codings,
  reconciliation sheets, validation checks (see its README).

The two analysis files built from the coding are at the top level of `data/`:
`scripts_coded_consensus.csv` and `nairaland_ideals_master.csv`.
