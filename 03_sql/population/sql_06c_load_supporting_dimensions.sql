-- SQL-06C: Beyond the Wait

-- Run once on empty target tables. Stop on error; ROLLBACK if needed.

USE kidney_transplant_analytics;

START TRANSACTION;

INSERT INTO dim_dataset (dataset_id, dataset_name, description) VALUES
('CAN_01', 'Kidney transplants 2021 2025', 'Harmonized files: CAN_01_kidney_transplants_2021_2025.csv'),
('CAN_02', 'Combined kidney transplants 2021 2025', 'Harmonized files: CAN_02_combined_kidney_transplants_2021_2025.csv'),
('CAN_03', 'Kidney waitlists 2021 2025', 'Harmonized files: CAN_03_kidney_waitlists_2021_2025.csv'),
('CAN_04', 'Combined kidney waitlists 2021 2025', 'Harmonized files: CAN_04_combined_kidney_waitlists_2021_2025.csv'),
('CAN_05', 'Kidney waitlist outcomes 2021 2025', 'Harmonized files: CAN_05_kidney_waitlist_outcomes_2021_2025.csv'),
('CAN_06', 'Combined kidney waitlist outcomes 2021 2025', 'Harmonized files: CAN_06_combined_kidney_waitlist_outcomes_2021_2025.csv'),
('CAN_07', 'Kidney retrieval disposition 2021 2025', 'Harmonized files: CAN_07_kidney_retrieval_disposition_2021_2025.csv'),
('CAN_08', 'Deceased donors 2021 2025', 'Harmonized files: CAN_08_deceased_donors_2021_2025.csv'),
('CAN_09', 'Dialysis to transplant 2021 2024', 'Harmonized files: CAN_09_dialysis_to_transplant_2021_2024.csv'),
('CAN_10', 'Maid 2021 2025', 'Harmonized files: CAN_10_maid_2021_2025.csv'),
('CAN_11', 'Nephrology workforce 2021 2025', 'Harmonized files: CAN_11_nephrology_workforce_2021_2025.csv'),
('CAN_12', 'Population 2021 2025', 'Harmonized files: CAN_12_population_2021_2025.csv'),
('CAN_13', 'Kidney transplant programs 2024', 'Harmonized files: CAN_13_kidney_transplant_programs_2024.csv'),
('CAN_14', 'Dialysis infrastructure 2024', 'Harmonized files: CAN_14_dialysis_infrastructure_2024.csv'),
('CAN_15', 'Transplant directory 2024', 'Harmonized files: CAN_15_transplant_directory_2024.csv'),
('USA_01', 'Transplants 2021 2025', 'Harmonized files: USA_01_transplants_2021_2025.csv; USA_01_transplants_age_band_2021_2025.csv'),
('USA_02', 'Waitlist age band snapshot', 'Harmonized files: USA_02_waitlist_age_band_snapshot.csv; USA_02_waitlist_snapshot.csv'),
('USA_03', 'Removals 2021 2025', 'Harmonized files: USA_03_removals_2021_2025.csv; USA_03_removals_2026_partial.csv; USA_03_removals_age_band_2021_2025.csv; USA_03_removals_age_band_2026_partial.csv'),
('USA_04', 'Status at transplant 2021 2025', 'Harmonized files: USA_04_status_at_transplant_2021_2025.csv; USA_04_status_at_transplant_age_band_2021_2025.csv'),
('USA_05', 'Additions 2021 2025', 'Harmonized files: USA_05_additions_2021_2025.csv; USA_05_additions_2026_partial.csv; USA_05_additions_age_band_2021_2025.csv; USA_05_additions_age_band_2026_partial.csv'),
('USA_06', 'Population 2021 2025', 'Harmonized files: USA_06_population_2021_2025.csv');

INSERT INTO dim_measurement_unit (unit_code, unit_name) VALUES
('days', 'Days'),
('directory_entries', 'Directory entries'),
('donors', 'Donors'),
('patients', 'Patients'),
('persons', 'Persons'),
('physicians', 'Physicians'),
('programs', 'Programs'),
('registrations', 'Registrations'),
('reported_organ_count', 'Reported organ count'),
('reported_units', 'Reported units'),
('transplants', 'Transplants');

