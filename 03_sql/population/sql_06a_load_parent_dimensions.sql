
USE kidney_transplant_analytics;

-- =====================================================
-- SQL-06A: LOAD PARENT DIMENSIONS
-- Beyond the Wait
-- =====================================================

START TRANSACTION;


-- =====================================================
-- 1. COUNTRY
-- Expected: 2 records
-- =====================================================

INSERT INTO dim_country (
    country_code,
    country_name
)
VALUES
    ('CAN', 'Canada'),
    ('USA', 'United States');


-- =====================================================
-- 2. AGE CLASSIFICATION
-- Expected: 4 records
-- =====================================================

INSERT INTO dim_age_classification (
    classification_code,
    classification_name
)
VALUES
    ('adult', 'Adult'),
    ('pediatric', 'Pediatric'),
    ('unknown', 'Unknown'),
    ('not_reported', 'Not Reported');


-- =====================================================
-- 3. AGE BASIS
-- Expected: 7 records
-- =====================================================

INSERT INTO dim_age_basis (
    basis_code,
    description
)
VALUES
    (
        'recipient_at_transplant',
        'Age of the recipient at transplantation'
    ),
    (
        'current_age',
        'Age at the reported waitlist snapshot'
    ),
    (
        'age_at_listing',
        'Age at waitlist registration'
    ),
    (
        'age_at_removal',
        'Age at removal from the waitlist'
    ),
    (
        'not_explicitly_defined',
        'Source reports age categories but does not explicitly define whose age is measured'
    ),
    (
        'reference_point_unspecified',
        'Age classification is reported but its precise reference point is unspecified'
    ),
    (
        'not_reported',
        'Age classification or age reference information is not reported'
    );


-- =====================================================
-- 4. DONOR TYPE
-- Expected: 2 records
-- =====================================================

INSERT INTO dim_donor_type (
    donor_type_code,
    donor_type_name
)
VALUES
    ('living', 'Living'),
    ('deceased', 'Deceased');


-- =====================================================
-- 5. GEOGRAPHY BASIS
-- Expected: 9 records
-- =====================================================

INSERT INTO dim_geography_basis (
    basis_code,
    description
)
VALUES
    (
        'province_of_treatment',
        'Province in which treatment is provided'
    ),
    (
        'transplant_center_location',
        'Geographic location of the transplant center'
    ),
    (
        'national_aggregate',
        'National-level aggregate observation'
    ),
    (
        'province_region_of_procurement',
        'Province or region of organ procurement'
    ),
    (
        'reporting_entity_unspecified',
        'Reporting geography without an explicitly defined geographic basis'
    ),
    (
        'procurement',
        'Geography associated with organ procurement'
    ),
    (
        'transplantation',
        'Geography associated with transplantation'
    ),
    (
        'program_location',
        'Geographic location of the transplant program'
    ),
    (
        'facility_location',
        'Geographic location of the healthcare facility'
    );


-- =====================================================
-- PRE-COMMIT VALIDATION
-- =====================================================

SELECT
    'dim_country' AS table_name,
    2 AS expected_count,
    COUNT(*) AS actual_count
FROM dim_country

UNION ALL

SELECT
    'dim_age_classification', 4, COUNT(*)
FROM dim_age_classification

UNION ALL

SELECT
    'dim_age_basis', 7, COUNT(*)
FROM dim_age_basis

UNION ALL

SELECT
    'dim_donor_type', 2, COUNT(*)
FROM dim_donor_type

UNION ALL

SELECT
    'dim_geography_basis', 9, COUNT(*)
FROM dim_geography_basis;


-- =====================================================
-- RECORD-LEVEL VERIFICATION
-- =====================================================

SELECT * FROM dim_country;

SELECT * FROM dim_age_classification;

SELECT * FROM dim_age_basis;

SELECT * FROM dim_donor_type;

SELECT * FROM dim_geography_basis;


-- Transaction intentionally remains open.
-- Execute COMMIT separately after verification.


-- Parent dimension validation passed.
-- Commit verified records.

COMMIT;

