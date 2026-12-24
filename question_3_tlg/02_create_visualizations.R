#Program name    : 02_create_visualization.R
#Project         : Roche Code Assessment
#Written by      : Grace Huang
#Date of Creation: 2026/12/22
#Description     : To create data visualization outputs
#Library Used    : pharmaverseadam, dplyr, ggplot2
#Input file      : pharmaverseadam::adae
#Output file     : AE_SEV.png, AE_freq.png


#Read all necessary packages
library(pharmaverseadam)
library(dplyr)
library(ggplot2)

adae <- pharmaverseadam::adae

#Create the bar chart to show counts for AE severity across different treatment groups.

# drop missing severity
adae <- adae %>% filter(!is.na(AESEV))

#Create the bar chart
ae_serv<- ggplot(adae, aes(x = TRT01A, fill = AESEV)) +
  geom_bar() +
  scale_fill_manual(# assign different colours for severity levels
    values = c(MILD = "#F8766D", MODERATE = "#00BA38", SEVERE = "#619CFF")
  ) +
  labs(# Create legend
    title = "AE severity distribution by treatment",
    x = "Treatment Arm",
    y = "Count of AEs",
    fill = "Severity/Intensity"
  )

#Save the output in PNG file
ggsave(
  filename = "AE_sev.png",
  plot = ae_serv,
  width = 10,
  height = 6,
  units = "in",
  dpi = 300,
  bg = "white"
)


#Forest plot to show top10 most frequent AEs with their percentages and 95% CIs.
adae1 <- pharmaverseadam::adae

n_total <- n_distinct(adae1$USUBJID)  # Get distinct subjects

top10 <- adae1 |>
  distinct(USUBJID, AETERM) |>  # Each subject counted once per term
  count(AETERM, name = "n") |>  # Count the number of unique subjects experiencing each event
  arrange(desc(n), desc(AETERM)) |> # Rank events by decreasing subject frequency.
  slice_head(n = 10) |> # Select the top 10 frequently reported adverse events
  
  # Calculate incidence proportions and confidence intervals
  # independently for each adverse event
  rowwise() |>
  mutate(
  # Percentage of subjects experiencing the adverse event
    pct   = 100 * n / n_total,
  # Calculate the 95% Clopper-Pearson exact binomial CI
    ci    = list(binom.test(n, n_total, conf.level = 0.95)$conf.int),
  # Convert upper and lower bound from proportions to percentages
    lower = 100 * ci[[1]],
    upper = 100 * ci[[2]]
  ) |>
  # Remove row-wise grouping
  ungroup() |>
  
  # Reverse factor levels so that the most frequent event
  # appears at the top of the forest plot
  mutate(AETERM = factor(AETERM, levels = rev(AETERM)))

ae_freq<- ggplot(top10, aes(x = pct, y = AETERM)) +
  
  # Display horizontal 95% confidence intervals
  geom_errorbar(aes(xmin = lower, xmax = upper), orientation = "y", width = 0.25) +
  
  # Display the estimated percentage for each adverse event
  geom_point(size = 3.5) +
  
  # Format x-axis tick labels as percentages.
  # Values are already expressed on the 0-100 percentage scale.
  scale_x_continuous(labels = function(x) paste0(x, "%")) +
  
  labs(
    title    = "Top 10 Most Frequent Adverse Events",
    subtitle = paste0("n = ", n_total, " subjects; 95% Clopper-Pearson CIs"),
    x = "Percentage of Patients (%)", y = NULL
  )

#Save the output in PNG file
ggsave(
  filename = "AE_freq.png",
  plot = ae_freq,
  width = 10,
  height = 6,
  units = "in",
  dpi = 300,
  bg = "white"
)
