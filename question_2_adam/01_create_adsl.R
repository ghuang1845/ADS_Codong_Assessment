#Program name    : 01_create_adsl.R
#Project         : Roche Code Assessment
#Written by      : Grace Huang
#Date of Creation: 2026/12/22
#Description     : To create ADSL dataset
#Library Used    : metatools, pharmaversesdtm, admiral,dplyr, haven
#Input file      : pharmaversesdtm::dm, pharmaversesdtm::ds, pharmaversesdtm::ex, pharmaversesdtm::ae
#                  pharmaversesdtm::vs, pharmaversesdtm::suppdm
#Output file     : adsl.xpt



#Read all necessary packages

library(metatools)
library(pharmaversesdtm)
library(admiral)
library(dplyr)
library(haven)

# Read in input SDTM data
dm <- pharmaversesdtm::dm
ds <- pharmaversesdtm::ds
ex <- pharmaversesdtm::ex
ae <- pharmaversesdtm::ae
vs <- pharmaversesdtm::vs
suppdm <- pharmaversesdtm::suppdm

# When SAS datasets are imported into R using haven::read_sas(), missing
# character values from SAS appear as "" characters in R, instead of appearing
# as NA values. Further details can be obtained via the following link:
# https://pharmaverse.github.io/admiral/articles/admiral.html#handling-of-missing-values
dm <- convert_blanks_to_na(dm)
ds <- convert_blanks_to_na(ds)
ex <- convert_blanks_to_na(ex)
ae <- convert_blanks_to_na(ae)
vs <- convert_blanks_to_na(vs)
suppdm <- convert_blanks_to_na(suppdm)

# Combine Parent and Supp 
dm_suppdm <- combine_supp(dm, suppdm)


adsl <- dm %>%
  select(-DOMAIN)
adsl <- dm %>%
  mutate(TRT01P = ARM, TRT01A = ACTARM)

# Create lookup tables for AGEGR9, AGEGR9N
agegr9_lookup <- exprs(
  ~condition,            ~AGEGR9,   ~AGEGR9N,
  is.na(AGE),            "Missing",        NA_real_,
  AGE < 18,              "<18",            1,
  between(AGE, 18, 50),  "18-50",          2,
  AGE > 50,              ">50",            3
)

adsl <- adsl %>%
  derive_vars_cat(
    definition = agegr9_lookup
  ) 

# Impute start time of exposure to first and last respectively,
#convert to EXSTDTC/EXENDTC to numeric date and impute time
ex_ext <- ex %>%
  derive_vars_dtm(
    dtc = EXSTDTC,
    new_vars_prefix = "EXST",
    highest_imputation = "h",        
    time_imputation = "first"
  )%>% 
  derive_vars_dtm(
    dtc = EXENDTC,
    new_vars_prefix = "EXEN",
    time_imputation = "last"
  )%>%
  # only seconds missing: leave the flag blank
  mutate(EXSTTMF = if_else(EXSTTMF == "S", NA_character_, EXSTTMF))%>%
  mutate(EXENTMF = if_else(EXENTMF == "S", NA_character_, EXENTMF))


adsl <- adsl %>%# Treatment Start Datetime
  derive_vars_merged(
    dataset_add = ex_ext,
    filter_add = (EXDOSE > 0 |
                    (EXDOSE == 0 &
                       str_detect(EXTRT, "PLACEBO"))) & !is.na(EXSTDTM),
    new_vars = exprs(TRTSDTM = EXSTDTM, TRTSTMF = EXSTTMF),
    order = exprs(EXSTDTM, EXSEQ),
    mode = "first",
    by_vars = exprs(STUDYID, USUBJID)
  )%>% ## Treatment End Datetime. This is for deriving LSTAVLDT later on.
  derive_vars_merged(
    dataset_add = ex_ext,
    filter_add = (EXDOSE > 0 |
                    (EXDOSE == 0 &
                       str_detect(EXTRT, "PLACEBO"))) & !is.na(EXENDTM),
    new_vars = exprs(TRTEDTM = EXENDTM, TRTETMF = EXENTMF),
    order = exprs(EXENDTM, EXSEQ),
    mode = "last",
    by_vars = exprs(STUDYID, USUBJID)
  )

#convert TRTEDTM to date variable for deriving LSTAVLDT
adsl <- adsl %>%
  derive_vars_dtm_to_dt(source_vars = exprs( TRTEDTM))

#derive ITTFL, set to N if DM.ARM is missing or equal to "Screen Failure", else set to Y
adsl <- adsl %>%
  derive_var_merged_exist_flag(
    dataset_add = dm,
    by_vars = exprs(STUDYID, USUBJID),
    new_var = ITTFL,
    false_value = "N",
    missing_value = "N",
    condition = (!is.na(ARM) & !ARM %in% c("", "Screen Failure"))
  )

#derive LSTAVLDT

#Set to max of (Vitals complete, AE onset complete, disposition complete, treatment complete).
adsl <- adsl %>% 
  # last complete onset date of AEs (datepart of Start Date/Time of Adverse Event [AE.AESTDTC]).
  derive_vars_extreme_event(
    by_vars = exprs(STUDYID, USUBJID),
    events = list(
      event(
        dataset_name = "ae",
        order = exprs(AESTDTC, AESEQ),
        condition = !is.na(AESTDTC),
        set_values_to = exprs(
          LSTALVDT = convert_dtc_to_dt(AESTDTC,highest_imputation = "M"),
          LALVSEQ = AESEQ,
          LALVDOM = "AE",
          LALVVAR = "AESTDTC"
        ),
      ),
#      last complete date of vital assessment with a valid test result ([VS.VSSTRESN] and [VS.VSSTRESC] not both missing) 
#     and datepart of [VS.VSDTC] not missing.
      event(
        dataset_name = "vs",
        order = exprs(VSDTC, VSSEQ),
        condition = !is.na(VSDTC) & !(is.na(VSSTRESN) & is.na(VSSTRESC)),
        set_values_to = exprs(
          LSTALVDT = convert_dtc_to_dt(VSDTC,highest_imputation = "M"),
          LALVSEQ = VSSEQ,
          LALVDOM = "VS",
          LALVVAR = "VSDTC"
        ),
      ),
#   last complete disposition date (datepart of Start Date/Time of Disposition Event [DS.DSSTDTC]).
      event(
        dataset_name = "ds",
        order = exprs(DSSTDTC, DSSEQ),
        condition = !is.na(DSSTDTC),
        set_values_to = exprs(
          LSTALVDT = convert_dtc_to_dt(DSSTDTC,highest_imputation = "M"),
          LALVSEQ = DSSEQ,
          LALVDOM = "DS",
          LALVVAR = "DSDTC"
        ),
      ),
#    last date of treatment administration where patient received a valid dose 
#    (datepart of Datetime of Last Exposure to Treatment [ADSL.TRTEDTM]).
      event(
        dataset_name = "adsl",
        condition = !is.na(TRTEDT),
        set_values_to = exprs(LSTALVDT = TRTEDT, LALVSEQ = NA_integer_, LALVDOM = "ADSL", LALVVAR = "TRTEDTM"),
      )
      ),

    source_datasets = list(ae = ae, vs=vs, ds=ds, adsl = adsl),
    tmp_event_nr_var = event_nr,
    order = exprs(LSTALVDT, LALVSEQ, event_nr),
    mode = "last",
    new_vars = exprs(LSTALVDT)
  )

#Output ADSL file
haven::write_xpt(adsl, "adsl.xpt", version = 5, name = "ADSL")


