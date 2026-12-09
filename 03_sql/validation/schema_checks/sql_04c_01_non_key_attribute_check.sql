
USE kidney_transplant_analytics;

-- SQL-04C.1
-- Supplementary non-key attribute inspection

SELECT
    c.TABLE_NAME,
    c.COLUMN_NAME,
    c.COLUMN_TYPE,
    c.IS_NULLABLE
FROM information_schema.COLUMNS c
WHERE c.TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND LEFT(c.TABLE_NAME, 5) = 'fact_'
    AND NOT EXISTS (
        SELECT 1
        FROM information_schema.KEY_COLUMN_USAGE k
        WHERE k.TABLE_SCHEMA = c.TABLE_SCHEMA
            AND k.TABLE_NAME = c.TABLE_NAME
            AND k.COLUMN_NAME = c.COLUMN_NAME
    )
ORDER BY
    c.TABLE_NAME,
    c.ORDINAL_POSITION;
