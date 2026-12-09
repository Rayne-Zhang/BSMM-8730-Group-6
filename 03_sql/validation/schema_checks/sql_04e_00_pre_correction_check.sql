
USE kidney_transplant_analytics;

SELECT
    TABLE_NAME,
    CONSTRAINT_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_NAME = 'fact_wait_duration'
    AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY COLUMN_NAME;
