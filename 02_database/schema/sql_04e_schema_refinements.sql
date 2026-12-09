
USE kidney_transplant_analytics;

-- =====================================================
-- SQL-04E: CONSOLIDATED SCHEMA REFINEMENTS
-- Beyond the Wait
-- =====================================================


-- REFINEMENT 1
-- Align duration donor classification with CAN-09

ALTER TABLE fact_wait_duration
    DROP FOREIGN KEY fact_wait_duration_ibfk_5,
    DROP INDEX uq_wait_duration,
    CHANGE COLUMN donor_subtype_id
        donor_type_id SMALLINT UNSIGNED NOT NULL,
    ADD CONSTRAINT fk_wait_duration_donor_type
        FOREIGN KEY (donor_type_id)
        REFERENCES dim_donor_type(donor_type_id),
    ADD CONSTRAINT uq_wait_duration UNIQUE (
        period_id,
        geography_id,
        geography_basis_id,
        organ_type_id,
        donor_type_id,
        metric_id
    );


-- REFINEMENT 2
-- Improve population source traceability
-- CAN-12 and USA-06

ALTER TABLE fact_population
    ADD COLUMN source_row INT UNSIGNED NULL,
    ADD COLUMN source_cell VARCHAR(50) NULL,
    ADD COLUMN source_column VARCHAR(100) NULL;


-- REFINEMENT 3
-- Improve workforce source traceability
-- CAN-11

ALTER TABLE fact_nephrology_workforce
    ADD COLUMN source_row INT UNSIGNED NULL,
    ADD COLUMN source_cell VARCHAR(100) NULL;


-- REFINEMENT 4
-- Preserve infrastructure source page references
-- CAN-13 and CAN-14

ALTER TABLE fact_healthcare_infrastructure
    ADD COLUMN source_page SMALLINT UNSIGNED NULL,
    ADD COLUMN source_row INT UNSIGNED NULL,
    ADD COLUMN source_cell VARCHAR(50) NULL;



-- REFINEMENT 5A
-- Preserve foreign key index support

ALTER TABLE fact_transplant_facility
    ADD INDEX idx_facility_geography (geography_id);


-- REFINEMENT 5B
-- Preserve facility and administrative directory entries
-- CAN-15

ALTER TABLE fact_transplant_facility
    DROP INDEX uq_facility_directory,

    MODIFY COLUMN facility_name VARCHAR(255) NULL,

    ADD COLUMN directory_entry_id VARCHAR(50)
        NOT NULL AFTER facility_id,

    ADD COLUMN program_name VARCHAR(255)
        NULL AFTER facility_name,

    ADD COLUMN source_row INT UNSIGNED NULL,

    ADD CONSTRAINT uq_facility_directory UNIQUE (
        source_id,
        period_id,
        directory_entry_id
    );

-- REFINEMENT 6
-- Enforce valid directory entry classifications

ALTER TABLE fact_transplant_facility
    ADD CONSTRAINT chk_directory_entry_type
        CHECK (
            entry_type IN (
                'coded_facility',
                'administrative_contact'
            )
        ),

    ADD CONSTRAINT chk_coded_facility
        CHECK (
            entry_type <> 'coded_facility'
            OR (
                facility_code IS NOT NULL
                AND facility_name IS NOT NULL
            )
        );


-- =====================================================
-- POST-CORRECTION VERIFICATION
-- =====================================================


-- RESULT 1: Total database tables

SELECT COUNT(*) AS total_tables
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_TYPE = 'BASE TABLE';


-- RESULT 2: Total foreign keys

SELECT COUNT(*) AS total_foreign_keys
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics';


-- RESULT 3: Constraint summary

SELECT
    CONSTRAINT_TYPE,
    COUNT(*) AS constraint_count
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
GROUP BY CONSTRAINT_TYPE
ORDER BY CONSTRAINT_TYPE;


-- RESULT 4: Verify corrected donor relationship

SELECT
    TABLE_NAME,
    CONSTRAINT_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_NAME = 'fact_wait_duration'
    AND REFERENCED_TABLE_NAME = 'dim_donor_type';


-- RESULT 5: Verify capacity provenance fields

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    COLUMN_TYPE,
    IS_NULLABLE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_NAME IN (
        'fact_population',
        'fact_nephrology_workforce',
        'fact_healthcare_infrastructure',
        'fact_transplant_facility'
    )
    AND COLUMN_NAME IN (
        'source_row',
        'source_cell',
        'source_column',
        'source_page'
    )
ORDER BY TABLE_NAME, ORDINAL_POSITION;


-- RESULT 6: Verify facility directory structure

SELECT
    COLUMN_NAME,
    COLUMN_TYPE,
    IS_NULLABLE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_NAME = 'fact_transplant_facility'
ORDER BY ORDINAL_POSITION;


-- RESULT 7: Verify revised unique keys

SELECT
    TABLE_NAME,
    INDEX_NAME,
    GROUP_CONCAT(
        COLUMN_NAME
        ORDER BY SEQ_IN_INDEX
        SEPARATOR ', '
    ) AS unique_key_columns
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_NAME IN (
        'fact_wait_duration',
        'fact_transplant_facility'
    )
    AND NON_UNIQUE = 0
    AND INDEX_NAME <> 'PRIMARY'
GROUP BY TABLE_NAME, INDEX_NAME;


-- RESULT 8: Verify CHECK constraints

SELECT
    tc.TABLE_NAME,
    tc.CONSTRAINT_NAME,
    cc.CHECK_CLAUSE,
    tc.ENFORCED
FROM information_schema.TABLE_CONSTRAINTS tc
JOIN information_schema.CHECK_CONSTRAINTS cc
    ON cc.CONSTRAINT_SCHEMA = tc.CONSTRAINT_SCHEMA
    AND cc.CONSTRAINT_NAME = tc.CONSTRAINT_NAME
WHERE tc.TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND tc.CONSTRAINT_TYPE = 'CHECK'
ORDER BY tc.TABLE_NAME, tc.CONSTRAINT_NAME;


-- RESULT 9: Confirm affected tables remain empty

SELECT
    'fact_wait_duration' AS table_name,
    COUNT(*) AS record_count
FROM fact_wait_duration

UNION ALL

SELECT 'fact_population', COUNT(*)
FROM fact_population

UNION ALL

SELECT 'fact_nephrology_workforce', COUNT(*)
FROM fact_nephrology_workforce

UNION ALL

SELECT 'fact_healthcare_infrastructure', COUNT(*)
FROM fact_healthcare_infrastructure

UNION ALL

SELECT 'fact_transplant_facility', COUNT(*)
FROM fact_transplant_facility;
