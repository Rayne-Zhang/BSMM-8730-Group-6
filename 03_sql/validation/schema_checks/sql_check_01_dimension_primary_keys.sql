USE kidney_transplant_analytics;

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    COLUMN_TYPE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_NAME LIKE 'dim_%'
    AND COLUMN_KEY = 'PRI'
ORDER BY TABLE_NAME, ORDINAL_POSITION;