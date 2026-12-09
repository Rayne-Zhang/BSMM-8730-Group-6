
USE kidney_transplant_analytics;

-- =====================================================
-- SQL-04D: ANALYTICAL INTEGRITY AUDIT
-- Beyond the Wait
-- =====================================================


-- RESULT 1: Analytical dimension coverage
-- Identify which analytical dimensions each fact supports.

SELECT
    TABLE_NAME,

    MAX(COLUMN_NAME = 'period_id')
        AS has_period,

    MAX(COLUMN_NAME = 'geography_id')
        AS has_geography,

    MAX(COLUMN_NAME = 'geography_basis_id')
        AS has_geography_basis,

    MAX(COLUMN_NAME = 'age_group_id')
        AS has_age_group,

    MAX(COLUMN_NAME = 'age_basis_id')
        AS has_age_basis,

    MAX(COLUMN_NAME = 'organ_type_id')
        AS has_organ_type,

    MAX(COLUMN_NAME = 'donor_subtype_id')
        AS has_donor_subtype,

    MAX(COLUMN_NAME = 'donor_type_id')
        AS has_donor_type,

    MAX(COLUMN_NAME = 'source_id')
        AS has_source,

    MAX(COLUMN_NAME = 'value_status_id')
        AS has_value_status

FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND LEFT(TABLE_NAME, 5) = 'fact_'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;


-- RESULT 2: Measurement unit coverage
-- Distinguish explicit units, metric-defined units
-- and units implied by the measurement column.

SELECT
    TABLE_NAME,

    CASE
        WHEN MAX(COLUMN_NAME = 'measurement_unit_id') = 1
            THEN 'Explicit measurement unit'

        WHEN MAX(COLUMN_NAME = 'metric_id') = 1
            THEN 'Unit inherited from metric'

        ELSE 'Implicit or non-numeric'
    END AS measurement_unit_method

FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND LEFT(TABLE_NAME, 5) = 'fact_'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;


-- RESULT 3: Source traceability coverage

SELECT
    TABLE_NAME,

    MAX(COLUMN_NAME = 'source_id')
        AS has_source_id,

    MAX(COLUMN_NAME = 'source_row')
        AS has_source_row,

    MAX(COLUMN_NAME = 'source_cell')
        AS has_source_cell

FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND LEFT(TABLE_NAME, 5) = 'fact_'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;


-- RESULT 4: Source identifiers in unique keys

SELECT
    TABLE_NAME,
    INDEX_NAME,

    MAX(COLUMN_NAME = 'source_id')
        AS source_in_unique_key,

    GROUP_CONCAT(
        COLUMN_NAME
        ORDER BY SEQ_IN_INDEX
        SEPARATOR ', '
    ) AS observation_key

FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND LEFT(TABLE_NAME, 5) = 'fact_'
    AND NON_UNIQUE = 0
    AND INDEX_NAME <> 'PRIMARY'
GROUP BY TABLE_NAME, INDEX_NAME
ORDER BY TABLE_NAME;


-- RESULT 5: Temporal and classification attributes

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    COLUMN_TYPE,
    IS_NULLABLE

FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_NAME IN (
        'dim_period',
        'dim_geography',
        'dim_age_group',
        'dim_organ_type',
        'dim_metric',
        'dim_value_status',
        'dim_waiting_time_band'
    )
ORDER BY TABLE_NAME, ORDINAL_POSITION;


-- RESULT 6: Fact tables missing essential context
-- Expected: No rows

SELECT
    TABLE_NAME

FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND LEFT(TABLE_NAME, 5) = 'fact_'
GROUP BY TABLE_NAME

HAVING MAX(COLUMN_NAME = 'period_id') = 0
    OR MAX(COLUMN_NAME = 'geography_id') = 0
    OR MAX(COLUMN_NAME = 'source_id') = 0
    OR MAX(COLUMN_NAME = 'value_status_id') = 0;
