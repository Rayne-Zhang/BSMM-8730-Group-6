# Reproduction Guide

## 1. Purpose

This guide describes how to restore and explore
the Beyond the Wait analytical environment and
reconstruct its major implementation stages.

## 2. Software Requirements

| Software | Purpose |
|---|---|
| Python 3 | Data preparation and harmonization |
| MySQL Server 8.0 | Relational database |
| MySQL Workbench | Database administration and ERD |
| Microsoft Power BI Desktop | Interactive reporting |
| Microsoft Excel or CSV reader | Source data inspection |
| Git | Repository version control |

The final database implementation used MySQL 8.0.46.

## 3. Repository Structure

| Directory | Contents |
|---|---|
| 01_data | Source data, harmonization and preparation evidence |
| 02_database | Database backup, schema scripts and ERD |
| 03_sql | Population, validation, analytical queries and views |
| 04_power_bi | Power BI report, theme and visual evidence |
| 05_documentation | Technical and methodological documentation |
| 06_deliverables | Academic project deliverables |

## 4. Option A: Restore the Completed Database

This is the recommended route for reviewers
who wish to explore the completed implementation.

### Step 1: Obtain the Database Backup

[Final database backup](../02_database/backup/Beyond_the_Wait_Final_DB_20261206.sql)

The backup contains the final database structure,
populated records and analytical views.

### Step 2: Import Using MySQL Workbench

1. Open MySQL Workbench.
2. Connect to a compatible MySQL Server instance.
3. Select Server > Data Import.
4. Select Import from Self-Contained File.
5. Browse to the final SQL backup.
6. Start the import.
7. Refresh the Schemas panel.

Use a clean database environment to avoid
overwriting an existing implementation.

### Step 3: Verify the Database

Execute the following SQL in MySQL Workbench:

    USE kidney_transplant_analytics;

    SELECT TABLE_TYPE, COUNT(*) AS object_count
    FROM information_schema.TABLES
    WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    GROUP BY TABLE_TYPE;

Expected results:

| Object Type | Count |
|---|---:|
| BASE TABLE | 35 |
| VIEW | 42 |

The restored database should contain:

- 22 dimension tables
- 13 fact tables
- 51,206 table records
- 42 analytical views

### Step 4: Explore the Analytical Views

Execute the following examples in MySQL Workbench:

    SELECT *
    FROM vw_comparative_transplant_trends;

    SELECT *
    FROM vw_donor_supply_opportunities;

    SELECT *
    FROM vw_integrated_provincial_capacity_indicators;

    SELECT *
    FROM vw_integrated_patient_outcome_indicators;

    SELECT *
    FROM vw_strategic_opportunity_assessment;

These views support the major analytical domains
presented in the final report and dashboards.

## 5. Option B: Reconstruct the Data Pipeline

This route is intended for technical reviewers
interested in the implementation process.

### Stage 1: Data Preparation

Navigate to [01_data](../01_data/).

The QA04 integration package preserves:

- Raw source files
- Cleaned source files
- Harmonized datasets
- Data preparation scripts
- Dataset inventory
- Field dictionary
- Comparability matrix
- KPI rules
- Validation and reconciliation evidence

Review the [original QA04 README](../01_data/README.md)
before executing the preparation scripts.

The QA04 README describes the historical staging
phase rather than the final database implementation.

Python dependencies and local file paths may
require configuration for a new environment.

### Stage 2: Database Schema Creation

Navigate to:

[Schema scripts](../02_database/schema/)

Execute the schema creation scripts in their
documented dependency order.

Parent dimensions must be created before dependent
dimensions and fact tables.

Apply the relevant schema refinements before
completing database population.

### Stage 3: Database Population

Navigate to:

[Population scripts](../03_sql/population/)

Populate the dimensions before the dependent
fact tables.

Review and update local file paths where required.

The harmonized datasets provide the staging
inputs for the relational database.

### Stage 4: Database Validation

Navigate to:

[Validation scripts](../03_sql/validation/)

Execute the applicable validation scripts
after completing database population.

Compare the results with:

[Validation and quality assurance](03_validation_and_quality.md)

### Stage 5: Analytical Queries

Navigate to:

[Analytical queries](../03_sql/analytical_queries/)

The analytical queries are organized around:

- Demand
- Supply
- Healthcare capacity
- Patient outcomes
- Strategic integration

### Stage 6: Analytical Views

Navigate to:

[View creation scripts](../03_sql/views/)

Execute the view creation scripts in their
numbered dependency order, with strategic
integration views created after their
supporting analytical views.

Verify that all 42 views have been created.

## 6. Power BI Reporting

Navigate to:

[Power BI report](../04_power_bi/report/Beyond_the_Wait.pbix)

Open Beyond_the_Wait.pbix using Microsoft
Power BI Desktop.

The report contains five core analytical
dashboard pages and one supplemental page:

1. Executive Overview
2. Donor Supply and Opportunities
3. Geographic Disparities and Healthcare Capacity
4. Patient Outcomes and Waiting Times
5. Strategic Opportunities
6. Supplemental US Waitlist Analysis

The report contains imported analytical data
for exploration without an immediate database
refresh.

To refresh the report against a restored
MySQL database:

1. Open Power BI Desktop.
2. Navigate to Data Source Settings.
3. Update the MySQL server connection.
4. Configure the required credentials.
5. Install the required MySQL connector if prompted.
6. Refresh the report.
7. Verify the resulting measures and visuals.

Database credentials should not be committed
to the repository.

Supporting reporting artifacts:

- [Dashboard screenshots](../04_power_bi/screenshots/)
- [Report theme](../04_power_bi/theme/)
- [Semantic model and DAX evidence](../04_power_bi/semantic_model/)

## 7. Database Model

The MySQL Workbench model and ERD exports
are available in:

[Database ERD](../02_database/erd/)

The relational database follows Third Normal
Form principles and exhibits galaxy-snowflake
structural characteristics.

The Power BI semantic model is a separate
reporting layer and should not be confused
with the physical MySQL database schema.

## 8. Interpretation and Reproducibility

The primary analytical period is 2021-2025.

Canadian dialysis-to-transplant duration data
cover 2021-2024, excluding Quebec.

The December 2026 US waitlist snapshot is
supplemental and should not be interpreted
as a directly comparable Canadian waiting-time
measure.

National and subnational observations, and
broad and detailed age classifications,
must not be combined indiscriminately.

The completed database backup provides a
fixed implementation snapshot.

Full pipeline reconstruction may require
environment-specific configuration, dependency
installation and adjustment of local file paths.

An automated end-to-end rebuild in an independent
environment has not been verified.

## 9. Data Usage

Original source data remain subject to the
applicable terms and conditions of their providers.

Repository access does not supersede third-party
data licensing or redistribution restrictions.

## 10. Additional Documentation

- [Project architecture](01_project_architecture.md)
- [Data methodology](02_data_methodology.md)
- [Validation and quality assurance](03_validation_and_quality.md)

