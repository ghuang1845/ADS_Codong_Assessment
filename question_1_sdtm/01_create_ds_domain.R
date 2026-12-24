#Program name    : 01_create_ds_domain.R
#Project         : Roche Code Assessment
#Written by      : Grace Huang
#Date of Creation: 2026/12/22
#Description     : To create DS domain
#Library Used    : sdtm.oak, pharmaverseraw, pharmaversesdtm, dplyr, haven
#Input file      : pharmaverseraw::ds_raw, pharmaversesdtm::dm
#Output file     : ds.xpt


#Read all necessary packages
library(sdtm.oak)
library(pharmaverseraw)
library(pharmaversesdtm)
library(dplyr)
library(stringr)
library(haven)

#Load ds_raw and sdtm.dm
ds_raw <- pharmaverseraw::ds_raw
dm <- pharmaversesdtm::dm

#Create oak_id_vars
ds_raw <- ds_raw %>%
  generate_oak_id_vars(
    pat_var = "PATNUM",
    raw_src = "ds_raw"
  )

#Load the study controlled terminology file
study_ct <- read.csv("/Users/huangyuqing/Desktop/practice/sdtm_ct.csv")

#Create rows of VISIT that is not in the study_ct.csv file
visit <-
  data.frame(
    stringsAsFactors = FALSE,
    codelist_code = c("VISIT","VISIT","VISIT","VISIT","VISIT","VISIT","VISITNUM","VISITNUM",
                      "VISITNUM","VISITNUM","VISITNUM","VISITNUM"),
    term_code = c("VISIT","VISIT","VISIT","VISIT","VISIT","VISIT","VISITNUM","VISITNUM",
                  "VISITNUM","VISITNUM","VISITNUM","VISITNUM"),
    term_value = c("UNSCHEDULED 1.1",
                   "UNSCHEDULED 4.1","UNSCHEDULED 5.1","UNSCHEDULED 6.1","UNSCHEDULED 8.2",
                   "UNSCHEDULED 13.1","1.1","4.1","5.1","6.1","8.2","13.1"),
    collected_value = c("Unscheduled 1.1",
                        "Unscheduled 4.1","Unscheduled 5.1","Unscheduled 6.1",
                        "Unscheduled 8.2","Unscheduled 13.1",
                        "Unscheduled 1.1",
                        "Unscheduled 4.1","Unscheduled 5.1","Unscheduled 6.1",
                        "Unscheduled 8.2","Unscheduled 13.1"),
    term_preferred_term = c(NA,NA,NA,NA,NA,NA,NA,NA,NA,NA,NA,NA),
    term_synonyms = c(NA,NA,NA,NA,NA,NA,NA,NA,NA,NA,NA,NA)
  )

#filter visit-related CT
visit1 <- study_ct %>%
  filter(codelist_code %in% c("VISIT", "VISITNUM"))

#Create a CT dataset for deriving VISIT and VISITNUM
vis_cod <- bind_rows(visit, visit1)

# Derive topic variable
# Map DSTERM using assign_no_ct, if OTHERSP not missing, then set DS.DSTERM to OTHERSP,
# else set DS.DSTERM to IT.DSTERM
ds <- assign_no_ct(
    raw_dat = condition_add(ds_raw, !is.na(OTHERSP)),
    raw_var = "OTHERSP", tgt_var = "DSTERM", id_vars = oak_id_vars()
  ) %>%
  assign_no_ct(
    raw_dat = condition_add(ds_raw, is.na(OTHERSP)),
    raw_var = "IT.DSTERM", tgt_var = "DSTERM", id_vars = oak_id_vars()
  )

# Create a intermediate variable DSCAT_RAW, so we can map using assign_ct(). From programming note, if OTHERSP
# is not null then set DSCAT_RAW to "Other Event", else if IT.DSDECOD = "Randomized" then set DSCAT_RAW to 
# "Protocol Milestone", else set to "Disposition Event"
ds_raw <- ds_raw %>%
  mutate(
    DSCAT_RAW = case_when(
      !is.na(OTHERSP)            ~ "Other Event",
      IT.DSDECOD == "Randomized" ~ "Protocol Milestone",
      .default = "Disposition Event"
    )
  ) %>% # Format IT.DSDECOD and INSTANCE to match the collected term in study_ct.csv file and store it in COD_RAW  
  mutate(IT.DSDECOD = str_to_title(IT.DSDECOD))%>%
  mutate(COD_RAW = case_when(
    IT.DSDECOD == "Completed"~ "Complete",
    IT.DSDECOD == "Screen Failure" ~ "Trial Screen Failure",
    IT.DSDECOD == "Withdrawal By Subject" ~ "Withdrawal by Subject",
    IT.DSDECOD == "Lack Of Efficacy" ~ "Lack of Efficacy",
    IT.DSDECOD == "Randomized" ~ NA_character_,
    .default = IT.DSDECOD
  ))%>%
  mutate(INSTANCE = case_when(
    INSTANCE == "Ambul Ecg Removal"~ "Ambul ECG Removal",
    .default = INSTANCE
  ))


