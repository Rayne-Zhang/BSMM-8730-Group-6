
USE kidney_transplant_analytics;

-- 1. Country dimension
CREATE TABLE dim_country (
    country_code CHAR(3) PRIMARY KEY,
    country_name VARCHAR(80) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 2. Age classification dimension
CREATE TABLE dim_age_classification (
    age_classification_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    classification_code VARCHAR(25) NOT NULL UNIQUE,
    classification_name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- 3. Donor type dimension
CREATE TABLE dim_donor_type (
    donor_type_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    donor_type_code VARCHAR(25) NOT NULL UNIQUE,
    donor_type_name VARCHAR(80) NOT NULL
) ENGINE=InnoDB;

-- 4. Geography basis dimension
CREATE TABLE dim_geography_basis (
    geography_basis_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    basis_code VARCHAR(80) NOT NULL UNIQUE,
    description VARCHAR(255) NOT NULL
) ENGINE=InnoDB;

-- 5. Age basis dimension
CREATE TABLE dim_age_basis (
    age_basis_id SMALLINT UNSIGNED
        AUTO_INCREMENT PRIMARY KEY,
    basis_code VARCHAR(80) NOT NULL UNIQUE,
    description VARCHAR(255) NOT NULL
) ENGINE=InnoDB;

-- Verify table creation
SHOW TABLES;

SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'kidney_transplant_analytics'
  AND table_type = 'BASE TABLE';
