#Program name    : 01_create_ae_summary_table.R
#Project         : Roche Code Assessment
#Written by      : Grace Huang
#Date of Creation: 2026/12/22
#Description     : To create ae_summary_table summary table
#Library Used    : pharmaverseadam, tern, dplyr, gtsummary
#Input file      : pharmaverseraw::ds_raw, pharmaversesdtm::dm
#Output file     : ae_summary_table.html


#Read all necessary packages

library(pharmaverseadam)
library(tern)
library(dplyr)
library(gtsummary)

#Load all the datasets
adsl <- pharmaverseadam::adsl
adae <- pharmaverseadam::adae

# 1. Pre-processing --------------------------------------------
adsl_saf <- adsl |>
  filter(SAFFL == "Y", !is.na(TRT01A))     # filter safty population

# 2. Keep only treatment-emergent AEs from those subjects
adae_saf <- adae |>
  filter(TRTEMFL == "Y", USUBJID %in% adsl_saf$USUBJID)

adae_saf <- adae_saf %>%
  var_relabel(# modify the label to match with the header of COL1 in the sample output
    AEBODSYS = "Primary System Organ Class",
    AEDECOD = "Reported Term for the Adverse Event"
  )

tbl <- adae_saf |>
  tbl_hierarchical(
    variables = c(AESOC, AEDECOD),
    by = TRT01A,
    id = USUBJID,
    denominator = adsl_saf,
    overall_row = TRUE,
    label = "..ard_hierarchical_overall.." ~ "Treatment Emergent AEs"
  )|> # Total column, placed after the arms
  add_overall(last = TRUE) |> # First sort by alphabetical order of SOC and within each SOC sort by descending frequency of the Total column
  sort_hierarchical(
    sort = list(AESOC = "alphanumeric", AEDECOD = "descending")) 

#Generate the html output
ard <- gtsummary::gather_ard(tbl)
tbl |> gtsummary::as_gt() |> gt::gtsave("ae_summary_table.html")
