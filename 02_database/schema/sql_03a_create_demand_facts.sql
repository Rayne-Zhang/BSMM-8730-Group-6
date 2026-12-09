
USE kidney_transplant_analytics;

-- ==================================================
-- SQL-03B.1: DEMAND FACT TABLES
-- ==================================================

-- 23. Waitlist snapshot
-- Sources: CAN-03, CAN-04, USA-02

CREATE TABLE fact_waitlist_snapshot (
    waitlist_snapshot_id BIGINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,

    period_id INT UNSIGNED NOT NULL,
    geography_id INT UNSIGNED NOT NULL,
    geography_basis_id SMALLINT UNSIGNED NOT NULL,
    age_group_id SMALLINT UNSIGNED NOT NULL,
    age_basis_id SMALLINT UNSIGNED NOT NULL,
    organ_type_id SMALLINT UNSIGNED NOT NULL,
    status_id SMALLINT UNSIGNED NOT NULL,
    waiting_band_id SMALLINT UNSIGNED NOT NULL,
    measurement_unit_id SMALLINT UNSIGNED NOT NULL,

    waitlist_count BIGINT UNSIGNED NULL,

    value_status_id SMALLINT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    source_row INT UNSIGNED NULL,
    source_cell VARCHAR(50) NULL,

    CONSTRAINT uq_waitlist_snapshot UNIQUE (
        period_id,
        geography_id,
        geography_basis_id,
        age_group_id,
        age_basis_id,
        organ_type_id,
        status_id,
        waiting_band_id,
        measurement_unit_id
    ),

    FOREIGN KEY (period_id)
        REFERENCES dim_period(period_id),

    FOREIGN KEY (geography_id)
        REFERENCES dim_geography(geography_id),

    FOREIGN KEY (geography_basis_id)
        REFERENCES dim_geography_basis(geography_basis_id),

    FOREIGN KEY (age_group_id)
        REFERENCES dim_age_group(age_group_id),

    FOREIGN KEY (age_basis_id)
        REFERENCES dim_age_basis(age_basis_id),

    FOREIGN KEY (organ_type_id)
        REFERENCES dim_organ_type(organ_type_id),

    FOREIGN KEY (status_id)
        REFERENCES dim_waitlist_status(status_id),

    FOREIGN KEY (waiting_band_id)
        REFERENCES dim_waiting_time_band(waiting_band_id),

    FOREIGN KEY (measurement_unit_id)
        REFERENCES dim_measurement_unit(measurement_unit_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id)

) ENGINE=InnoDB;


-- 24. Waitlist additions
-- Source: USA-05

CREATE TABLE fact_waitlist_addition (
    waitlist_addition_id BIGINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,

    period_id INT UNSIGNED NOT NULL,
    geography_id INT UNSIGNED NOT NULL,
    geography_basis_id SMALLINT UNSIGNED NOT NULL,
    age_group_id SMALLINT UNSIGNED NOT NULL,
    age_basis_id SMALLINT UNSIGNED NOT NULL,
    organ_type_id SMALLINT UNSIGNED NOT NULL,
    measurement_unit_id SMALLINT UNSIGNED NOT NULL,

    registration_count BIGINT UNSIGNED NULL,

    value_status_id SMALLINT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    source_row INT UNSIGNED NULL,
    source_cell VARCHAR(50) NULL,

    CONSTRAINT uq_waitlist_addition UNIQUE (
        period_id,
        geography_id,
        geography_basis_id,
        age_group_id,
        age_basis_id,
        organ_type_id,
        measurement_unit_id
    ),

    FOREIGN KEY (period_id)
        REFERENCES dim_period(period_id),

    FOREIGN KEY (geography_id)
        REFERENCES dim_geography(geography_id),

    FOREIGN KEY (geography_basis_id)
        REFERENCES dim_geography_basis(geography_basis_id),

    FOREIGN KEY (age_group_id)
        REFERENCES dim_age_group(age_group_id),

    FOREIGN KEY (age_basis_id)
        REFERENCES dim_age_basis(age_basis_id),

    FOREIGN KEY (organ_type_id)
        REFERENCES dim_organ_type(organ_type_id),

    FOREIGN KEY (measurement_unit_id)
        REFERENCES dim_measurement_unit(measurement_unit_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id)

) ENGINE=InnoDB;


-- ==================================================
-- VERIFICATION
-- ==================================================

-- 1. Confirm demand fact tables
SHOW TABLES LIKE 'fact_waitlist%';


-- 2. Confirm total tables
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'kidney_transplant_analytics'
  AND table_type = 'BASE TABLE';


-- 3. Confirm total foreign keys
SELECT COUNT(*) AS total_foreign_keys
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics';


-- 4. Foreign keys by fact table
SELECT
    TABLE_NAME AS fact_table,
    COUNT(*) AS foreign_key_count
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics'
  AND TABLE_NAME IN (
      'fact_waitlist_snapshot',
      'fact_waitlist_addition'
  )
GROUP BY TABLE_NAME;


-- 5. Confirm empty fact tables
SELECT
    'fact_waitlist_snapshot' AS table_name,
    COUNT(*) AS record_count
FROM fact_waitlist_snapshot

UNION ALL

SELECT
    'fact_waitlist_addition',
    COUNT(*)
FROM fact_waitlist_addition;
