# Beyond the Wait

## A Comparative Analysis of Kidney Transplant Accessibility in Canada and the United States

**University of Windsor | Odette School of Business**  
Master of Management - Business Data Analytics  
BSMM 8730 - Data Acquisition and Management  
Group 6 | Fall 2026

![MySQL](https://img.shields.io/badge/MySQL-8.0-blue)
![Python](https://img.shields.io/badge/Python-Data_Engineering-blue)
![Power BI](https://img.shields.io/badge/Power_BI-Analytics-yellow)
![Status](https://img.shields.io/badge/Status-Final_Implementation-green)

> **Live web dashboard (no installation required):** https://rayne-zhang.github.io/BSMM-8730-Group-6/  
> An interactive, browser-based edition of the final Power BI solution, built from the 42 analytical SQL views. See [07_web_app](07_web_app/README.md).

---

## 1. Project Overview

Kidney transplantation can significantly improve the quality of life of patients living with kidney failure. However, access to transplantation remains uneven across jurisdictions, donor pathways and patient populations.

Beyond the Wait investigates differences in kidney transplantation performance between Canada and the United States through an integrated data acquisition, harmonization, relational database and business intelligence solution.

### Research Question

What factors may contribute to the disparity in kidney transplantation performance between Canada and the United States, and what opportunities exist to improve kidney transplant accessibility and patient outcomes in Canada?

### Project Scope

- Primary study period: 2021-2025.
- Geographic coverage: Canada and the United States.
- National and subnational analysis.
- Adult and pediatric populations.
- Living and deceased donor pathways.
- Healthcare infrastructure and nephrology workforce.
- Waitlist outcomes and dialysis-to-transplant duration.
- Supplemental December 2026 US waitlist snapshot.

---

## 2. Implementation at a Glance

| Component | Final Implementation |
|---|---:|
| Integrated datasets | 21 |
| Source metadata records | 57 |
| Database tables | 35 |
| Dimension tables | 22 |
| Fact tables | 13 |
| Total database records | 51,206 |
| Fact records | 50,908 |
| Dimension records | 298 |
| Foreign keys | 107 |
| Database constraints | 181 |
| Analytical SQL views | 42 |
| Core Power BI dashboards | 5 |
| Supplemental dashboards | 1 |
| Hosted web dashboard pages | 6 |

---

## 3. Key Analytical Findings

| Analytical Area | Key Finding |
|---|---|
| Transplant accessibility | In 2025, Canada recorded approximately 45 kidney transplants per million population compared with 81 in the United States. |
| Benchmark opportunity | Approximately 1,491 additional Canadian transplants would have been required to match the 2025 US population-adjusted transplantation rate. |
| Deceased donor pathways | Donation after circulatory determination of death accounted for approximately 43.7% of the 2025 transplantation rate gap. |
| Living donation | Canadian living donor kidney transplant activity remained nearly unchanged between 2021 and 2025, declining by approximately 8% on a population-adjusted basis. |
| Geographic disparities | Nova Scotia recorded approximately 4.48 times Saskatchewan's population-adjusted transplantation rate in 2025. |
| Healthcare capacity | Provincial differences were observed in waitlist burden relative to nephrologist and transplant program availability. |
| Patient outcomes | Canada reported 457 waitlist deaths and 1,098 withdrawals between 2021 and 2025. |
| Dialysis-to-transplant duration | In 2024, median duration was 1,351 days for deceased donor recipients compared with 549 days for living donor recipients, excluding Quebec. |

These findings are descriptive. Benchmark estimates are not forecasts, and observed relationships do not establish causation.

---

## 4. End-to-End Architecture

```mermaid
flowchart TD
    A[Secondary Data Sources] --> B[Data Acquisition]
    B --> C[Cleaning and Standardization]
    C --> D[Harmonization and Validation]
    D --> E[MySQL Relational Database]
    E --> F[42 Analytical SQL Views]
    F --> G[Power BI Semantic Model]
    F --> J[Python Data Export]
    G --> H[Power BI Dashboards]
    J --> K[Static JSON and JavaScript Data]
    K --> L[GitHub Pages Web Dashboard]
    H --> I[Evidence-Informed Decision Support]
    L --> I
```


The implementation separates source acquisition, data preparation, relational storage, analytical logic and visualization. Both reporting interfaces draw from the same analytical SQL layer, supporting consistency and traceability across the Power BI solution and the browser-based web application.

Power BI Desktop provides the interactive business intelligence environment, while the GitHub Pages deployment provides browser-based access to exported analytical results without requiring MySQL or Power BI installation. The web application uses a static data snapshot rather than a live database connection.

### Database Architecture

The MySQL database follows Third Normal Form principles and exhibits galaxy-snowflake characteristics through multiple fact tables and shared, normalized dimensions.

The analytical SQL views provide reusable business logic for reporting without embedding all calculations directly within the visualization layer.

See the [Project Architecture](05_documentation/01_project_architecture.md) for additional details.

---

## 5. Data Sources

| Provider | Data Coverage |
|---|---|
| Canadian Institute for Health Information (CIHI) | Canadian transplantation, waitlists, donors, workforce and healthcare infrastructure |
| Organ Procurement and Transplantation Network (OPTN) | US transplantation, donor pathways, waitlist registrations and outcomes |
| US Census Bureau | US national and subnational population estimates |

### Primary Source Portals

- [CIHI Organ Transplant Statistics](https://www.cihi.ca/en/summary-statistics-on-organ-transplants-wait-lists-and-donors)
- [CIHI Dialysis-to-Transplant Indicator](https://www.cihi.ca/en/indicators/median-time-from-dialysis-start-to-kidney-transplantation)
- [CIHI Organ Donation and Transplantation Infographics](https://www.cihi.ca/en/organ-donation-and-transplantation-infographics)
- [OPTN Advanced Data Reports](https://www.hrsa.gov/net/optn?base=hrsa&path=/data/view-data-reports/build-advanced)
- [US Census Population Estimates](https://www.census.gov/data/datasets/time-series/demo/popest/2020s-state-total.html)

The Canadian population denominators were obtained from Statistics Canada population estimates distributed through the CIHI physician workforce data.

Detailed dataset inventories, field definitions, comparability rules and validation artifacts are maintained within the data package.

---

## 6. Data Engineering and Quality Assurance

The data preparation workflow includes:

- Preservation of original source files.
- Cleaning and standardization.
- Harmonization of geographic and demographic classifications.
- Explicit treatment of missing, suppressed and non-applicable values.
- Source reconciliation.
- Relational database population.
- Referential integrity and uniqueness validation.
- Analytical view verification.

### Final Database Validation

| Validation Measure | Result |
|---|---:|
| Orphaned foreign key references | 0 |
| Duplicate fact records under defined unique keys | 0 |
| Reported numeric observations with missing values | 0 |
| Non-reported observations containing numeric values | 0 |
| Negative numeric observations | 0 |

Database integrity checks establish consistency within the implemented database. They do not constitute independent certification of every original source observation.

See the [Validation and Quality Assurance](05_documentation/03_validation_and_quality.md) documentation.

---

## 7. Analytical Framework

The 42 SQL views are organized into five analytical domains.

| Domain | Views |
|---|---:|
| A - Waitlist Demand | 9 |
| B - Transplantation and Donor Supply | 10 |
| C - Healthcare Capacity | 8 |
| D - Patient Outcomes | 10 |
| E - Strategic Integration | 5 |
| **Total** | **42** |

The analytical framework supports population-adjusted comparisons, donor pathway decomposition, geographic benchmarking, demand and supply indices, and patient outcome analysis.

---

## 8. Power BI Dashboards

The final business intelligence solution contains five core dashboards and one supplemental dashboard.

| Dashboard | Analytical Purpose |
|---|---|
| 01 - Executive Overview | National transplantation performance and demand pressures |
| 02 - Donor Supply and Opportunities | Donor pathway contributions and benchmark gaps |
| 03 - Geographic Disparities and Healthcare Capacity | Provincial performance and resource alignment |
| 04 - Patient Outcomes and Waiting Times | Waitlist outcomes and dialysis-to-transplant duration |
| 05 - Strategic Opportunities | Evidence-informed opportunities for further investigation |
| 06 - Supplemental US Waitlist | Waiting-time distribution and registration status |

The Power BI directory contains the report file, visual previews, report theme, semantic model evidence and selected DAX measures.

[Explore Power BI Assets](04_power_bi/)

The interactive report was implemented using Power BI Desktop. A hosted Power BI Service version is not provided.

---

### Dashboard Gallery

#### 01 - Executive Overview

![Executive Overview](04_power_bi/screenshots/01_executive_overview.png)

<details>
<summary><strong>02 - Donor Supply and Opportunities</strong></summary>

![Donor Supply and Opportunities](04_power_bi/screenshots/02_donor_supply_opportunities.png)

</details>

<details>
<summary><strong>03 - Geographic Disparities and Healthcare Capacity</strong></summary>

![Geographic Disparities and Healthcare Capacity](04_power_bi/screenshots/03_geographic_disparities_capacity.png)

</details>

<details>
<summary><strong>04 - Patient Outcomes and Waiting Times</strong></summary>

![Patient Outcomes and Waiting Times](04_power_bi/screenshots/04_patient_outcomes_waiting_times.png)

</details>

<details>
<summary><strong>05 - Strategic Opportunities</strong></summary>

![Strategic Opportunities](04_power_bi/screenshots/05_strategic_opportunities.png)

</details>

<details>
<summary><strong>06 - Supplemental US Waitlist</strong></summary>

![Supplemental US Waitlist](04_power_bi/screenshots/06_supplemental_us_waitlist.png)

</details>

### Power BI Technical Implementation

<details>
<summary><strong>Semantic Model</strong></summary>

![Power BI Semantic Model](04_power_bi/semantic_model/power_bi_semantic_model.jpg)

</details>

<details>
<summary><strong>Selected DAX Measures</strong></summary>

![Key DAX Measures](04_power_bi/semantic_model/key_dax_measures.jpg)

</details>

### Power BI Downloads

- [Interactive Power BI Report (.pbix)](04_power_bi/report/Beyond_the_Wait.pbix)
- [Power BI Report Theme (.json)](04_power_bi/theme/Beyond_the_Wait_Theme.json)

---

## 9. Strategic Opportunities

The analysis identifies five areas for further investigation and potential improvement:

1. Strengthen donation after circulatory determination of death pathways.
2. Increase awareness of existing living donor programs and investigate barriers to participation.
3. Examine regional disparities and learn from higher-performing jurisdictions.
4. Assess healthcare resource alignment relative to waitlist demand.
5. Improve understanding and monitoring of waitlist withdrawals.

These opportunities are informed by descriptive evidence and require further clinical, operational and policy evaluation.

---

## 10. Repository Structure

```text
BSMM-8730-Group-6/
|
|-- 01_data/
|   |-- data/
|   |-- documentation/
|   |-- scripts/
|   |-- validation/
|   `-- README.md
|
|-- 02_database/
|   |-- backup/
|   |-- erd/
|   `-- schema/
|
|-- 03_sql/
|   |-- population/
|   |-- validation/
|   |-- analytical_queries/
|   `-- views/
|
|-- 04_power_bi/
|
|-- 05_documentation/
|   |-- 01_project_architecture.md
|   |-- 02_data_methodology.md
|   |-- 03_validation_and_quality.md
|   `-- 04_reproduction_guide.md
|
|-- 06_deliverables/
|
|-- 07_web_app/
|   |-- assets/
|   |-- data/
|   |-- scripts/
|   |-- index.html
|   `-- README.md
|
|-- archive/
|   `-- kidney-wait-dashboard-starter/
|
|-- .env.example
|-- .gitignore
`-- README.md
```

### Repository Navigation

| Directory | Contents |
|---|---|
| [01_data](01_data/) | Raw, cleaned and harmonized data, preparation scripts and reconciliation artifacts |
| [02_database](02_database/) | Database schema, ERD, Workbench model and final SQL backup |
| [03_sql](03_sql/) | Population scripts, validation checks, analytical queries and views |
| [04_power_bi](04_power_bi/) | Power BI report and visualization assets |
| [05_documentation](05_documentation/) | Technical methodology and reproduction instructions |
| [06_deliverables](06_deliverables/) | Academic project deliverables |
| [07_web_app](07_web_app/) | Browser-based dashboard, exported SQL view results, visualization assets and data export scripts |
| [archive](archive/) | Historical development prototype using synthetic demonstration data |

The archived prototype is not the authoritative implementation and should not be used to reproduce the final analytical findings.

---
## 11. Getting Started

### Option 1 - Explore the Live Web Dashboard

The fastest way to explore the analytical findings is through the hosted web application. No software installation or database configuration is required.

[Launch the Live Web Dashboard](https://rayne-zhang.github.io/BSMM-8730-Group-6/)

The application provides five analytical pages and a SQL View Explorer supporting inspection and CSV export of all 42 analytical SQL views.

The hosted application uses a static snapshot of the analytical results rather than a live database connection.

### Option 2 - Explore the Power BI Report

Download and open the interactive report using Power BI Desktop.

[Download the Power BI Report](04_power_bi/report/Beyond_the_Wait.pbix)

The report contains five core analytical dashboards and one supplemental US waitlist dashboard. A MySQL connection is required when refreshing the imported data from the database.

### Option 3 - Reproduce the Technical Implementation

#### Prerequisites

- MySQL Server 8.0.
- MySQL Workbench or another compatible MySQL client.
- Power BI Desktop.
- Python 3 for data preparation and web application data export.
- PyMySQL for exporting analytical SQL view results.

#### Recommended Reproduction Path

1. Review the reproduction guide.
2. Restore the final database backup into an isolated MySQL environment.
3. Confirm the expected 35 tables and 42 analytical views.
4. Execute the database validation and analytical queries.
5. Open the Power BI report.
6. Configure the database connection and refresh the report as required.
7. Export the analytical SQL view results using the web application export script.
8. Open the web application locally or publish the updated static assets through GitHub Pages.

The final database backup provides a fixed implementation snapshot.

#### Technical Resources

- [Final Database Backup](02_database/backup/Beyond_the_Wait_Final_DB_20261206.sql)
- [Complete Reproduction Guide](05_documentation/04_reproduction_guide.md)
- [Web Application Setup and Deployment](07_web_app/README.md)

An automated end-to-end rebuild in an independent environment has not been verified. Local configuration, database credentials and file-path adjustments may be required.

---

## 12. Technical Documentation

| Document | Description |
|---|---|
| [Project Architecture](05_documentation/01_project_architecture.md) | System design, database structure and analytical workflow |
| [Data Methodology](05_documentation/02_data_methodology.md) | Acquisition, harmonization and analytical methodology |
| [Validation and Quality Assurance](05_documentation/03_validation_and_quality.md) | Integrity checks, reconciliation and validation results |
| [Reproduction Guide](05_documentation/04_reproduction_guide.md) | Database restoration, analytical execution and reporting instructions |

---

## 13. Limitations

- The analysis primarily uses aggregated secondary data.
- Reporting definitions and geographic coverage differ across providers.
- US waitlist registrations do not necessarily represent unique patients.
- Canadian active waitlist counts and US annual registrations represent different demand measures.
- Geographic transplantation rates reflect reported treatment activity rather than individual resident access.
- Facility counts and workforce ratios are proxies, not direct measures of operational capacity.
- Canadian dialysis-to-transplant duration covers 2021-2024 and excludes Quebec.
- The December 2026 US waitlist snapshot is not directly comparable with Canadian dialysis-to-transplant duration.
- Observed relationships do not establish causation.
- Source metadata enrichment and automated refresh remain future development opportunities.

---

## 14. Project Team

| Team Member | Key Project Contributions |
|---|---|
| Puhua Yang | Initial data acquisition, source identification and data preparation. |
| Haowei (Rayne) Zhang | Initial database prototype, final web application development and GitHub Pages deployment. |
| Claudine Reid | Expanded data acquisition and preparation, data harmonization, final database architecture and implementation, analytical SQL views, data integrity validation, Power BI development, database deployment and post-deployment verification. |

The final implementation builds upon the team's initial exploratory work, with expanded data coverage, relational database development and analytical capabilities introduced during subsequent development phases.

The completed solution integrates the MySQL database, Power BI reporting environment and browser-based web application into a unified analytical framework.

University of Windsor  
Odette School of Business  
Master of Management - Business Data Analytics  
BSMM 8730 - Data Acquisition and Management


---

## 15. Academic Deliverables

## 15. Academic Deliverables

The completed academic deliverables are available in the [Final Deliverables Directory](06_deliverables/).

| Deliverable | Description |
|---|---|
| Final Project Report | Comprehensive report covering the research methodology, system architecture, database implementation, analytical findings, limitations and strategic recommendations. |
| Final Presentation (without appendices) | Main presentation deck summarizing the research problem, technical implementation, analytical findings and conclusions. |
| Extended Presentation (with appendices) | Comprehensive presentation deck containing supplementary technical evidence and supporting analytical outputs. |
| User Guide (D.4.5) | Instructions for accessing, navigating and using the implemented analytical solution. |
| Deployment Document (D.4.4) | Documentation of the deployment process, implementation environment and post-deployment verification. |

The extended presentation provides supplementary technical documentation for readers seeking additional implementation and analytical details.

---

## Conclusion

Beyond the Wait demonstrates how integrated data engineering, relational database design and business intelligence can transform fragmented healthcare statistics into structured, traceable analytical evidence.

*Better data cannot promise a transplant tomorrow. But it helps decision-makers ask better questions today.*