#Derive qualifier variables and timing varible
ds <- ds %>%
# If OTHERSP is missing set DS.DSDECOD to IT.DSDECOD using controlled term when available
  assign_ct(
   raw_dat = ds_raw,
    raw_var = "COD_RAW", tgt_var = "DSDECOD",
    ct_spec = study_ct, ct_clst = "C66727", id_vars = oak_id_vars()
  )%>%
# Map DSDECOD, if OTHERSP not missing, then set DS.DSDECOD to OTHERSP,
  assign_no_ct(
    raw_dat =  condition_add(ds_raw,!is.na(OTHERSP)),
    raw_var = "OTHERSP", tgt_var = "DSDECOD", id_vars = oak_id_vars()
  ) %>% 
# when no controlled term is on the study_ct.csv file 
  assign_no_ct(
    raw_dat = condition_add(ds_raw, toupper(IT.DSDECOD)=="RANDOMIZED",.na = FALSE),
    raw_var = "IT.DSDECOD", tgt_var = "DSDECOD", id_vars = oak_id_vars()
  )%>%
# Map DSDTC using assign_datetime, raw_var=c(DSDTCOL,"DSTMCOL")
  assign_datetime(
    raw_dat = ds_raw,
    raw_var = c("DSDTCOL", "DSTMCOL"),
    tgt_var = "DSDTC",
    raw_fmt = c("m-d-y", "H:M"),
    id_vars = oak_id_vars()
  ) %>%
  
# Map DSSTDTC using assign_datetime, raw_var=IT.DSSTDAT
  assign_datetime(
    raw_dat = ds_raw,
    raw_var = "IT.DSSTDAT",
    tgt_var = "DSSTDTC",
    raw_fmt = c("m-d-y"),
    id_vars = oak_id_vars()
  ) %>%
  
# Map DSCAT using assign_ct, raw_var=DSCAT_RAW, tgt_var=DSCAT
  assign_ct(
    raw_dat = ds_raw,
    raw_var = "DSCAT_RAW", tgt_var = "DSCAT",
    ct_spec = study_ct, ct_clst = "C74558", id_vars = oak_id_vars()
  ) %>%
  
# Map VISIT from INSTANCE using assign_no_ct
assign_ct(
  raw_dat = ds_raw,
  raw_var = "INSTANCE",
  tgt_var = "VISIT",
  ct_spec = vis_cod, ct_clst = "VISIT",
  id_vars = oak_id_vars()
) %>%
  
# Map VISITNUM from INSTANCE using assign_ct
  assign_ct(
    raw_dat = ds_raw,
    raw_var = "INSTANCE",
    tgt_var = "VISITNUM",
    ct_spec = vis_cod, ct_clst = "VISITNUM",
    id_vars = oak_id_vars()
  )


#Create SDTM derived variable
ds <- ds %>%
  dplyr::mutate(
    STUDYID = ds_raw$STUDY,
    DOMAIN = "DS",
    USUBJID = paste0("01-", ds_raw$PATNUM),
    #Set DSTERM and DSDECOD to upper cases
    DSTERM = toupper(DSTERM),
    DSDECOD = toupper(DSDECOD)
  ) %>%
  derive_seq(
    tgt_var = "DSSEQ",
    rec_vars = c("USUBJID", "DSTERM")
  ) %>%
  derive_study_day(
    sdtm_in = .,
    dm_domain = dm,
    tgdt = "DSSTDTC",
    refdt = "RFXSTDTC",
    study_day_var = "DSSTDY"
  )  %>%
  select(
    "STUDYID", "DOMAIN", "USUBJID", "DSSEQ", "DSTERM", "DSDECOD", "DSCAT", "VISITNUM", "VISIT", "DSDTC", "DSSTDTC", "DSSTDY"
  )

# Adding label
attr(ds$STUDYID,  "label") <- "Study Identifier"
attr(ds$DOMAIN,   "label") <- "Domain Abbreviation"
attr(ds$USUBJID,  "label") <- "Unique Subject Identifier"
attr(ds$DSSEQ,    "label") <- "Sequence Number"
attr(ds$DSTERM,   "label") <- "Reported Term for the Disposition Event"
attr(ds$DSDECOD,  "label") <- "Standardized Disposition Term"
attr(ds$DSCAT,    "label") <- "Category for Disposition Event"
attr(ds$VISITNUM, "label") <- "Visit Number"
attr(ds$VISIT,    "label") <- "Visit Name"
attr(ds$DSDTC,    "label") <- "Date/Time of Collection"
attr(ds$DSSTDTC,  "label") <- "Start Date/Time of Disposition Event"
attr(ds$DSSTDY,   "label") <- "Study Day of Start of Disposition Event"

attr(ds, "label") <- "Disposition"

# Output the dataset
haven::write_xpt(ds, "ds.xpt", version = 5, name = "DS")