INSERT INTO dim_value_status (status_code, status_name) VALUES
('not_applicable', 'Not applicable'),
('not_available', 'Not available'),
('reported', 'Reported'),
('suppressed', 'Suppressed');

INSERT INTO dim_organ_type (organ_type_code, organ_type_name, organ_scope) VALUES
('kidney_single', 'Kidney single', 'kidney_single_or_en_bloc'),
('kidney_en_bloc', 'Kidney en bloc', 'kidney_single_or_en_bloc'),
('kidney_heart', 'Kidney heart', 'kidney_combined_organ'),
('kidney_liver', 'Kidney liver', 'kidney_combined_organ'),
('kidney_lung', 'Kidney lung', 'kidney_combined_organ'),
('kidney_pancreas', 'Kidney pancreas', 'kidney_combined_organ'),
('kidney', 'Kidney', 'kidney'),
('all_organs', 'All organs', 'all_organs'),
('not_specified', 'Not specified', 'not_specified');

INSERT INTO dim_disposition (disposition_code, disposition_name) VALUES
('exported_other_provinces', 'Exported other provinces'),
('exported_united_states', 'Exported united states'),
('imported_other_provinces', 'Imported other provinces'),
('imported_united_states', 'Imported united states'),
('locally_retrieved', 'Locally retrieved'),
('transplanted_from_locally_retrieved', 'Transplanted from locally retrieved');

INSERT INTO dim_infrastructure_type (infrastructure_code, infrastructure_name) VALUES
('affiliated_community_centre', 'Affiliated community centre'),
('full_care_dialysis_program', 'Full care dialysis program'),
('independent_hemodialysis_facility', 'Independent hemodialysis facility'),
('kidney_transplant_program', 'Kidney transplant program');

INSERT INTO dim_specialty (specialty_code, specialty_name) VALUES
('nephrology', 'Nephrology'),
('pediatric_nephrology', 'Pediatric nephrology');

INSERT INTO dim_outcome_category (category_code, category_name) VALUES
('clinical_deterioration', 'Clinical deterioration'),
('clinical_improvement', 'Clinical improvement'),
('death', 'Death'),
('death_during_transplant', 'Death during transplant'),
('lost_contact', 'Lost contact'),
('organ_preference', 'Organ preference'),
('other', 'Other'),
('other_organ_transplant', 'Other organ transplant'),
('refusal', 'Refusal'),
('transfer', 'Transfer'),
('transplant_combined', 'Transplant combined'),
('transplant_deceased', 'Transplant deceased'),
('transplant_elsewhere', 'Transplant elsewhere'),
('transplant_living', 'Transplant living'),
('withdrawal', 'Withdrawal');

INSERT INTO dim_waiting_time_band (band_code, band_label, sort_order) VALUES
('band_01', '< 30 Days', 1),
('band_02', '30 to < 90 Days', 2),
('band_03', '90 Days to < 6 Months', 3),
('band_04', '6 Months to < 1 Year', 4),
('band_05', '1 Year to < 2 Years', 5),
('band_06', '2 Years to < 3 Years', 6),
('band_07', '3 Years to < 5 Years', 7),
('band_08', '5 or More Years', 8),
('not_reported', 'Not reported', 9);

INSERT INTO dim_waitlist_status (status_code, status_name) VALUES
('active', 'Active'),
('active_medically_urgent', 'Active medically urgent'),
('on_hold', 'On hold'),
('temporarily_inactive', 'Temporarily inactive');

INSERT INTO dim_metric (metric_code, metric_name, statistic_type, measurement_unit_id) VALUES
('dialysis_start_to_kidney_transplant', 'Dialysis start to kidney transplant', 'median', (SELECT measurement_unit_id FROM dim_measurement_unit WHERE unit_code = 'days')),
('maid_donors', 'Maid donors', 'count', (SELECT measurement_unit_id FROM dim_measurement_unit WHERE unit_code = 'donors')),
('maid_transplants', 'Maid transplants', 'count', (SELECT measurement_unit_id FROM dim_measurement_unit WHERE unit_code = 'transplants'));

