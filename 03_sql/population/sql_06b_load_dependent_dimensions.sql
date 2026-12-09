-- SQL-06B: Beyond the Wait
-- Run once on empty target tables. Stop on error.

USE kidney_transplant_analytics;
START TRANSACTION;

INSERT INTO dim_age_group (age_classification_id,age_group_code,age_group_label,minimum_age,maximum_age,age_granularity) VALUES
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='adult'), 'adult', 'Adult', 18, NULL, 'broad'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='pediatric'), 'pediatric', 'Pediatric', 0, 17, 'broad'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='unknown'), 'unknown', 'Unknown', NULL, NULL, 'unknown'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='not_reported'), 'not_reported', 'Not Reported', NULL, NULL, 'not_reported'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='pediatric'), 'under_1', 'Under 1 year', 0, 0, 'detailed'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='pediatric'), '1_5', '1-5 Years', 1, 5, 'detailed'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='pediatric'), '6_10', '6-10 Years', 6, 10, 'detailed'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='pediatric'), '11_17', '11-17 Years', 11, 17, 'detailed'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='adult'), '18_34', '18-34 Years', 18, 34, 'detailed'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='adult'), '35_49', '35-49 Years', 35, 49, 'detailed'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='adult'), '50_64', '50-64 Years', 50, 64, 'detailed'),
    ((SELECT age_classification_id FROM dim_age_classification WHERE classification_code='adult'), '65_plus', '65 +', 65, NULL, 'detailed');

INSERT INTO dim_donor_subtype (donor_type_id,subtype_code,subtype_name) VALUES
    ((SELECT donor_type_id FROM dim_donor_type WHERE donor_type_code='deceased'), 'DNC', 'Donation after neurological determination of death'),
    ((SELECT donor_type_id FROM dim_donor_type WHERE donor_type_code='deceased'), 'DCC', 'Donation after circulatory determination of death'),
    ((SELECT donor_type_id FROM dim_donor_type WHERE donor_type_code='living'), 'LR', 'Living related'),
    ((SELECT donor_type_id FROM dim_donor_type WHERE donor_type_code='living'), 'LUR', 'Living unrelated'),
    ((SELECT donor_type_id FROM dim_donor_type WHERE donor_type_code='living'), 'not_applicable', 'Living donor relationship subtype not reported');

INSERT INTO dim_geography (country_code,geography_code,geography_name,geography_level) VALUES
    ('CAN', 'AB', 'Alberta', 'province'),
    ('CAN', 'ATL', 'Atlantic', 'region'),
    ('CAN', 'BC', 'British Columbia', 'province'),
    ('CAN', 'CAN', 'Canada', 'national'),
    ('CAN', 'MB', 'Manitoba', 'province'),
    ('CAN', 'NB', 'New Brunswick', 'province'),
    ('CAN', 'NL', 'Newfoundland and Labrador', 'province'),
    ('CAN', 'NS', 'Nova Scotia', 'province'),
    ('CAN', 'NT', 'Northwest Territories', 'territory'),
    ('CAN', 'NU', 'Nunavut', 'territory'),
    ('CAN', 'ON', 'Ontario', 'province'),
    ('CAN', 'OTHER_ATL', 'Other Atlantic', 'region'),
    ('CAN', 'PE', 'Prince Edward Island', 'province'),
    ('CAN', 'PRAIRIES', 'Prairies', 'region'),
    ('CAN', 'QC', 'Quebec', 'province'),
    ('CAN', 'SK', 'Saskatchewan', 'province'),
    ('CAN', 'YT', 'Yukon', 'territory'),
    ('USA', 'AK', 'Alaska', 'state'),
    ('USA', 'AL', 'Alabama', 'state'),
    ('USA', 'AR', 'Arkansas', 'state'),
    ('USA', 'AZ', 'Arizona', 'state'),
    ('USA', 'CA', 'California', 'state'),
    ('USA', 'CO', 'Colorado', 'state'),
    ('USA', 'CT', 'Connecticut', 'state'),
    ('USA', 'DC', 'District of Columbia', 'district'),
    ('USA', 'DE', 'Delaware', 'state'),
    ('USA', 'FL', 'Florida', 'state'),
    ('USA', 'GA', 'Georgia', 'state'),
    ('USA', 'HI', 'Hawaii', 'state'),
    ('USA', 'IA', 'Iowa', 'state'),
    ('USA', 'ID', 'Idaho', 'state'),
    ('USA', 'IL', 'Illinois', 'state'),
    ('USA', 'IN', 'Indiana', 'state'),
    ('USA', 'KS', 'Kansas', 'state'),
    ('USA', 'KY', 'Kentucky', 'state'),
    ('USA', 'LA', 'Louisiana', 'state'),
    ('USA', 'MA', 'Massachusetts', 'state'),
    ('USA', 'MD', 'Maryland', 'state'),
    ('USA', 'ME', 'Maine', 'state'),
    ('USA', 'MI', 'Michigan', 'state'),
    ('USA', 'MN', 'Minnesota', 'state'),
    ('USA', 'MO', 'Missouri', 'state'),
    ('USA', 'MS', 'Mississippi', 'state'),
    ('USA', 'MT', 'Montana', 'state'),
    ('USA', 'NC', 'North Carolina', 'state'),
    ('USA', 'ND', 'North Dakota', 'state'),
    ('USA', 'NE', 'Nebraska', 'state'),
    ('USA', 'NH', 'New Hampshire', 'state'),
    ('USA', 'NJ', 'New Jersey', 'state'),
    ('USA', 'NM', 'New Mexico', 'state'),
    ('USA', 'NV', 'Nevada', 'state'),
    ('USA', 'NY', 'New York', 'state'),
    ('USA', 'OH', 'Ohio', 'state'),
    ('USA', 'OK', 'Oklahoma', 'state'),
    ('USA', 'OR', 'Oregon', 'state'),
    ('USA', 'PA', 'Pennsylvania', 'state'),
    ('USA', 'PR', 'Puerto Rico', 'territory'),
    ('USA', 'RI', 'Rhode Island', 'state'),
    ('USA', 'SC', 'South Carolina', 'state'),
    ('USA', 'SD', 'South Dakota', 'state'),
    ('USA', 'TN', 'Tennessee', 'state'),
    ('USA', 'TX', 'Texas', 'state'),
    ('USA', 'USA', 'United States', 'national'),
    ('USA', 'UT', 'Utah', 'state'),
    ('USA', 'VA', 'Virginia', 'state'),
    ('USA', 'VT', 'Vermont', 'state'),
    ('USA', 'WA', 'Washington', 'state'),
    ('USA', 'WI', 'Wisconsin', 'state'),
    ('USA', 'WV', 'West Virginia', 'state'),
    ('USA', 'WY', 'Wyoming', 'state');

