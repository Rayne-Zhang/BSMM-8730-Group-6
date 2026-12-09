# Data Validation and Quality Assurance

## 1. Validation Framework

The project employed multiple stages of quality
assurance covering source data preparation,
harmonization, database integration and analytical
verification.

Validation was designed to assess:

- Structural consistency
- Data completeness
- Referential integrity
- Record uniqueness
- Source reconciliation
- Aggregation integrity
- Analytical consistency
- Reporting comparability

## 2. Data Preparation Validation

Country-specific validation was performed before
cross-country integration.

The QA04 integration package preserves the outputs
of earlier reconciliation exercises, structural
audits and harmonization checks.

Supporting evidence:

- [Data preparation validation](../01_data/validation/)
- [QA04 integration audit](../01_data/validation/QA_04_integration_audit.csv)
- [Comparability matrix](../01_data/documentation/comparability_matrix.csv)
- [KPI rules](../01_data/documentation/kpi_rules.csv)

## 3. Final Database Audit

The final database audit was organized into
the following verification stages.

| Audit | Purpose |
|---|---|
| SQL-08A | Database structure and record counts |
| SQL-08B | Constraints and referential integrity |
| SQL-08C | Missing values and domain integrity |
| SQL-08D | Uniqueness and aggregation integrity |
| SQL-08E | Dataset coverage and source traceability |

### 3.1 Structural Verification

| Component | Verified Count |
|---|---:|
| Total database tables | 35 |
| Dimension tables | 22 |
| Fact tables | 13 |
| Dimension records | 298 |
| Fact records | 50,908 |
| Total database records | 51,206 |
| Integrated datasets | 21 |
| Source metadata records | 57 |

### 3.2 Referential Integrity

| Constraint Type | Count |
|---|---:|
| Primary keys | 35 |
| Foreign keys | 107 |
| Unique constraints | 34 |
| Check constraints | 5 |
| Total constraints | 181 |

Foreign key enforcement was enabled at both
session and global levels during the final audit.

Referential integrity checks identified zero
orphan records.

### 3.3 Missing Values and Domain Integrity

Missing and suppressed observations were preserved
using explicit value-status classifications rather
than being automatically replaced with zeros.

| Non-reported Value Classification | Records |
|---|---:|
| Not applicable | 160 |
| Unavailable | 4 |
| Suppressed | 8 |
| Total | 172 |

These records represent documented data conditions
rather than unexplained database errors.

The audit identified:

- Zero unexpected reported numeric NULL values
- Zero numeric values in non-reported observations
- Zero negative values in audited numeric measures

Non-numeric facility directory records were treated
according to their respective table structure.

### 3.4 Uniqueness and Aggregation Integrity

All 13 fact tables were assessed against their
defined record-level uniqueness criteria.

No duplicate fact records were identified under
the audited unique-key definitions.

Aggregation checks addressed:

- National versus subnational reporting levels
- Broad versus detailed age classifications
- Country-specific reporting grains
- Kidney-only versus combined-organ transplantation
- Consistency between overlapping US age classifications

Alternative reporting grains were not treated
as additive observations.

### 3.5 Source Traceability

| Component | Count |
|---|---:|
| Integrated datasets | 21 |
| Source metadata records | 57 |
| Canadian fact records | 2,926 |
| US fact records | 47,982 |
| Total fact records | 50,908 |
| Reporting period records | 24 |

All 21 datasets and 57 source records were
represented in the populated database.

Source filenames and source table identifiers
were retained to support traceability.

## 4. Analytical Layer Verification

The analytical implementation comprises 42 queries
and 42 corresponding SQL views.

| Analytical Domain | Views |
|---|---:|
| Demand | 9 |
| Supply | 10 |
| Healthcare capacity | 8 |
| Patient outcomes | 10 |
| Strategic integration | 5 |
| Total | 42 |

The view creation process was organized into
five analytical groups and seven SQL scripts.

The final implementation confirmed the presence
of all 42 analytical views.

Analytical verification included checks of
population-adjusted rates, donor classifications,
reporting periods and aggregation logic.

The Power BI reporting layer consumes selected
analytical views rather than independently
reconstructing the entire SQL analytical layer.

## 5. Validation Summary

| Verification Area | Result |
|---|---|
| Database structure | 35 tables confirmed |
| Record inventory | 51,206 records confirmed |
| Referential integrity | Zero orphan records |
| Fact uniqueness | Zero duplicate keys |
| Numeric domain integrity | Zero negative values identified |
| Missing-value treatment | 172 classified non-reported values |
| Dataset coverage | 21 datasets represented |
| Source coverage | 57 source records represented |
| Analytical view inventory | 42 views confirmed |

## 6. Outstanding Limitations

Successful structural and integrity validation
does not establish that every original source
observation is independently accurate.

The final metadata audit identified:

- 55 source records without populated source URLs
- 57 source records without publication dates
- 21 dataset records requiring enrichment of
  reporting definitions and comparability notes

These limitations are retained transparently as
opportunities for future metadata enrichment.

Additional limitations include:

- Differences in national reporting definitions
- Incomplete geographic coverage for some measures
- Suppressed and unavailable observations
- Different reporting periods across datasets
- Aggregate rather than patient-level data
- Inability to establish causal relationships

The Canadian dialysis-to-transplant duration
measure and the supplemental US waitlist
duration snapshot are not directly comparable.

## 7. Supporting SQL Evidence

- [SQL validation scripts](../03_sql/validation/)
- [Final database audit scripts](../03_sql/validation/final_audit/)
- [Analytical queries](../03_sql/analytical_queries/)
- [Analytical view scripts](../03_sql/views/)
- [Final database backup](../02_database/backup/Beyond_the_Wait_Final_DB_20261206.sql)

## 8. Conclusion

The validation framework provides evidence of
structural consistency, referential integrity,
record uniqueness and analytical traceability
within the implemented database.

The results support descriptive and comparative
analysis within the documented methodological
and source-data limitations.
