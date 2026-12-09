
USE kidney_transplant_analytics;

-- 6. Geography dimension
CREATE TABLE dim_geography (
    geography_id INT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    country_code CHAR(3) NOT NULL,
    geography_code VARCHAR(20) NOT NULL,
    geography_name VARCHAR(100) NOT NULL,
    geography_level VARCHAR(20) NOT NULL,

    CONSTRAINT uq_geography
        UNIQUE (country_code, geography_code, geography_level),

    CONSTRAINT fk_geography_country
        FOREIGN KEY (country_code)
        REFERENCES dim_country(country_code)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 7. Age group dimension
CREATE TABLE dim_age_group (
    age_group_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    age_classification_id SMALLINT UNSIGNED NOT NULL,
    age_group_code VARCHAR(30) NOT NULL UNIQUE,
    age_group_label VARCHAR(50) NOT NULL,
    minimum_age SMALLINT UNSIGNED NULL,
    maximum_age SMALLINT UNSIGNED NULL,
    age_granularity VARCHAR(20) NOT NULL,

    CONSTRAINT fk_age_group_classification
        FOREIGN KEY (age_classification_id)
        REFERENCES dim_age_classification(age_classification_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT chk_age_range
        CHECK (
            maximum_age IS NULL
            OR minimum_age IS NULL
            OR maximum_age >= minimum_age
        )
) ENGINE=InnoDB;


-- 8. Donor subtype dimension
CREATE TABLE dim_donor_subtype (
    donor_subtype_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    donor_type_id SMALLINT UNSIGNED NOT NULL,
    subtype_code VARCHAR(25) NOT NULL UNIQUE,
    subtype_name VARCHAR(100) NOT NULL,

    CONSTRAINT fk_donor_subtype_type
        FOREIGN KEY (donor_type_id)
        REFERENCES dim_donor_type(donor_type_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 9. Period dimension
CREATE TABLE dim_period (
    period_id INT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    period_code VARCHAR(50) NOT NULL UNIQUE,
    reporting_year SMALLINT UNSIGNED NOT NULL,
    period_type VARCHAR(25) NOT NULL,
    period_start DATE NULL,
    period_end DATE NULL,
    reference_date DATE NULL,

    CONSTRAINT chk_period_dates
        CHECK (
            period_start IS NULL
            OR period_end IS NULL
            OR period_end >= period_start
        )
) ENGINE=InnoDB;


-- Verification 1: List tables
SHOW TABLES;


-- Verification 2: Count tables
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'kidney_transplant_analytics'
  AND table_type = 'BASE TABLE';


-- Verification 3: Inspect foreign keys
SELECT
    TABLE_NAME AS child_table,
    COLUMN_NAME AS foreign_key,
    REFERENCED_TABLE_NAME AS parent_table,
    REFERENCED_COLUMN_NAME AS parent_key
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, COLUMN_NAME;
