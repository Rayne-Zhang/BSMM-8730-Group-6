# Project Architecture

## Beyond the Wait

A comparative data analytics project examining kidney
transplant accessibility in Canada and the United States
for BSMM 8730 - Data Acquisition and Management,
University of Windsor.

## 1. End-to-End Architecture

Data Acquisition
    |
    v
Data Cleaning and Harmonization
    |
    v
Data Validation and Integration
    |
    v
MySQL Relational Database
    |
    v
SQL Analytical Queries and Views
    |
    v
Power BI Semantic Model
    |
    v
Interactive Dashboards and Strategic Insights

## 2. Implementation Summary

| Component | Count |
|---|---:|
| Integrated datasets | 21 |
| Source metadata records | 57 |
| Database tables | 35 |
| Dimension tables | 22 |
| Fact tables | 13 |
| Database records | 51,206 |
| Dimension records | 298 |
| Fact records | 50,908 |
| Primary keys | 35 |
| Foreign keys | 107 |
| Unique constraints | 34 |
| Check constraints | 5 |
| Total integrity constraints | 181 |
| Analytical queries | 42 |
| SQL analytical views | 42 |
| Core Power BI dashboards | 5 |
| Supplemental dashboards | 1 |

## 3. Database Architecture

The database was implemented in MySQL 8.0 using
a normalized relational architecture designed around
Third Normal Form (3NF).

The model exhibits galaxy and snowflake characteristics,
with multiple fact tables sharing dimensions and
supporting normalized dimension relationships.

This design supports:

- Referential integrity
- Reduced data redundancy
- Consistent analytical classifications
- Explicit reporting periods and geographic definitions
- Traceability through source metadata
- Preservation of missing and suppressed values
- Integration of datasets with different reporting grains

The database is named kidney_transplant_analytics.

### Entity Relationship Diagram

- [ERD - PNG](../02_database/erd/ERD%20Diagram%20-%20png.png)
- [ERD - PDF](../02_database/erd/ERD%20Diagram%20PDF.pdf)
- [Editable MySQL Workbench Model](../02_database/erd/kidney_transplant_analytics.mwb)

### Database Implementation

- [Schema scripts](../02_database/schema/)
- [Population scripts](../03_sql/population/)
- [Complete database backup](../02_database/backup/Beyond_the_Wait_Final_DB_20261206.sql)

## 4. Analytical SQL Layer

The analytical layer comprises 42 queries and
42 corresponding views organized into five domains.

| Domain | Queries |
|---|---:|
| Demand | 9 |
| Supply | 10 |
| Healthcare capacity | 8 |
| Patient outcomes | 10 |
| Strategic integration | 5 |
| Total | 42 |

The views provide reusable analytical interfaces
between the relational database and Power BI.

Seven SQL scripts implement the 42 views.

- [Analytical queries](../03_sql/analytical_queries/)
- [View creation scripts](../03_sql/views/)

## 5. Power BI Architecture

Power BI consumes selected SQL analytical views
through a separate semantic model.

The reporting layer uses shared year and country
dimensions where appropriate, together with DAX
measures and interactive filtering.

The supplemental US waitlist snapshot is maintained
separately from the annual reporting dimensions
to preserve its distinct reporting period and grain.

### Dashboard Pages

1. Executive Overview
2. Donor Supply and Opportunities
3. Geographic Disparities and Healthcare Capacity
4. Patient Outcomes and Waiting Times
5. Strategic Opportunities
6. Supplemental US Waitlist Analysis

### Reporting Assets

- [Power BI report](../04_power_bi/report/Beyond_the_Wait.pbix)
- [Dashboard screenshots](../04_power_bi/screenshots/)
- [Semantic model documentation](../04_power_bi/semantic_model/)
- [Power BI theme](../04_power_bi/theme/)

## 6. Design Principles

- Preserve source data and transformation traceability.
- Separate data storage from analytical calculations.
- Avoid combining alternative aggregation levels.
- Distinguish missing values from reported zeros.
- Preserve country-specific reporting definitions.
- Support descriptive analysis without implying causality.
- Maintain reproducible analytical logic through SQL.

## 7. Scope and Limitations

The primary study period is 2021-2025.

Canadian dialysis-to-transplant duration data cover
2021-2024, excluding Quebec.

The December 2026 US waitlist snapshot is supplemental
and is not directly comparable with Canadian median
dialysis-to-transplant duration.

Database integrity validation does not constitute
independent certification of all original source data.
