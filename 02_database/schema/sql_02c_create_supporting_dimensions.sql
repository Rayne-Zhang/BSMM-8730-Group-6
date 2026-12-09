
USE kidney_transplant_analytics;

-- 10. Organ type
CREATE TABLE dim_organ_type (
    organ_type_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    organ_type_code VARCHAR(50) NOT NULL UNIQUE,
    organ_type_name VARCHAR(100) NOT NULL,
    organ_scope VARCHAR(50) NOT NULL
) ENGINE=InnoDB;


-- 11. Waitlist status
CREATE TABLE dim_waitlist_status (
    status_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    status_code VARCHAR(80) NOT NULL UNIQUE,
    status_name VARCHAR(150) NOT NULL,
    description VARCHAR(500) NULL
) ENGINE=InnoDB;


-- 12. Waiting time band
CREATE TABLE dim_waiting_time_band (
    waiting_band_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    band_code VARCHAR(50) NOT NULL UNIQUE,
    band_label VARCHAR(100) NOT NULL,
    sort_order SMALLINT UNSIGNED NOT NULL,
    description VARCHAR(255) NULL
) ENGINE=InnoDB;


-- 13. Outcome category
CREATE TABLE dim_outcome_category (
    outcome_category_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    category_code VARCHAR(80) NOT NULL UNIQUE,
    category_name VARCHAR(150) NOT NULL,
    description VARCHAR(500) NULL
) ENGINE=InnoDB;


-- 14. Detailed outcome
CREATE TABLE dim_outcome (
    outcome_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    outcome_category_id SMALLINT UNSIGNED NOT NULL,
    outcome_code VARCHAR(100) NOT NULL UNIQUE,
    outcome_name VARCHAR(255) NOT NULL,
    description VARCHAR(500) NULL,

    CONSTRAINT fk_outcome_category
        FOREIGN KEY (outcome_category_id)
        REFERENCES dim_outcome_category(outcome_category_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 15. Organ disposition
CREATE TABLE dim_disposition (
    disposition_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    disposition_code VARCHAR(80) NOT NULL UNIQUE,
    disposition_name VARCHAR(150) NOT NULL,
    description VARCHAR(500) NULL
) ENGINE=InnoDB;


-- 16. Medical specialty
CREATE TABLE dim_specialty (
    specialty_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    specialty_code VARCHAR(80) NOT NULL UNIQUE,
    specialty_name VARCHAR(150) NOT NULL,
    description VARCHAR(500) NULL
) ENGINE=InnoDB;


-- 17. Healthcare infrastructure
CREATE TABLE dim_infrastructure_type (
    infrastructure_type_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    infrastructure_code VARCHAR(80) NOT NULL UNIQUE,
    infrastructure_name VARCHAR(150) NOT NULL,
    description VARCHAR(500) NULL
) ENGINE=InnoDB;


-- 18. Measurement unit
CREATE TABLE dim_measurement_unit (
    measurement_unit_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    unit_code VARCHAR(50) NOT NULL UNIQUE,
    unit_name VARCHAR(100) NOT NULL,
    description VARCHAR(500) NULL
) ENGINE=InnoDB;


-- 19. Value status
CREATE TABLE dim_value_status (
    value_status_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    status_code VARCHAR(50) NOT NULL UNIQUE,
    status_name VARCHAR(100) NOT NULL,
    description VARCHAR(500) NULL
) ENGINE=InnoDB;


-- 20. Metric definition
CREATE TABLE dim_metric (
    metric_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    metric_code VARCHAR(100) NOT NULL UNIQUE,
    metric_name VARCHAR(200) NOT NULL,
    statistic_type VARCHAR(50) NOT NULL,
    measurement_unit_id SMALLINT UNSIGNED NOT NULL,
    definition TEXT NULL,

    CONSTRAINT fk_metric_unit
        FOREIGN KEY (measurement_unit_id)
        REFERENCES dim_measurement_unit(measurement_unit_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 21. Dataset inventory
CREATE TABLE dim_dataset (
    dataset_id VARCHAR(20) PRIMARY KEY,
    dataset_name VARCHAR(255) NOT NULL,
    description TEXT NULL,
    reporting_definition TEXT NULL,
    comparability_notes TEXT NULL
) ENGINE=InnoDB;


-- 22. Source documentation
CREATE TABLE dim_source (
    source_id INT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    dataset_id VARCHAR(20) NOT NULL,
    source_file VARCHAR(500) NOT NULL,
    source_table VARCHAR(150) NOT NULL DEFAULT '',
    source_url TEXT NULL,
    publication_date DATE NULL,
    source_notes TEXT NULL,

    CONSTRAINT uq_source
        UNIQUE (dataset_id, source_file, source_table),

    CONSTRAINT fk_source_dataset
        FOREIGN KEY (dataset_id)
        REFERENCES dim_dataset(dataset_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;


-- VERIFICATION 1: List all tables
SHOW TABLES;


-- VERIFICATION 2: Count tables
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'kidney_transplant_analytics'
  AND table_type = 'BASE TABLE';


-- VERIFICATION 3: List foreign keys
SELECT
    TABLE_NAME AS child_table,
    COLUMN_NAME AS foreign_key,
    REFERENCED_TABLE_NAME AS parent_table,
    REFERENCED_COLUMN_NAME AS parent_key
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, COLUMN_NAME;


-- VERIFICATION 4: Count foreign keys
SELECT COUNT(*) AS total_foreign_keys
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics';
