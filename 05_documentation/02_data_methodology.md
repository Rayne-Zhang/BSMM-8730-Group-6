# Data Acquisition and Methodology

## 1. Research Objective

This project examines factors that may contribute to
differences in kidney transplantation performance
between Canada and the United States and identifies
opportunities to improve accessibility and patient
outcomes in Canada.

The analysis is descriptive and comparative rather
than causal.

## 2. Study Scope

- Primary reporting period: 2021-2025
- Countries: Canada and United States
- Geographic levels: National and subnational
- Primary organ scope: Kidney transplantation
- Pediatric classification: Under 18 years
- Adult classification: 18 years and older
- Supplemental US waitlist snapshot: December 2026

Combined-organ transplantation is retained separately
from the primary kidney-only analysis.

## 3. Data Acquisition

The project integrates 21 datasets supported by
57 source metadata records.

### Primary Data Sources

| Source | Data Coverage |
|---|---|
| Canadian Institute for Health Information (CIHI) | Canadian transplantation, waitlists, donors, patient outcomes, workforce and infrastructure |
| Organ Procurement and Transplantation Network (OPTN) | US transplantation, waitlist registrations, removals, donor pathways and recipient characteristics |
| US Census Bureau | US national and state population estimates |
| Statistics Canada population estimates via CIHI | Canadian national and provincial population denominators |

### Source Portals

- [CIHI Organ Transplant Statistics](https://www.cihi.ca/en/summary-statistics-on-organ-transplants-wait-lists-and-donors)
- [CIHI Dialysis-to-Transplant Indicator](https://www.cihi.ca/en/indicators/median-time-from-dialysis-start-to-kidney-transplantation)
- [OPTN Data Portal](https://www.hrsa.gov/net/optn)
- [US Census Population Estimates](https://www.census.gov/data/datasets/time-series/demo/popest/2020s-state-total.html)

## 4. Data Processing Workflow

### Stage 1: Source Preservation

Original source files were retained separately from
cleaned and harmonized datasets to support traceability.

### Stage 2: Cleaning

Dataset-specific cleaning addressed:

- Inconsistent column structures and naming conventions
- Reporting year and reference-period identification
- Geographic classifications
- Donor and recipient classifications
- Numeric data types and measurement units
- Missing, suppressed and non-applicable values
- Source-specific reporting definitions

### Stage 3: Harmonization

Canadian and US datasets were standardized using
consistent analytical classifications while retaining
source-specific reporting distinctions.

Harmonization included:

- Country and geography identifiers
- Reporting periods
- Organ classifications
- Donor types and subtypes
- Age groups and age classifications
- Waitlist statuses and waiting-time bands
- Measurement units and value statuses
- Source and dataset identifiers

### Stage 4: Integration

Harmonized datasets were prepared as staging inputs
for the MySQL relational database.

Data were mapped into normalized dimension and fact
tables according to their respective reporting grains.

The final database contains 50,908 fact records and
298 dimension records.

## 5. Quality Assurance Framework

The data preparation process included country-specific
validation followed by cross-dataset integration checks.

The QA04 package preserves:

- Raw source files
- Cleaned original datasets
- Harmonized datasets
- Reconciliation and validation outputs
- Dataset inventory
- Field dictionary
- Comparability matrix
- KPI calculation rules
- Harmonization and integration scripts

The QA04 package represents the data preparation
stage preceding final database implementation.

Subsequent database integrity checks are documented
separately.

## 6. Analytical Methodology

The analysis is organized around five domains:

1. Transplantation demand
2. Donor and transplantation supply
3. Healthcare capacity
4. Patient outcomes and waiting times
5. Strategic integration

Analytical techniques include:

- Annual trend analysis
- Population-adjusted rates per million residents
- Baseline index analysis using 2021 as 100
- Donor pathway gap decomposition
- Geographic benchmarking
- Workforce and infrastructure burden ratios
- Descriptive patient outcome comparisons
- Scenario-based transplantation benchmarking

Benchmark scenarios illustrate hypothetical activity
at reference rates and are not forecasts.

## 7. Comparability and Interpretation Rules

| Issue | Treatment |
|---|---|
| Canadian waitlist stock versus US registrations | Compare relative trends rather than equating absolute volumes |
| Canadian dialysis-to-transplant duration versus US waitlist duration | Analyze separately because populations, periods and measures differ |
| National versus subnational totals | Treat as alternative aggregation levels |
| Detailed versus broad age groups | Do not add overlapping age classifications |
| Suppressed or unavailable values | Preserve as missing rather than converting to zero |
| Median waiting durations | Do not sum or pool reported medians |
| MAID-related donation | Do not add overlapping MAID donor counts to DCC totals |
| Facility counts | Interpret as infrastructure indicators rather than operational capacity |
| Geographic treatment location | Interpret as service activity rather than direct resident accessibility |
| US registrations | Do not assume registrations represent unique patients |

Canadian dialysis-to-transplant duration data cover
2021-2024 and exclude Quebec.

These durations describe successful transplant
recipients and do not represent the waiting experience
of every registered patient.

The supplemental US waitlist snapshot is analyzed
separately from annual 2021-2025 trends.

## 8. Data Documentation

Detailed data preparation documentation is retained
within the original QA04 package.

- [QA04 README](../01_data/README.md)
- [Dataset inventory](../01_data/documentation/dataset_inventory.csv)
- [Field dictionary](../01_data/documentation/field_dictionary.csv)
- [Comparability matrix](../01_data/documentation/comparability_matrix.csv)
- [KPI rules](../01_data/documentation/kpi_rules.csv)
- [Integration audit](../01_data/validation/QA_04_integration_audit.csv)
- [Data preparation scripts](../01_data/scripts/)
- [Harmonized datasets](../01_data/data/harmonized/)

## 9. Limitations

The project relies primarily on aggregated secondary
data rather than individual patient-level records.

Differences in reporting definitions, geographic
coverage, data availability and reporting periods
limit some direct comparisons.

Observed associations do not establish causation.

Source metadata enrichment and automated data refresh
remain opportunities for future development.

Data redistribution remains subject to the applicable
terms and conditions of the original data providers.
