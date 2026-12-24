# Analytical Data Science Programmer Coding Assessment

Solutions for Questions 1 to 3 (R, Pharmaverse) and the bonus Question 4 (Python).

## Repository structure

```
.
├── README.md
├── question_1_sdtm/
│   └── 01_create_ds_domain.R
├── question_2_adam/
│   └── create_adsl.R
├── question_3_tlg/
│   ├── 01_create_ae_summary_table.R
│   └── 02_create_visualizations.R
└── question_4/
    ├── question_4.py
    ├── test_question_4.py
    └── adae.csv
```

Each R folder also holds its outputs and log files.

## Set-up

R 4.2.0 or above:

```r
install.packages(c("sdtm.oak", "pharmaverseraw", "pharmaversesdtm", "dplyr", "haven", "stringr", "metatools",
                   "admiral", "pharmaverseadam", "tern", "gtsummary", "ggplot2"))
```

## Question 1: SDTM DS domain

- **Script:** `01_create_ds_domain.R`
- **Objective:** Create an SDTM Disposition (DS) domain dataset from raw clinical trial data using the {sdtm.oak}.
- **Input:** `pharmaverseraw::ds_raw`, `pharmaversesdtm::dm` and `study_ct.csv`
- **Output:** DS.xpt with STUDYID, DOMAIN, USUBJID, DSSEQ, DSTERM, DSDECOD, DSCAT,
  VISITNUM, VISIT, DSDTC, DSSTDTC and DSSTDY

## Question 2: ADaM ADSL

- **Script:** `02_create_adsl.R`
- **Objective:** Create an ADSL (Subject Level) dataset using SDTM source data, the {admiral} family of packages, and tidyverse tools.
- **Input:** DM, VS, EX, DS and AE from `{pharmaversesdtm}`
- **Output:** ADSL.xpt with AGEGR9, AGEGR9N, TRTSDTM, TRTSTMF, ITTFL, LASTAVLDT

| Variable | Rule |
|---|---|
| AGEGR9, AGEGR9N | Age groups <18, 18 - 50, >50 (1, 2, 3) |
| TRTSDTM, TRTSTMF | Treatment start date-time (using the first exposure record for each participant and imputing missing hours and minutes but not seconds); no flag if only seconds are missing |
| ITTFL | "Y" if ARM is populated, otherwise "N" |
| LSTAVLDT | Last known alive date using any vital signs visit date, any adverse event start date, any disposition record and any exposure record. |


## Question 3: Adverse Events Reporting

- **Input:** `pharmaverseadam::adae` and `pharmaverseadam::adsl`
- `01_create_ae_summary_table.R`: table of treatment-emergent AEs by treatment arm,
  with a total column, sorted by descending frequency (`{gtsummary}`)
- `02_create_visualizations.R`: AE severity by treatment, and the top 10 frequently occurring AEs with
  95% confidence intervals (`{ggplot2}`)
- **Output:** `ae_summary_table.html`, `AE_serv.png`, and `AE_freq.png`

## Question 4: GenAI Clinical Data Assistant

Translates a plain-English question into a pandas filter on the AE data.

1. **Prompt:** column descriptions and the question are prepared for the LLM.
2. **Parse:** the answer is structured as `target_column` and `filter_value`.
3. **Execute:** pandas returns the unique subject count and IDs.

```bash
cd question_4
python -m pip install pandas langchain-openai pydantic
python test_question_4.py
```

Set `OPENAI_API_KEY` to use OpenAI. Without it, the script runs in mock mode,
which uses simple keyword rules in place of the LLM.

