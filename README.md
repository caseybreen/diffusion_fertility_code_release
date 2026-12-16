## Digital Diffusion: Mobile Internet and the Spread of Cultural Scripts about Family Life

[![Generic badge](https://img.shields.io/badge/R-4.5.1-orange.svg)](https://cran.r-project.org/bin/macosx/)
[![Generic badge](https://img.shields.io/badge/License-GPL--3-green.svg)](https://www.gnu.org/licenses/gpl-3.0.en.html)

This repository contains code and materials to replicate the paper "Digital Diffusion: Mobile Internet and the Spread of
Cultural Scripts about Family Life."

**Abstract**: 
Global cultural diffusion theories have long emphasized how institutional actors such as 
intergovernmental organizations, international non-governmental organizations, and state 
agencies spread cultural scripts. We theorize that mobile internet constitutes a qualitatively
distinct pathway for the diffusion of these scripts, shifting exposure from institutionally
mediated and episodic to more individualized, continuous, and algorithmically curated. This
reconfiguration changes both which cultural models individuals encounter and the frequency
with which individuals are exposed to them. Using the staggered rollout of mobile internet
across Nigeria as an empirical case, we find that expanding coverage reduces fertility, 
corresponding to a 9\% relative decline in the annual probability of birth, consistent with
shifts in contraceptive use, ideal family size, and women’s autonomy in financial and
healthcare decision-making. These findings suggest that digital infrastructure does not 
simply extend existing diffusion processes but can reshape them, with measurable consequences
for family life.

### Replication Package

------------

This repository includes code to replicate the figures and tables in the paper. To replicate, follow
the steps outlined below: 

1. Clone this repository.
2. Download the `data.zip` file from the OSF repository [forthcoming], move it to the root level of this repository (alongside the `code/` folder), and unzip it to create a `data/` folder.
3. Download the DHS and IPUMS-DHS files listed under Data and place them in `data/`. These files cannot be redistributed.
4. Open `diffusion_fertility_code_release.Rproj` and run `code/00_run_all.Rmd`, which runs all code (about three minutes). Scripts can also be run individually in numbered order.

Required R packages are installed and loaded by `code/helpers.R` using `pacman`.

### Data 

------------

The `data/` folder holds the following input files.

| File | Contents | Source | In `data.zip` |
|---|---|---|---|
| `NGBR7BFL.DTA` | 2018 Nigeria DHS, births recode (Stata) | [The DHS Program](https://dhsprogram.com/data/), registration required | No |
| `NGIR7BFL.DTA` | 2018 Nigeria DHS, individual (women's) recode (Stata) | [The DHS Program](https://dhsprogram.com/data/), registration required | No |
| `idhs_00002.csv` | IPUMS-DHS extract of women in the Nigeria samples (1990 to 2018) | [IPUMS-DHS](https://www.idhsdata.org/), registration required | No |
| `coverage_indicators_allyears.csv` | Share of each DHS cluster buffer covered by 2G and 3G+ service, by year | Authors' calculations from GSMA coverage maps | Yes |
| `ng_adm0_coverage.csv`, `ng_adm2_coverage.csv` | National and admin-2 3G+ coverage shares, by year | Authors' calculations from GSMA coverage maps | Yes |
| `xwalk_ng.csv` | Crosswalk from DHS clusters to GADM admin-1 and admin-2 units | Authors' calculations | Yes |
| `time_variant_covariates_ng.csv` | Cluster-year covariates (nightlights, GDP, temperature, rainfall, road density, conflict events, forest cover) | Authors' calculations from the sources cited in the paper | Yes |
| `google_trends.csv` | Google Trends query results for Nigeria, pulled November 16, 2026 | Google Trends, via `gtrendsR` | Yes |
| `nairaland/raw/` | Nairaland Family-board thread listings and the full text of fertility-related threads, collected August 18, 2026 | Collected with `code/scraping/` | Yes |
| `nairaland/prep/threads_dated.csv` | Thread listings classified into family-life domains | Built by `code/scraping/3_classify_and_date.R` | Yes |
| `nairaland/qualitative_coding/` | Coding instructions, LLM and human codings, reconciliation sheets, and validation checks (see the README in that folder) | Authors | Yes |

The IPUMS-DHS extract contains the following variables: `SAMPLE`, `SAMPLESTR`, `COUNTRY`, `YEAR`, `IDHSPID`, `IDHSHID`,
`DHSID`, `IDHSPSU`, `IDHSSTRATA`, `CASEID`, `HHID`, `PSU`, `STRATA`, `DOMAIN`, `HHNUM`, `CLUSTERNO`, `LINENO`, `PERWEIGHT`,
`POPWT`, `AWFACTT`, `AWFACTU`, `AWFACTR`, `AWFACTE`, `AWFACTW`, `DVWEIGHT`, `URBAN`, `GEO_NG2003_2021`, `GEOALT_NG2008_2021`,
`AGE`, `AGE5YEAR`, `RESIDENT`, `RELIGION`, `MARSTAT`, `CHEB`, `CURRWORK`, `WEALTHQ`, `WEALTHS`, `EDUCLVL`, `EDYRTOTAL`, `IDEALKID`.

The code writes the following files to `data/`:

- `birth_panel.csv`: woman-year analysis panel (script `01`)
- `nairaland/prep/threads_analysis.csv`, `posts_complete.csv`: Nairaland analysis corpus (script `10`)
- `scripts_coded_consensus.csv`: consensus coding of fertility scripts (`scraping/run_nairaland.R`)
- `nairaland_ideals_master.csv`: reconciled human coding of stated ideal family size and rationales (`scraping/run_nairaland.R`)

### Data availability

------------

The Nigeria Demographic and Health Surveys (DHS) data are available from the DHS Program at https://dhsprogram.com, subject to registration and approval of a research request: Nigeria Demographic and Health Surveys, https://dhsprogram.com/Countries/Country-Main.cfm?ctry_id=30.

Mobile network coverage data for Nigeria were obtained from the GSMA Mobile for Development Foundation, Inc. (GSMA Connectivity Maps) under a License and Confidentiality Agreement. Under the terms of this agreement the data are confidential and cannot be shared by the authors. Researchers may request access directly from the GSMA Mobile for Development Foundation.

Mobile coverage data were also drawn from the Collins Bartholomew Mobile Coverage Explorer, a proprietary dataset compiled by Collins Bartholomew Ltd from GSMA operator submissions and licensed to the University of Oxford through the Bodleian Libraries. Licence terms restrict use to members of the licensing institution and prohibit redistribution. The data can be purchased from Collins Bartholomew Ltd or accessed through institutions that hold a licence.

### Code 

------------

`00_run_all.Rmd` runs everything below in order.

Main analysis:

- `01_generate_analysis_file.Rmd`: Construct the individual-level panel dataset by merging DHS birth and women's recodes with 3G coverage data, cluster-to-admin2 crosswalks, and time-varying covariates.
- `02_mobile_coverage_plots.Rmd`: Plot the expansion of 3G coverage in Nigeria (2010 to 2018), internet use and mobile phone ownership by coverage level, and the cluster-level change in coverage against the change in GDP.
- `03_tfr_unadjusted.Rmd`: Estimate total fertility rates stratified by 3G coverage and mobile phone ownership using DHS rate calculations with jackknife standard errors.
- `04_twfe_analysis.Rmd`: Fit two-way fixed effects (TWFE) models estimating the effect of 3G expansion on birth probability, estimate heterogeneous effects, and run a Sun and Abraham event study.
- `05_mechanisms.Rmd`: Investigate mechanisms including age at first sex, age at first cohabitation, ideal family size, employment, contraceptive use and knowledge, and women's empowerment.
- `06_infant_mortality.Rmd`: Estimate the effect of 3G coverage on infant mortality.
- `07_google_trends.Rmd`: Plot Google search trends for contraception and family size terms in Nigeria. Google Trends returns a slightly different sample on every query, so the script reads the saved results in `data/google_trends.csv` and queries Google only if that file is missing.
- `08_ideal_family_size_2013_2018.Rmd`: Analyze shifts in women's ideal number of children between the 2013 and 2018 DHS surveys using IPUMS-DHS data.
- `09_robustness_sample_restrictions.Rmd`: Re-estimate the main TWFE specification without the sample restrictions.

Nairaland analysis (a census of the Family board of nairaland.com, Nigeria's largest online forum):

- `10_nairaland_data_prep.Rmd`: Build the post corpus and assign thread years from observed first posts.
- `11_nairaland_threads_views_plot.Rmd`: Plot cumulative fertility-related threads and views, 2005 to 2018 (not in the paper).
- `scraping/run_nairaland.R`: Build the two Nairaland analysis files from the qualitative coding (`scraping/5_build_consensus_coding.R`, `scraping/6_build_human_reconciled_ideals.R`), score the human validation checks (`scraping/8_score_human_validation.R`), and run scripts 12 and 13.
- `12_nairaland_ideals_plot.Rmd`: Plot stated ideal family size in posts (2010 to 2018) against the 2018 DHS distribution, and the rationales given for low and high ideals.
- `13_nairaland_tables.Rmd`: Create the Nairaland tables: posts endorsing and opposing each fertility script, reliability of the script coding, thread-selection keywords, and developmental idealism quotes.

The scripts that collected the Nairaland data are in `code/scraping/` and documented in the README there. They do not need
to be rerun. Rerunning them collects the forum as it stands today, not the August 18, 2026 collection used in the paper.
Superseded scripts are kept in `code/archive/`.

### Figures and tables

------------

All output is written to `figures/`.

| Exhibit | Script | Output file |
|---|---|---|
| Figure 1 | `02` | `fig1_expansion_3g_plot.png` |
| Figure 2 | Conceptual diagram, no code | |
| Figure 3 | `03` | `fig3_nigeria_tfr_plot.png` |
| Figure 4 | `04` | `fig4_effect_plot.png` |
| Figure 5 | `04` | `fig5_effect_heterogeneity_combined.png` |
| Figure 6 | `05` | `fig6_misc_mechanism_plot.png` |
| Figure 7 | `05` | `fig7_contraception_figure.png` |
| Figure 8 | `05` | `fig8_empower_plot.png` |
| Figure 9 | `12` | `fig9_nairaland_rationales_plot.png` |
| Table 1 | `13` | `nairaland_scripts_table.tex` |
| Figure A1 | Drawn from the GSMA coverage maps, which are not part of this package | `appendix_expansion_plot.png` |
| Figure A2 | Illustration, no code | |
| Figure A3 | `04` | `appendix_event_study.png` |
| Figure A4 | `06` | `appendix_effect_infant_mortality.png` |
| Figure A5 | `archive/20_nairaland_workflow_figure.Rmd` (not run by `00_run_all.Rmd`) | `nairaland_workflow.tex` |
| Figure A6 | Screenshot, no code | |
| Figure A7 | `07` | `appendix_google_trends_plot.png` |
| Figure A8 | `08` | `appendix_ideal_family_size_plot.png` |
| Figure A9 | `09` | `appendix_effect_plot_no_sample_restrictions.png` |
| Figure A10 | `02` | `appendix_3g_individual_use.png` |
| Figure A11 | `02` | `appendix_coverage_gdp_change.png` |
| Table A1 | `13` | `nairaland_keywords_table.tex` |
| Tables A2 to A4 | Written by hand from the coding instructions in `data/nairaland/qualitative_coding/` | `nairaland_codebooks.tex` |
| Table A5 | `13` | `nairaland_di_quotes_table.tex` |
| Table A6 | `05` | `mechanism_table.tex` |
| Table A7 | `04` | `main_result.tex` |

### Authors

- [Casey Breen](https://caseybreen.com)
- [Till Koebe](https://scholar.google.com/citations?user=uMxfnUUAAAAJ&hl=de)
- [Ridhi Kashyap](https://www.sociology.ox.ac.uk/people/ridhi-kashyap)

## Replication

All analyses and computations were carried out on a 2024 MacBook Pro with an Apple M4 Pro chip, 48GB memory, and the macOS 27.2 operating system.

All analyses were conducted using R version 4.5.1 and the package versions recorded in the session info at the bottom of the README. 

## License

The code in this repository is released under the GNU General Public License v3.0 (see `LICENSE`).

## Acknowledgements 

For helpful discussions and feedback, we thank Leigh Senderowicz, Aashish Gupta, Michelle Niemann,
Michelle Poulin, and audiences at the Max Planck Institute for Demographic Research (MPIDR)
and Population Association of America session. We thank Xinyi Zhao and Jiaxuan Li for research assistance.
We acknowledge financial support from the Bill and Melinda Gates Foundation (INV-045370), the Leverhulme 
Trust for the Leverhulme Centre for Demographic Science (RC-2018-003) and Leverhulme Prize,
and infrastructure grants from the Eunice Kennedy Shriver National Institute of Child Health and
Human Development (P2CHD042849) and the National Institute on Aging (NIA) (P30AG066614).

## Session info:

```
sessionInfo()

R version 4.5.1 (2025-06-13)
Platform: aarch64-apple-darwin20
Running under: macOS 27.2.1

Matrix products: default
BLAS:   /Library/Frameworks/R.framework/Versions/4.5-arm64/Resources/lib/libRblas.0.dylib 
LAPACK: /Library/Frameworks/R.framework/Versions/4.5-arm64/Resources/lib/libRlapack.dylib;  LAPACK version 3.12.1

locale:
[1] en_US/en_US/en_US/C/en_US/en_US

time zone: America/Chicago
tzcode source: internal

attached base packages:
[1] grid      splines   stats     graphics  grDevices utils     datasets 
[8] methods   base     

other attached packages:
 [1] readxl_1.4.5        glue_1.8.1          tictoc_1.2.1       
 [4] knitr_1.50          jsonlite_2.0.0      zoo_1.8-14         
 [7] gtrendsR_1.5.2.9000 survey_4.4-8        survival_3.8-3     
[10] Matrix_1.7-3        ggsci_3.2.0         DHS.rates_0.9.2    
[13] cowplot_1.2.0       ggrepel_0.9.7       modelsummary_2.5.0 
[16] haven_2.5.5         janitor_2.2.1       fixest_0.13.2      
[19] lubridate_1.9.5     forcats_1.0.0       stringr_1.6.0      
[22] dplyr_1.2.1         purrr_1.2.2         readr_2.2.0        
[25] tidyr_1.3.2         tibble_3.3.1        ggplot2_4.0.3      
[28] tidyverse_2.0.0     pacman_0.5.1        here_1.0.1         

loaded via a namespace (and not attached):
 [1] DBI_1.2.3           sandwich_3.1-1      rlang_1.2.0        
 [4] magrittr_2.0.5      dreamerr_1.5.0      snakecase_0.11.1   
 [7] compiler_4.5.1      mgcv_1.9-3          systemfonts_1.3.1  
[10] vctrs_0.7.3         pkgconfig_2.0.3     crayon_1.5.3       
[13] fastmap_1.2.0       backports_1.5.1     labeling_0.4.3     
[16] utf8_1.2.6          tzdb_0.5.0          ragg_1.5.0         
[19] bit_4.6.0           xfun_0.53           litedown_0.7       
[22] tinytable_0.13.0    stringmagic_1.2.0   reshape_0.8.10     
[25] broom_1.0.9         parallel_4.5.1      R6_2.6.1           
[28] tables_0.9.31       stringi_1.8.7       RColorBrewer_1.1-3 
[31] parallelly_1.45.1   cellranger_1.1.0    numDeriv_2016.8-1.1
[34] estimability_1.5.1  Rcpp_1.1.1-1.1      future.apply_1.20.0
[37] parameters_0.28.1   timechange_0.4.0    tidyselect_1.2.1   
[40] codetools_0.2-20    listenv_0.9.1       lattice_0.22-7     
[43] plyr_1.8.9          withr_3.0.2         bayestestR_0.17.0  
[46] S7_0.2.2            coda_0.19-4.1       evaluate_1.0.5     
[49] future_1.67.0       pillar_1.11.1       checkmate_2.3.4    
[52] insight_1.4.2       generics_0.1.4      vroom_1.7.1        
[55] rprojroot_2.1.1     hms_1.1.4           scales_1.4.0       
[58] globals_0.18.0      xtable_1.8-4        emmeans_2.0.1      
[61] tools_4.5.1         data.table_1.18.4   mvtnorm_1.3-3      
[64] mitools_2.4         datawizard_1.2.0    nlme_3.1-168       
[67] performance_0.15.1  Formula_1.2-5       cli_3.6.6          
[70] textshaping_1.0.3   fansi_1.0.6         gtable_0.3.6       
[73] digest_0.6.37       farver_2.1.2        htmltools_0.5.8.1  
[76] lifecycle_1.0.5     bit64_4.8.2
```
