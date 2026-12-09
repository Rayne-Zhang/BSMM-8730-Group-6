
USE kidney_transplant_analytics;

-- RESULT 1: List fact tables

SHOW TABLES LIKE 'fact_%';


-- RESULT 2: Total database tables

SELECT COUNT(*) AS total_tables
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_TYPE = 'BASE TABLE';


-- RESULT 3: Total foreign keys

SELECT COUNT(*) AS total_foreign_keys
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics';


-- RESULT 4: Foreign keys per outcome table

SELECT
    TABLE_NAME AS fact_table,
    COUNT(*) AS foreign_key_count
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_NAME IN (
        'fact_waitlist_outcome',
        'fact_wait_duration',
        'fact_status_at_transplant'
    )
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;


-- RESULT 5: Record counts

SELECT
    'fact_waitlist_outcome' AS table_name,
    COUNT(*) AS record_count
FROM fact_waitlist_outcome

UNION ALL

SELECT
    'fact_wait_duration',
    COUNT(*)
FROM fact_wait_duration

UNION ALL

SELECT
    'fact_status_at_transplant',
    COUNT(*)
FROM fact_status_at_transplant;