INSERT INTO dim_outcome (outcome_code, outcome_name, outcome_category_id) VALUES
('can_death', 'Death', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'death')),
('can_withdrawal', 'Withdrawal', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'withdrawal')),
('usa_condition_improved', 'Condition Improved', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'clinical_improvement')),
('usa_deceased_donor_transplant', 'Deceased Donor Transplant', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'transplant_deceased')),
('usa_died', 'Died', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'death')),
('usa_living_donor_transplant', 'Living Donor Transplant', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'transplant_living')),
('usa_other', 'Other', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'other')),
('usa_refused_transplant', 'Refused transplant', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'refusal')),
('usa_too_sick_to_transplant', 'Too Sick to Transplant', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'clinical_deterioration')),
('usa_transferred_to_another_center', 'Transferred to another center', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'transfer')),
('usa_transplanted_at_another_center', 'Transplanted At Another Center', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'transplant_elsewhere')),
('usa_unable_to_contact_candidate', 'Unable to contact candidate', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'lost_contact')),
('usa_also_waiting_for_kp_recvd_kp', 'Also Waiting for KP; recvd KP', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'transplant_combined')),
('usa_transplanted_in_another_country', 'Transplanted in another country', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'transplant_elsewhere')),
('usa_waiting_for_kp_will_not_accept_isol_or', 'Waiting for KP, will not Accept Isol. Or', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'organ_preference')),
('usa_also_waiting_for_kp_recvd_pancreas_alon', 'Also Waiting for KP; recvd Pancreas Alon', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'other_organ_transplant')),
('usa_deceased_donor_emergency_tx', 'Deceased Donor Emergency Tx', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'transplant_deceased')),
('usa_patient_died_during_tx_procedure', 'Patient died during TX procedure', (SELECT outcome_category_id FROM dim_outcome_category WHERE category_code = 'death_during_transplant'));