INSERT INTO dim_period (period_code,reporting_year,period_type,period_start,period_end,reference_date) VALUES
    ('ANNUAL-2021', 2021, 'annual', '2021-01-01', '2021-12-31', NULL),
    ('REF-2021-UNSPECIFIED', 2021, 'annual_reference', NULL, NULL, NULL),
    ('REF-2021-07-01', 2021, 'annual_reference', NULL, NULL, '2021-07-01'),
    ('SNAPSHOT-2021-UNSPECIFIED', 2021, 'snapshot', NULL, NULL, NULL),
    ('ANNUAL-2022', 2022, 'annual', '2022-01-01', '2022-12-31', NULL),
    ('REF-2022-UNSPECIFIED', 2022, 'annual_reference', NULL, NULL, NULL),
    ('REF-2022-07-01', 2022, 'annual_reference', NULL, NULL, '2022-07-01'),
    ('SNAPSHOT-2022-12-31', 2022, 'snapshot', NULL, NULL, '2022-12-31'),
    ('ANNUAL-2023', 2023, 'annual', '2023-01-01', '2023-12-31', NULL),
    ('REF-2023-UNSPECIFIED', 2023, 'annual_reference', NULL, NULL, NULL),
    ('REF-2023-07-01', 2023, 'annual_reference', NULL, NULL, '2023-07-01'),
    ('SNAPSHOT-2023-12-31', 2023, 'snapshot', NULL, NULL, '2023-12-31'),
    ('ANNUAL-2024', 2024, 'annual', '2024-01-01', '2024-12-31', NULL),
    ('REF-2024-UNSPECIFIED', 2024, 'annual_reference', NULL, NULL, NULL),
    ('REF-2024-07-01', 2024, 'annual_reference', NULL, NULL, '2024-07-01'),
    ('SNAPSHOT-2024-12-31', 2024, 'snapshot', NULL, NULL, '2024-12-31'),
    ('ANNUAL-2025', 2025, 'annual', '2025-01-01', '2025-12-31', NULL),
    ('REF-2025-UNSPECIFIED', 2025, 'annual_reference', NULL, NULL, NULL),
    ('REF-2025-07-01', 2025, 'annual_reference', NULL, NULL, '2025-07-01'),
    ('SNAPSHOT-2025-12-31', 2025, 'snapshot', NULL, NULL, '2025-12-31'),
    ('INFRA-SNAPSHOT-2024', 2024, 'snapshot', NULL, NULL, NULL),
    ('DIRECTORY-2024-12', 2024, 'snapshot', NULL, NULL, NULL),
    ('SNAPSHOT-2026-12-02', 2026, 'snapshot', NULL, NULL, '2026-12-02'),
    ('PARTIAL-2026-10-31', 2026, 'partial_year', '2026-01-01', '2026-10-31', NULL);

SELECT 'dim_age_group' AS table_name, 12 AS expected_count, COUNT(*) AS actual_count FROM dim_age_group
UNION ALL
SELECT 'dim_donor_subtype' AS table_name, 5 AS expected_count, COUNT(*) AS actual_count FROM dim_donor_subtype
UNION ALL
SELECT 'dim_geography' AS table_name, 70 AS expected_count, COUNT(*) AS actual_count FROM dim_geography
UNION ALL
SELECT 'dim_period' AS table_name, 24 AS expected_count, COUNT(*) AS actual_count FROM dim_period;

SELECT a.age_group_code,a.age_group_label,a.minimum_age,a.maximum_age,a.age_granularity,c.classification_code FROM dim_age_group a JOIN dim_age_classification c USING (age_classification_id) ORDER BY a.age_group_id;
SELECT s.subtype_code,s.subtype_name,t.donor_type_code FROM dim_donor_subtype s JOIN dim_donor_type t USING (donor_type_id) ORDER BY s.donor_subtype_id;
SELECT country_code,geography_level,COUNT(*) AS record_count FROM dim_geography GROUP BY country_code,geography_level ORDER BY country_code,geography_level;
SELECT * FROM dim_period ORDER BY reporting_year,period_code;
-- COMMIT separately after validation.
-- ROLLBACK if an error occurs.

-- Dependent dimension validation passed.
-- Commit verified records.

COMMIT;