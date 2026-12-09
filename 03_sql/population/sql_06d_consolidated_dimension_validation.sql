USE kidney_transplant_analytics;

-- SQL-06D: Consolidated Dimension Validation
-- Chunk 1: Dimension record counts

WITH dimension_counts AS (
    SELECT 'dim_country' AS table_name, 2 AS expected_count, COUNT(*) AS actual_count FROM dim_country
    UNION ALL
    SELECT 'dim_age_classification', 4, COUNT(*) FROM dim_age_classification
    UNION ALL
    SELECT 'dim_age_basis', 7, COUNT(*) FROM dim_age_basis
    UNION ALL
    SELECT 'dim_donor_type', 2, COUNT(*) FROM dim_donor_type
    UNION ALL
    SELECT 'dim_geography_basis', 9, COUNT(*) FROM dim_geography_basis
    UNION ALL
    SELECT 'dim_age_group', 12, COUNT(*) FROM dim_age_group
    UNION ALL
    SELECT 'dim_donor_subtype', 5, COUNT(*) FROM dim_donor_subtype
    UNION ALL
    SELECT 'dim_geography', 70, COUNT(*) FROM dim_geography
    UNION ALL
    SELECT 'dim_period', 24, COUNT(*) FROM dim_period
    UNION ALL
    SELECT 'dim_dataset', 21, COUNT(*) FROM dim_dataset
    UNION ALL
    SELECT 'dim_measurement_unit', 11, COUNT(*) FROM dim_measurement_unit
    UNION ALL
    SELECT 'dim_value_status', 4, COUNT(*) FROM dim_value_status
    UNION ALL
    SELECT 'dim_organ_type', 9, COUNT(*) FROM dim_organ_type
    UNION ALL
    SELECT 'dim_disposition', 6, COUNT(*) FROM dim_disposition
    UNION ALL
    SELECT 'dim_infrastructure_type', 4, COUNT(*) FROM dim_infrastructure_type
    UNION ALL
    SELECT 'dim_specialty', 2, COUNT(*) FROM dim_specialty
    UNION ALL
    SELECT 'dim_outcome_category', 15, COUNT(*) FROM dim_outcome_category
    UNION ALL
    SELECT 'dim_waiting_time_band', 9, COUNT(*) FROM dim_waiting_time_band
    UNION ALL
    SELECT 'dim_waitlist_status', 4, COUNT(*) FROM dim_waitlist_status
    UNION ALL
    SELECT 'dim_metric', 3, COUNT(*) FROM dim_metric
    UNION ALL
    SELECT 'dim_outcome', 18, COUNT(*) FROM dim_outcome
    UNION ALL
    SELECT 'dim_source', 57, COUNT(*) FROM dim_source
)
SELECT *,
    CASE
        WHEN expected_count = actual_count THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM dimension_counts
ORDER BY table_name;


-- Chunk 2: Total dimension population

WITH totals AS (
    SELECT
        (SELECT COUNT(*) FROM dim_country)
        + (SELECT COUNT(*) FROM dim_age_classification)
        + (SELECT COUNT(*) FROM dim_age_basis)
        + (SELECT COUNT(*) FROM dim_donor_type)
        + (SELECT COUNT(*) FROM dim_geography_basis)
        + (SELECT COUNT(*) FROM dim_age_group)
        + (SELECT COUNT(*) FROM dim_donor_subtype)
        + (SELECT COUNT(*) FROM dim_geography)
        + (SELECT COUNT(*) FROM dim_period)
        + (SELECT COUNT(*) FROM dim_dataset)
        + (SELECT COUNT(*) FROM dim_measurement_unit)
        + (SELECT COUNT(*) FROM dim_value_status)
        + (SELECT COUNT(*) FROM dim_organ_type)
        + (SELECT COUNT(*) FROM dim_disposition)
        + (SELECT COUNT(*) FROM dim_infrastructure_type)
        + (SELECT COUNT(*) FROM dim_specialty)
        + (SELECT COUNT(*) FROM dim_outcome_category)
        + (SELECT COUNT(*) FROM dim_waiting_time_band)
        + (SELECT COUNT(*) FROM dim_waitlist_status)
        + (SELECT COUNT(*) FROM dim_metric)
        + (SELECT COUNT(*) FROM dim_outcome)
        + (SELECT COUNT(*) FROM dim_source)
        AS actual_count
)
SELECT
    298 AS expected_count,
    actual_count,
    CASE
        WHEN actual_count = 298 THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM totals;



