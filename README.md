# Analytical Data Science Programmer Coding Assessment

Solutions for Questions 1 to 3 (R, Pharmaverse) and the bonus Question 4 (Python).

## Repository Structure

```
.
├── README.md
├── question_1_sdtm/
│   └── 01_create_ds_domain.R
├── question_2_adam/
│   └── 01_create_adsl.R
├── question_3_tlg/
│   ├── 01_create_ae_summary_table.R
│   └── 02_create_visualizations.R
└── question_4_GenAI/
    ├── 01_create_Gen.py
    ├── test_script.py
    ├── test_output.txt
    └── adae.csv
```
## Folder Contents

| Folder | File | What it is |
|---|---|---|
| `question_1_sdtm` | `01_create_ds_domain.R` | Creates the DS domain |
| | `01_create_ds_domain.log` | Log from running the script |
| | `ds.xpt` | Final DS dataset |
| `question_2_adam` | `01_create_adsl.R` | Creates the ADSL dataset |
| | `01_create_adsl.log` | Log from running the script |
| | `adsl.xpt` | Final ADSL dataset |
| `question_3_tlg` | `01_create_ae_summary_table.R` | Creates the AE summary table |
| | `01_create_ae_summary_table.log` | Log for the table script |
| | `ae_summary_table.html` | Final summary table |
| | `02_create_visualizations.R` | Creates the two plots |
| | `02_create_visualizations.log` | Log for the plot script |
| | `ae_sev.png` | AE severity by treatment |
| | `ae_freq.png` | Top 10 AEs with 95% CIs |
| `question_4_GenAI` | `question_4.py` | The data agent |
| | `test_question_4.py` | Runs three example questions |
| | `test_output.txt` | Saved results of the test run |
| | `adae.csv` | Input AE data |

## Set-up

R 4.2.0 or above:

```r
install.packages(c("sdtm.oak", "pharmaverseraw", "pharmaversesdtm", "dplyr", "haven", "stringr", "metatools",
                   "admiral", "pharmaverseadam", "tern", "gtsummary", "ggplot2"))
```

## Question 1: SDTM DS domain

- **Folder:** `question_1_sdtm`
- **Script:** `01_create_ds_domain.R`
- **Objective:** Create an SDTM Disposition (DS) domain dataset from raw clinical trial data using the {sdtm.oak}.
- **Input:** `pharmaverseraw::ds_raw`, `pharmaversesdtm::dm` and `study_ct.csv`
- **Output:** DS.xpt with STUDYID, DOMAIN, USUBJID, DSSEQ, DSTERM, DSDECOD, DSCAT,
  VISITNUM, VISIT, DSDTC, DSSTDTC and DSSTDY

## Question 2: ADaM ADSL

- **Folder:** `question_2_adsl`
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

- **Folder:** `question_3_tlg`
- **Script:**
    -  `01_create_ae_summary_table.R`: table of treatment-emergent AEs by treatment arm,
        with a total column, sorted by descending frequency (`{gtsummary}`)
    -  `02_create_visualizations.R`: AE severity by treatment, and the top 10 frequently occurring AEs with
  95% confidence intervals (`{ggplot2}`)   
- **Input:** `pharmaverseadam::adae` and `pharmaverseadam::adsl`
- **Output:** `ae_summary_table.html`, `AE_sev.png`, and `AE_freq.png`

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

