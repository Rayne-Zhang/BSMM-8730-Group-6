# Beyond the Wait: QA-04 integration package

Working package for MySQL staging, not a final source-certified release. Study period 2021–2025; 2026 snapshot and partial-year files are supplementary.

Use data/harmonized as the staging input. Detailed and standardized age files are alternative grains, not additive. National and subnational totals are alternative aggregation levels. Original cleaned and raw files are preserved separately.

See validation/QA_04_integration_audit.csv for checks performed in this pass and outstanding issues. Prior reconciliation and source audits are retained as historical artifacts, not independently recertified here. The CIHI infrastructure PDF is not included locally. No SQL schema has been finalized.

Population: US national denominator excludes Puerto Rico; use matching procedure numerator. Missing transplant jurisdictions are not automatically zeros. Rates by treatment location are service intensity, not resident access.

Do not pool medians, add MAID donors to DCC, equate registrations with patients, or treat facility counts as operational capacity. Cross-country organ definitions remain conditional.
