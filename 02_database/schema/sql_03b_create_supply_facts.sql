
USE kidney_transplant_analytics;

-- ==================================================
-- SQL-03B: SUPPLY FACT TABLES
-- ==================================================

-- 25. Transplant activity
-- Sources: CAN-01, CAN-02, USA-01

CREATE TABLE fact_transplant (
    transplant_id BIGINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,

    period_id INT UNSIGNED NOT NULL,
    geography_id INT UNSIGNED NOT NULL,
    geography_basis_id SMALLINT UNSIGNED NOT NULL,
    age_group_id SMALLINT UNSIGNED NOT NULL,
    age_basis_id SMALLINT UNSIGNED NOT NULL,
    organ_type_id SMALLINT UNSIGNED NOT NULL,
    donor_subtype_id SMALLINT UNSIGNED NOT NULL,
    measurement_unit_id SMALLINT UNSIGNED NOT NULL,

    transplant_count BIGINT UNSIGNED NULL,

    value_status_id SMALLINT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    source_row INT UNSIGNED NULL,
    source_cell VARCHAR(50) NULL,

    CONSTRAINT uq_transplant UNIQUE (
        period_id,
        geography_id,
        geography_basis_id,
        age_group_id,
        age_basis_id,
        organ_type_id,
        donor_subtype_id,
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

    FOREIGN KEY (donor_subtype_id)
        REFERENCES dim_donor_subtype(donor_subtype_id),

    FOREIGN KEY (measurement_unit_id)
        REFERENCES dim_measurement_unit(measurement_unit_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id)

) ENGINE=InnoDB;


-- 26. Deceased donor activity
-- Source: CAN-08
-- All-organ donor counts, not kidney-specific

CREATE TABLE fact_deceased_donor (
    deceased_donor_id BIGINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,

    period_id INT UNSIGNED NOT NULL,
    geography_id INT UNSIGNED NOT NULL,
    geography_basis_id SMALLINT UNSIGNED NOT NULL,
    organ_type_id SMALLINT UNSIGNED NOT NULL,
    donor_subtype_id SMALLINT UNSIGNED NOT NULL,
    measurement_unit_id SMALLINT UNSIGNED NOT NULL,

    donor_count BIGINT UNSIGNED NULL,

    value_status_id SMALLINT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    source_row INT UNSIGNED NULL,
    source_cell VARCHAR(50) NULL,

    CONSTRAINT uq_deceased_donor UNIQUE (
        period_id,
        geography_id,
        geography_basis_id,
        organ_type_id,
        donor_subtype_id,
        measurement_unit_id
    ),

    FOREIGN KEY (period_id)
        REFERENCES dim_period(period_id),

    FOREIGN KEY (geography_id)
        REFERENCES dim_geography(geography_id),

    FOREIGN KEY (geography_basis_id)
        REFERENCES dim_geography_basis(geography_basis_id),

    FOREIGN KEY (organ_type_id)
        REFERENCES dim_organ_type(organ_type_id),

    FOREIGN KEY (donor_subtype_id)
        REFERENCES dim_donor_subtype(donor_subtype_id),

    FOREIGN KEY (measurement_unit_id)
        REFERENCES dim_measurement_unit(measurement_unit_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id)

) ENGINE=InnoDB;


-- 27. Kidney retrieval and disposition
-- Source: CAN-07

CREATE TABLE fact_organ_disposition (
    organ_disposition_id BIGINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,

    period_id INT UNSIGNED NOT NULL,
    geography_id INT UNSIGNED NOT NULL,
    geography_basis_id SMALLINT UNSIGNED NOT NULL,
    age_group_id SMALLINT UNSIGNED NOT NULL,
    age_basis_id SMALLINT UNSIGNED NOT NULL,
    organ_type_id SMALLINT UNSIGNED NOT NULL,
    donor_subtype_id SMALLINT UNSIGNED NOT NULL,
    disposition_id SMALLINT UNSIGNED NOT NULL,
    measurement_unit_id SMALLINT UNSIGNED NOT NULL,

    organ_count BIGINT UNSIGNED NULL,

    value_status_id SMALLINT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    source_row INT UNSIGNED NULL,
    source_cell VARCHAR(50) NULL,

    CONSTRAINT uq_organ_disposition UNIQUE (
        period_id,
        geography_id,
        geography_basis_id,
        age_group_id,
        age_basis_id,
        organ_type_id,
        donor_subtype_id,
        disposition_id,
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

    FOREIGN KEY (donor_subtype_id)
        REFERENCES dim_donor_subtype(donor_subtype_id),

    FOREIGN KEY (disposition_id)
        REFERENCES dim_disposition(disposition_id),

    FOREIGN KEY (measurement_unit_id)
        REFERENCES dim_measurement_unit(measurement_unit_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id)

) ENGINE=InnoDB;


-- 28. MAID-related donation and transplantation
-- Source: CAN-10
-- Measurement unit inherited from dim_metric

CREATE TABLE fact_maid_activity (
    maid_activity_id BIGINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,

    period_id INT UNSIGNED NOT NULL,
    geography_id INT UNSIGNED NOT NULL,
    geography_basis_id SMALLINT UNSIGNED NOT NULL,
    organ_type_id SMALLINT UNSIGNED NOT NULL,
    metric_id SMALLINT UNSIGNED NOT NULL,

    reported_count BIGINT UNSIGNED NULL,

    value_status_id SMALLINT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    source_row INT UNSIGNED NULL,
    source_cell VARCHAR(50) NULL,

    CONSTRAINT uq_maid_activity UNIQUE (
        period_id,
        geography_id,
        geography_basis_id,
        organ_type_id,
        metric_id
    ),

    FOREIGN KEY (period_id)
        REFERENCES dim_period(period_id),

    FOREIGN KEY (geography_id)
        REFERENCES dim_geography(geography_id),

    FOREIGN KEY (geography_basis_id)
        REFERENCES dim_geography_basis(geography_basis_id),

    FOREIGN KEY (organ_type_id)
        REFERENCES dim_organ_type(organ_type_id),

    FOREIGN KEY (metric_id)
        REFERENCES dim_metric(metric_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id)

) ENGINE=InnoDB;


-- ==================================================
-- VERIFICATION
-- ==================================================

-- 1. List fact tables

SHOW TABLES LIKE 'fact_%';


-- 2. Total database tables

SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'kidney_transplant_analytics'
  AND table_type = 'BASE TABLE';


-- 3. Total foreign keys

SELECT COUNT(*) AS total_foreign_keys
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics';


-- 4. Foreign keys by supply fact table

SELECT
    TABLE_NAME AS fact_table,
    COUNT(*) AS foreign_key_count
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics'
  AND TABLE_NAME IN (
      'fact_transplant',
      'fact_deceased_donor',
      'fact_organ_disposition',
      'fact_maid_activity'
  )
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;


-- 5. Confirm empty supply fact tables

SELECT
    'fact_transplant' AS table_name,
    COUNT(*) AS record_count
FROM fact_transplant

UNION ALL

SELECT
    'fact_deceased_donor',
    COUNT(*)
FROM fact_deceased_donor

UNION ALL

SELECT
    'fact_organ_disposition',
    COUNT(*)
FROM fact_organ_disposition

UNION ALL

SELECT
    'fact_maid_activity',
    COUNT(*)
FROM fact_maid_activity;
