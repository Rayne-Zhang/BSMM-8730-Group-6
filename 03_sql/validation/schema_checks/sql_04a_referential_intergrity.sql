
USE kidney_transplant_analytics;

-- =====================================================
-- SQL-04A: STRUCTURAL INTEGRITY AUDIT
-- Beyond the Wait
-- =====================================================


-- RESULT 1: Database table inventory

SELECT
    TABLE_NAME,
    CASE
        WHEN LEFT(TABLE_NAME, 4) = 'dim_'
            THEN 'Dimension'
        WHEN LEFT(TABLE_NAME, 5) = 'fact_'
            THEN 'Fact'
        ELSE 'Other'
    END AS table_category,
    ENGINE,
    TABLE_COLLATION
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_TYPE = 'BASE TABLE'
ORDER BY table_category, TABLE_NAME;


-- RESULT 2: Table count by category

SELECT
    CASE
        WHEN LEFT(TABLE_NAME, 4) = 'dim_'
            THEN 'Dimension'
        WHEN LEFT(TABLE_NAME, 5) = 'fact_'
            THEN 'Fact'
        ELSE 'Other'
    END AS table_category,
    COUNT(*) AS table_count
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_TYPE = 'BASE TABLE'
GROUP BY table_category;


-- RESULT 3: Tables without primary keys
-- Expected: No rows

SELECT
    t.TABLE_NAME
FROM information_schema.TABLES t
LEFT JOIN information_schema.TABLE_CONSTRAINTS c
    ON t.TABLE_SCHEMA = c.TABLE_SCHEMA
    AND t.TABLE_NAME = c.TABLE_NAME
    AND c.CONSTRAINT_TYPE = 'PRIMARY KEY'
WHERE t.TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND t.TABLE_TYPE = 'BASE TABLE'
    AND c.CONSTRAINT_NAME IS NULL;


-- RESULT 4: Primary key inventory

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    COLUMN_TYPE,
    IS_NULLABLE,
    EXTRA
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND COLUMN_KEY = 'PRI'
ORDER BY TABLE_NAME, ORDINAL_POSITION;


-- RESULT 5: Constraint summary

SELECT
    CONSTRAINT_TYPE,
    COUNT(*) AS constraint_count
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
GROUP BY CONSTRAINT_TYPE
ORDER BY CONSTRAINT_TYPE;


-- RESULT 6: Unique key inventory

SELECT
    TABLE_NAME,
    INDEX_NAME,
    GROUP_CONCAT(
        COLUMN_NAME
        ORDER BY SEQ_IN_INDEX
        SEPARATOR ', '
    ) AS unique_key_columns
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND NON_UNIQUE = 0
    AND INDEX_NAME <> 'PRIMARY'
GROUP BY TABLE_NAME, INDEX_NAME
ORDER BY TABLE_NAME, INDEX_NAME;


-- RESULT 7: Fact tables without secondary unique keys
-- Expected: No rows under our current design

SELECT
    t.TABLE_NAME
FROM information_schema.TABLES t
WHERE t.TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND LEFT(t.TABLE_NAME, 5) = 'fact_'
    AND t.TABLE_TYPE = 'BASE TABLE'
    AND NOT EXISTS (
        SELECT 1
        FROM information_schema.STATISTICS s
        WHERE s.TABLE_SCHEMA = t.TABLE_SCHEMA
            AND s.TABLE_NAME = t.TABLE_NAME
            AND s.NON_UNIQUE = 0
            AND s.INDEX_NAME <> 'PRIMARY'
    );


-- RESULT 8: Tables not using InnoDB
-- Expected: No rows

SELECT
    TABLE_NAME,
    ENGINE
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND TABLE_TYPE = 'BASE TABLE'
    AND ENGINE <> 'InnoDB';


-- RESULT 9: Foreign key enforcement settings
-- Expected: Both values = 1

SELECT
    @@SESSION.foreign_key_checks AS session_fk_checks,
    @@GLOBAL.foreign_key_checks AS global_fk_checks;