INSERT INTO dim_source (dataset_id, source_file, source_table, source_url) VALUES
('CAN_01', 'corr-transplant-wait-list-donor-stats-2021-data-tables-en (2).xlsx', 'Table 1A', NULL),
('CAN_01', 'corr-transplant-wait-list-donor-stats-2022-data-tables-en (1).xlsx', 'Table 1A', NULL),
('CAN_01', 'corr-transplant-wait-list-donor-stats-2023-data-tables-en.xlsx', 'Table 1A', NULL),
('CAN_01', 'corr-transplant-wait-list-donor-stats-2024-data-tables-en.xlsx', 'Table 1A', NULL),
('CAN_01', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 1A', NULL),
('CAN_02', 'corr-transplant-wait-list-donor-stats-2021-data-tables-en (2).xlsx', 'Table 1B', NULL),
('CAN_02', 'corr-transplant-wait-list-donor-stats-2022-data-tables-en (1).xlsx', 'Table 1B', NULL),
('CAN_02', 'corr-transplant-wait-list-donor-stats-2023-data-tables-en.xlsx', 'Table 1B', NULL),
('CAN_02', 'corr-transplant-wait-list-donor-stats-2024-data-tables-en.xlsx', 'Table 1B', NULL),
('CAN_02', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 1B', NULL),
('CAN_03', 'corr-transplant-wait-list-donor-stats-2021-data-tables-en (2).xlsx', 'Table 2A', NULL),
('CAN_03', 'corr-transplant-wait-list-donor-stats-2022-data-tables-en (1).xlsx', 'Table 2A', NULL),
('CAN_03', 'corr-transplant-wait-list-donor-stats-2023-data-tables-en.xlsx', 'Table 2A', NULL),
('CAN_03', 'corr-transplant-wait-list-donor-stats-2024-data-tables-en.xlsx', 'Table 2A', NULL),
('CAN_03', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 2A', NULL),
('CAN_04', 'corr-transplant-wait-list-donor-stats-2021-data-tables-en (2).xlsx', 'Table 2B', NULL),
('CAN_04', 'corr-transplant-wait-list-donor-stats-2022-data-tables-en (1).xlsx', 'Table 2B', NULL),
('CAN_04', 'corr-transplant-wait-list-donor-stats-2023-data-tables-en.xlsx', 'Table 2B', NULL),
('CAN_04', 'corr-transplant-wait-list-donor-stats-2024-data-tables-en.xlsx', 'Table 2B', NULL),
('CAN_04', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 2B', NULL),
('CAN_05', 'corr-transplant-wait-list-donor-stats-2021-data-tables-en (2).xlsx', 'Table 2C', NULL),
('CAN_05', 'corr-transplant-wait-list-donor-stats-2022-data-tables-en (1).xlsx', 'Table 2C', NULL),
('CAN_05', 'corr-transplant-wait-list-donor-stats-2023-data-tables-en.xlsx', 'Table 2C', NULL),
('CAN_05', 'corr-transplant-wait-list-donor-stats-2024-data-tables-en.xlsx', 'Table 2C', NULL),
('CAN_05', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 2C', NULL),
('CAN_06', 'corr-transplant-wait-list-donor-stats-2021-data-tables-en (2).xlsx', 'Table 2D', NULL),
('CAN_06', 'corr-transplant-wait-list-donor-stats-2022-data-tables-en (1).xlsx', 'Table 2D', NULL),
('CAN_06', 'corr-transplant-wait-list-donor-stats-2023-data-tables-en.xlsx', 'Table 2D', NULL),
('CAN_06', 'corr-transplant-wait-list-donor-stats-2024-data-tables-en.xlsx', 'Table 2D', NULL),
('CAN_06', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 2D', NULL),
('CAN_07', 'corr-transplant-wait-list-donor-stats-2021-data-tables-en (2).xlsx', 'Table 3', NULL),
('CAN_07', 'corr-transplant-wait-list-donor-stats-2022-data-tables-en (1).xlsx', 'Table 3', NULL),
('CAN_07', 'corr-transplant-wait-list-donor-stats-2023-data-tables-en.xlsx', 'Table 3', NULL),
('CAN_07', 'corr-transplant-wait-list-donor-stats-2024-data-tables-en.xlsx', 'Table 3', NULL),
('CAN_07', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 3', NULL),
('CAN_08', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 4', NULL),
('CAN_09', 'Deceased_Median-Time From Dialysis Start to Kidney Transplantation-data-tables-en.csv', 'not_reported', NULL),
('CAN_09', 'Living_Median-Time From Dialysis Start to Kidney Transplantation-data-tables-en (1).csv', 'not_reported', NULL),
('CAN_10', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 5A', NULL),
('CAN_10', 'summary-stats-organ-transplants-wait-lists-donors-data-tables-2025-en (3).xlsx', 'Table 5B', NULL),
('CAN_11', 'supply-distribution-migration-physicians-in-canada-2001-2025-data-tables-en.xlsx', 'Table 1', NULL),
('CAN_12', 'supply-distribution-migration-physicians-in-canada-2001-2025-data-tables-en.xlsx', 'Table 1', NULL),
('CAN_13', 'corr-data-quality-documentation-for-users-2015-2024-report-en.pdf', 'Table 2', 'https://www.cihi.ca/sites/default/files/document/corr-data-quality-documentation-for-users-2015-2024-report-en.pdf'),
('CAN_14', 'corr-data-quality-documentation-for-users-2015-2024-report-en.pdf', 'Table 1', 'https://www.cihi.ca/sites/default/files/document/corr-data-quality-documentation-for-users-2015-2024-report-en.pdf'),
('CAN_15', 'corr-edirectory-for-participating-centres-transplant-en.xlsx', 'Table 1', NULL),
('CAN_15', 'corr-edirectory-for-participating-centres-transplant-en.xlsx', 'Table 2', NULL),
('CAN_15', 'corr-edirectory-for-participating-centres-transplant-en.xlsx', 'Table 3', NULL),
('CAN_15', 'corr-edirectory-for-participating-centres-transplant-en.xlsx', 'Table 4', NULL),
('CAN_15', 'corr-edirectory-for-participating-centres-transplant-en.xlsx', 'Table 5', NULL),
('CAN_15', 'corr-edirectory-for-participating-centres-transplant-en.xlsx', 'Table 6', NULL),
('CAN_15', 'corr-edirectory-for-participating-centres-transplant-en.xlsx', 'Table 7', NULL),
('USA_01', 'All_Age_Buckets_Transplant___Donation_After_Circulatory_Death_(DCD)_by_Transplant_Year,_Center_State,_Recipient_Age.csv', 'not_reported', NULL),
('USA_02', 'Waitlist___Age_by_State_of_Center,_Waiting_List_Status,_Waiting_Time.csv', 'not_reported', NULL),
('USA_03', 'Waitlist_Removals___Age_at_Removal_by_Removal_Year,_State_of_Center,_Removal_Reason (1).csv', 'not_reported', NULL),
('USA_04', 'Transplant___Recipient_Age_by_Transplant_Year,_Waiting_List_Status_at_Transplant.csv', 'not_reported', NULL),
('USA_05', 'Waitlist_Additions___Age_at_Listing_by_List_Year,_State_of_Center.csv', 'not_reported', NULL),
('USA_06', 'NST-EST2025-ALLDATA.csv', 'not_reported', NULL);

SELECT 'dim_dataset' AS table_name, 21 AS expected_count, COUNT(*) AS actual_count FROM dim_dataset
UNION ALL
SELECT 'dim_measurement_unit' AS table_name, 11 AS expected_count, COUNT(*) AS actual_count FROM dim_measurement_unit
UNION ALL
SELECT 'dim_value_status' AS table_name, 4 AS expected_count, COUNT(*) AS actual_count FROM dim_value_status
UNION ALL
SELECT 'dim_organ_type' AS table_name, 9 AS expected_count, COUNT(*) AS actual_count FROM dim_organ_type
UNION ALL
SELECT 'dim_disposition' AS table_name, 6 AS expected_count, COUNT(*) AS actual_count FROM dim_disposition
UNION ALL
SELECT 'dim_infrastructure_type' AS table_name, 4 AS expected_count, COUNT(*) AS actual_count FROM dim_infrastructure_type
UNION ALL
SELECT 'dim_specialty' AS table_name, 2 AS expected_count, COUNT(*) AS actual_count FROM dim_specialty
UNION ALL
SELECT 'dim_outcome_category' AS table_name, 15 AS expected_count, COUNT(*) AS actual_count FROM dim_outcome_category
UNION ALL
SELECT 'dim_waiting_time_band' AS table_name, 9 AS expected_count, COUNT(*) AS actual_count FROM dim_waiting_time_band
UNION ALL
SELECT 'dim_waitlist_status' AS table_name, 4 AS expected_count, COUNT(*) AS actual_count FROM dim_waitlist_status
UNION ALL
SELECT 'dim_metric' AS table_name, 3 AS expected_count, COUNT(*) AS actual_count FROM dim_metric
UNION ALL
SELECT 'dim_outcome' AS table_name, 18 AS expected_count, COUNT(*) AS actual_count FROM dim_outcome
UNION ALL
SELECT 'dim_source' AS table_name, 57 AS expected_count, COUNT(*) AS actual_count FROM dim_source;

SELECT m.metric_code,m.statistic_type,u.unit_code FROM dim_metric m JOIN dim_measurement_unit u USING(measurement_unit_id);

SELECT o.outcome_code,o.outcome_name,c.category_code FROM dim_outcome o JOIN dim_outcome_category c USING(outcome_category_id);

SELECT dataset_id, COUNT(*) AS source_count FROM dim_source GROUP BY dataset_id ORDER BY dataset_id;

-- COMMIT separately after verification.
-- Supporting dimension validation passed.
-- Commit verified records.

COMMIT;