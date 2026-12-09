
USE kidney_transplant_analytics;

-- =====================================================
-- SQL-03C: CAPACITY FACT TABLES
-- Beyond the Wait
-- =====================================================


-- 29. POPULATION
-- Sources: CAN-12, USA-06

CREATE TABLE fact_population (
    population_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    geography_id INT UNSIGNED NOT NULL,
    period_id INT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    value_status_id SMALLINT UNSIGNED NOT NULL,
    population_count BIGINT UNSIGNED NULL,

    UNIQUE KEY uq_population (
        geography_id,
        period_id,
        source_id
    ),

    FOREIGN KEY (geography_id)
        REFERENCES dim_geography(geography_id),

    FOREIGN KEY (period_id)
        REFERENCES dim_period(period_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id)

) ENGINE = InnoDB;


-- 30. NEPHROLOGY WORKFORCE
-- Source: CAN-11

CREATE TABLE fact_nephrology_workforce (
    workforce_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    geography_id INT UNSIGNED NOT NULL,
    period_id INT UNSIGNED NOT NULL,
    specialty_id SMALLINT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    value_status_id SMALLINT UNSIGNED NOT NULL,
    physician_count INT UNSIGNED NULL,

    UNIQUE KEY uq_workforce (
        geography_id,
        period_id,
        specialty_id,
        source_id
    ),

    FOREIGN KEY (geography_id)
        REFERENCES dim_geography(geography_id),

    FOREIGN KEY (period_id)
        REFERENCES dim_period(period_id),

    FOREIGN KEY (specialty_id)
        REFERENCES dim_specialty(specialty_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id)

) ENGINE = InnoDB;


-- 31. HEALTHCARE INFRASTRUCTURE
-- Sources: CAN-13, CAN-14
-- Reporting period: 2024

CREATE TABLE fact_healthcare_infrastructure (
    infrastructure_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    geography_id INT UNSIGNED NOT NULL,
    period_id INT UNSIGNED NOT NULL,
    infrastructure_type_id SMALLINT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    value_status_id SMALLINT UNSIGNED NOT NULL,
    facility_count INT UNSIGNED NULL,

    UNIQUE KEY uq_infrastructure (
        geography_id,
        period_id,
        infrastructure_type_id,
        source_id
    ),

    FOREIGN KEY (geography_id)
        REFERENCES dim_geography(geography_id),

    FOREIGN KEY (period_id)
        REFERENCES dim_period(period_id),

    FOREIGN KEY (infrastructure_type_id)
        REFERENCES dim_infrastructure_type(infrastructure_type_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id)

) ENGINE = InnoDB;


-- 32. TRANSPLANT FACILITY DIRECTORY
-- Source: CAN-15
-- Directory entries are not necessarily kidney programs.

CREATE TABLE fact_transplant_facility (
    facility_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    geography_id INT UNSIGNED NOT NULL,
    period_id INT UNSIGNED NOT NULL,
    source_id INT UNSIGNED NOT NULL,
    value_status_id SMALLINT UNSIGNED NOT NULL,

    facility_code VARCHAR(50) NULL,
    facility_name VARCHAR(255) NOT NULL,
    city VARCHAR(150) NULL,
    entry_type VARCHAR(50) NOT NULL,

    UNIQUE KEY uq_facility_directory (
        geography_id,
        period_id,
        source_id,
        facility_name
    ),

    FOREIGN KEY (geography_id)
        REFERENCES dim_geography(geography_id),

    FOREIGN KEY (period_id)
        REFERENCES dim_period(period_id),

    FOREIGN KEY (source_id)
        REFERENCES dim_source(source_id),

    FOREIGN KEY (value_status_id)
        REFERENCES dim_value_status(value_status_id)

) ENGINE = InnoDB;


-- =====================================================
-- VERIFICATION CHECKS
-- =====================================================


-- Verification 1: List all fact tables

SHOW TABLES LIKE 'fact_%';


-- Verification 2: Count all database tables

SELECT COUNT(*) AS total_tables
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_TYPE = 'BASE TABLE';


-- Verification 3: Count all foreign keys

SELECT COUNT(*) AS total_foreign_keys
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics';


-- Verification 4: Foreign keys per new capacity table

SELECT
    TABLE_NAME AS fact_table,
    COUNT(*) AS foreign_key_count
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_NAME IN (
        'fact_population',
        'fact_nephrology_workforce',
        'fact_healthcare_infrastructure',
        'fact_transplant_facility'
    )
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;


-- Verification 5: Confirm empty capacity tables

SELECT
    'fact_population' AS table_name,
    COUNT(*) AS record_count
FROM fact_population

UNION ALL

SELECT
    'fact_nephrology_workforce',
    COUNT(*)
FROM fact_nephrology_workforce

UNION ALL

SELECT
    'fact_healthcare_infrastructure',
    COUNT(*)
FROM fact_healthcare_infrastructure

UNION ALL

SELECT
    'fact_transplant_facility',
    COUNT(*)
FROM fact_transplant_facility;
