# Total Knee Arthroplasty in Brazil (2008–2050): DATASUS Analysis

Reproducible R code for the manuscript:

> **Temporal Trends, Regional Disparities, and Projections of Total Knee Arthroplasty in the Brazilian Unified Health System (2008–2050): A Comparative Study with a Tertiary Reference Center.**
> *Clinics* (under review)

## Overview

This repository contains the data and analysis code used to characterize the epidemiology of primary total knee arthroplasties (TKA) performed within the Brazilian Unified Health System (SUS) from 2008 to 2024, and to project trends through 2050.

**Key findings:**
- TKA volume grew 234.7% from 2008 to 2024 (4,028 → 13,480 procedures/year)
- The Southeast region accounts for 57.3% of all procedures
- Mean length of stay declined from 5.4 to 3.0 days nationally
- Annual volume projected to exceed 79,000 procedures by 2050

## Data source

All national and regional data were retrieved from [DATASUS/Tabnet](https://datasus.saude.gov.br/) using SIGTAP procedure code **0408050063** (Primary Total Knee Arthroplasty). Institutional data from a tertiary orthopedic reference center (INTO, Rio de Janeiro) were included for comparison.

The file `ATJ_Brasil.xlsx` contains three datasets on separate row ranges:

| Rows | Content | Unit |
|------|---------|------|
| 1–17 | Annual procedure volume | Count |
| 21–37 | Annual hospital costs | BRL (SUS reimbursement) |
| 41–57 | Mean length of stay | Days |

## Statistical methods

Interrupted time series analysis using segmented linear regression with a pre-specified structural breakpoint at 2020 (COVID-19 pandemic):

```
outcome ~ tempo + pos_quebra + tempo_pos
```

Two projection scenarios (2024–2050):
- **Post-shock regime**: extrapolates the steeper post-pandemic recovery slope
- **Counterfactual**: extrapolates the pre-pandemic slope as if no disruption had occurred

95% prediction intervals were calculated for both scenarios. LOS projections were floor-truncated at 1 day (clinically plausible minimum).

## Requirements

R ≥ 4.2 with the following packages:

```r
install.packages(c("dplyr", "tidyr", "purrr", "janitor", "openxlsx", "ggplot2"))
```

## Usage

```r
# Set working directory to the repository root, then:
source("generate_figures.R")
```

Figures are saved as TIFF (600 DPI, 7 × 5 inches) in the `figures/` directory:

| File | Figure | Description |
|------|--------|-------------|
| `Figure1_volume_regions.tiff` | Fig. 1 | Annual TKA volume by region (stacked area) |
| `Figure2_costs_regions.tiff` | Fig. 2 | Hospital costs by region in USD (stacked area) |
| `Figure3_los_trends.tiff` | Fig. 3 | Mean length of stay trends by region |
| `Figure4_volume_projection_Brazil.tiff` | Fig. 4 | Brazil volume projection to 2050 |
| `Figure5_costs_projection.tiff` | Fig. 5 | Brazil cost projection to 2050 |
| `Figure6_los_projection.tiff` | Fig. 6 | Brazil LOS projection to 2050 |

## Repository structure

```
.
├── ATJ_Brasil.xlsx         # Input data (DATASUS + institutional)
├── generate_figures.R      # Main analysis script
├── figures/                # Output figures (generated, not tracked)
└── README.md
```

## Currency conversion

Hospital costs originally reported in Brazilian Reais (BRL) were converted to US Dollars at the average 2024 exchange rate (1 USD = 5.10 BRL) for international comparability. SUS reimbursement values do not represent full procedural costs.

## Authors

Instituto Nacional de Traumatologia e Ortopedia (INTO), Rio de Janeiro, Brazil.

Author list and affiliations to be added upon publication.

## License

Code and data: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) — you are free to use, share, and adapt this material for any purpose, provided appropriate credit is given to the authors and institution.

Data source: Public domain (DATASUS/Ministry of Health, Brazil).

## Citation

Author list to be updated upon publication. In the meantime, please cite:

> *Temporal Trends, Regional Disparities, and Projections of Total Knee Arthroplasty in the Brazilian Unified Health System (2008–2050): A Comparative Study with a Tertiary Reference Center.* Instituto Nacional de Traumatologia e Ortopedia (INTO). *Clinics* (under review).
