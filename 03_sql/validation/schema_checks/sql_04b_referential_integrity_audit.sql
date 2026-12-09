
USE kidney_transplant_analytics;

-- =====================================================
-- SQL-04B: REFERENTIAL INTEGRITY AUDIT
-- Beyond the Wait
-- =====================================================


-- RESULT 1: Complete foreign key relationship inventory

SELECT
    TABLE_NAME AS child_table,
    COLUMN_NAME AS child_column,
    REFERENCED_TABLE_NAME AS parent_table,
    REFERENCED_COLUMN_NAME AS parent_column
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, COLUMN_NAME;


-- RESULT 2: Foreign key data type mismatches
-- Expected: No rows

SELECT
    k.TABLE_NAME AS child_table,
    k.COLUMN_NAME AS child_column,
    c.COLUMN_TYPE AS child_data_type,
    k.REFERENCED_TABLE_NAME AS parent_table,
    k.REFERENCED_COLUMN_NAME AS parent_column,
    p.COLUMN_TYPE AS parent_data_type
FROM information_schema.KEY_COLUMN_USAGE k

JOIN information_schema.COLUMNS c
    ON c.TABLE_SCHEMA = k.TABLE_SCHEMA
    AND c.TABLE_NAME = k.TABLE_NAME
    AND c.COLUMN_NAME = k.COLUMN_NAME

JOIN information_schema.COLUMNS p
    ON p.TABLE_SCHEMA = k.REFERENCED_TABLE_SCHEMA
    AND p.TABLE_NAME = k.REFERENCED_TABLE_NAME
    AND p.COLUMN_NAME = k.REFERENCED_COLUMN_NAME

WHERE k.TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND k.REFERENCED_TABLE_NAME IS NOT NULL
    AND (
        c.COLUMN_TYPE <> p.COLUMN_TYPE
        OR NOT (
            c.CHARACTER_SET_NAME
            <=> p.CHARACTER_SET_NAME
        )
        OR NOT (
            c.COLLATION_NAME
            <=> p.COLLATION_NAME
        )
    );


-- RESULT 3: Foreign key count by child table

SELECT
    TABLE_NAME,
    COUNT(*) AS foreign_key_count
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;


-- RESULT 4: Referential action summary

SELECT
    UPDATE_RULE,
    DELETE_RULE,
    COUNT(*) AS relationship_count
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'kidney_transplant_analytics'
GROUP BY UPDATE_RULE, DELETE_RULE;


-- RESULT 5: Nullable foreign key columns
-- Review whether any nullable relationships are intentional

SELECT
    k.TABLE_NAME,
    k.COLUMN_NAME,
    c.IS_NULLABLE,
    k.REFERENCED_TABLE_NAME
FROM information_schema.KEY_COLUMN_USAGE k

JOIN information_schema.COLUMNS c
    ON c.TABLE_SCHEMA = k.TABLE_SCHEMA
    AND c.TABLE_NAME = k.TABLE_NAME
    AND c.COLUMN_NAME = k.COLUMN_NAME

WHERE k.TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND k.REFERENCED_TABLE_NAME IS NOT NULL
    AND c.IS_NULLABLE = 'YES'
ORDER BY k.TABLE_NAME, k.COLUMN_NAME;


-- RESULT 6: Relationships between dimension tables

SELECT
    TABLE_NAME AS child_dimension,
    COLUMN_NAME AS foreign_key,
    REFERENCED_TABLE_NAME AS parent_dimension,
    REFERENCED_COLUMN_NAME AS parent_key
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND LEFT(TABLE_NAME, 4) = 'dim_'
    AND LEFT(REFERENCED_TABLE_NAME, 4) = 'dim_'
ORDER BY TABLE_NAME, COLUMN_NAME;


-- RESULT 7: Fact-to-fact relationships
-- Expected: No rows under our current design

SELECT
    TABLE_NAME AS child_fact,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME AS parent_fact
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND LEFT(TABLE_NAME, 5) = 'fact_'
    AND LEFT(REFERENCED_TABLE_NAME, 5) = 'fact_';


-- RESULT 8: CHECK constraint definitions

SELECT
    tc.TABLE_NAME,
    tc.CONSTRAINT_NAME,
    cc.CHECK_CLAUSE,
    tc.ENFORCED
FROM information_schema.TABLE_CONSTRAINTS tc

JOIN information_schema.CHECK_CONSTRAINTS cc
    ON cc.CONSTRAINT_SCHEMA = tc.CONSTRAINT_SCHEMA
    AND cc.CONSTRAINT_NAME = tc.CONSTRAINT_NAME

WHERE tc.TABLE_SCHEMA = 'kidney_transplant_analytics'
    AND tc.CONSTRAINT_TYPE = 'CHECK'
ORDER BY tc.TABLE_NAME;