-- Chunk 3: Dimension referential integrity

WITH orphan_checks AS (
    SELECT
        'Age Group -> Age Classification' AS relationship,
        COUNT(*) AS orphan_count
    FROM dim_age_group a
    LEFT JOIN dim_age_classification c
        ON a.age_classification_id = c.age_classification_id
    WHERE c.age_classification_id IS NULL

    UNION ALL

    SELECT
        'Donor Subtype -> Donor Type',
        COUNT(*)
    FROM dim_donor_subtype s
    LEFT JOIN dim_donor_type t
        ON s.donor_type_id = t.donor_type_id
    WHERE t.donor_type_id IS NULL

    UNION ALL

    SELECT
        'Geography -> Country',
        COUNT(*)
    FROM dim_geography g
    LEFT JOIN dim_country c
        ON g.country_code = c.country_code
    WHERE c.country_code IS NULL

    UNION ALL

    SELECT
        'Metric -> Measurement Unit',
        COUNT(*)
    FROM dim_metric m
    LEFT JOIN dim_measurement_unit u
        ON m.measurement_unit_id = u.measurement_unit_id
    WHERE u.measurement_unit_id IS NULL

    UNION ALL

    SELECT
        'Outcome -> Outcome Category',
        COUNT(*)
    FROM dim_outcome o
    LEFT JOIN dim_outcome_category c
        ON o.outcome_category_id = c.outcome_category_id
    WHERE c.outcome_category_id IS NULL

    UNION ALL

    SELECT
        'Source -> Dataset',
        COUNT(*)
    FROM dim_source s
    LEFT JOIN dim_dataset d
        ON s.dataset_id = d.dataset_id
    WHERE d.dataset_id IS NULL
)
SELECT *,
    CASE
        WHEN orphan_count = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM orphan_checks;



-- Chunk 4: Fact table readiness

WITH fact_counts AS (
    SELECT 'fact_waitlist_snapshot' AS table_name, COUNT(*) AS record_count FROM fact_waitlist_snapshot
    UNION ALL
    SELECT 'fact_waitlist_addition', COUNT(*) FROM fact_waitlist_addition
    UNION ALL
    SELECT 'fact_transplant', COUNT(*) FROM fact_transplant
    UNION ALL
    SELECT 'fact_deceased_donor', COUNT(*) FROM fact_deceased_donor
    UNION ALL
    SELECT 'fact_organ_disposition', COUNT(*) FROM fact_organ_disposition
    UNION ALL
    SELECT 'fact_maid_activity', COUNT(*) FROM fact_maid_activity
    UNION ALL
    SELECT 'fact_population', COUNT(*) FROM fact_population
    UNION ALL
    SELECT 'fact_nephrology_workforce', COUNT(*) FROM fact_nephrology_workforce
    UNION ALL
    SELECT 'fact_healthcare_infrastructure', COUNT(*) FROM fact_healthcare_infrastructure
    UNION ALL
    SELECT 'fact_transplant_facility', COUNT(*) FROM fact_transplant_facility
    UNION ALL
    SELECT 'fact_status_at_transplant', COUNT(*) FROM fact_status_at_transplant
    UNION ALL
    SELECT 'fact_wait_duration', COUNT(*) FROM fact_wait_duration
    UNION ALL
    SELECT 'fact_waitlist_outcome', COUNT(*) FROM fact_waitlist_outcome
)
SELECT *,
    CASE
        WHEN record_count = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM fact_counts
ORDER BY table_name;
