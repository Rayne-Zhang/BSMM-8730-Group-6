
USE kidney_transplant_analytics;

-- RESULT 1: Constraint inventory
SELECT
    constraint_type,
    COUNT(*) AS constraint_count
FROM information_schema.table_constraints
WHERE table_schema = DATABASE()
GROUP BY constraint_type
ORDER BY constraint_type;


-- RESULT 2: Foreign key enforcement
SELECT
    @@SESSION.foreign_key_checks AS session_fk_checks,
    @@GLOBAL.foreign_key_checks AS global_fk_checks;


-- RESULT 3: Primary key coverage
SELECT
    t.table_name AS table_without_primary_key
FROM information_schema.tables t
LEFT JOIN information_schema.table_constraints c
    ON t.table_schema = c.table_schema
    AND t.table_name = c.table_name
    AND c.constraint_type = 'PRIMARY KEY'
WHERE t.table_schema = DATABASE()
    AND t.table_type = 'BASE TABLE'
    AND c.constraint_name IS NULL;


-- RESULT 4: CHECK constraint enforcement
SELECT
    table_name,
    constraint_name,
    enforced
FROM information_schema.table_constraints
WHERE table_schema = DATABASE()
    AND constraint_type = 'CHECK'
ORDER BY table_name, constraint_name;


-- RESULT 5: Independent orphan record audit
SET SESSION group_concat_max_len = 1000000;

SELECT GROUP_CONCAT(
    CONCAT(
        'SELECT ''', table_name,
        ''' AS child_table, ''', column_name,
        ''' AS foreign_key_column, ''',
        referenced_table_name,
        ''' AS parent_table, COUNT(*) AS orphan_count ',
        'FROM `', table_name, '` c ',
        'LEFT JOIN `', referenced_table_name, '` p ',
        'ON c.`', column_name, '` = p.`',
        referenced_column_name, '` ',
        'WHERE c.`', column_name, '` IS NOT NULL ',
        'AND p.`', referenced_column_name, '` IS NULL'
    )
    ORDER BY table_name, constraint_name
    SEPARATOR ' UNION ALL '
)
INTO @fk_query
FROM information_schema.key_column_usage
WHERE table_schema = DATABASE()
    AND referenced_table_name IS NOT NULL;

SET @fk_audit = CONCAT(
    'SELECT child_table, foreign_key_column, ',
    'parent_table, orphan_count, ',
    'CASE WHEN orphan_count = 0 ',
    'THEN ''PASS'' ELSE ''FAIL'' END AS audit_status ',
    'FROM (', @fk_query, ') AS fk_results ',
    'ORDER BY orphan_count DESC, child_table, ',
    'foreign_key_column'
);

PREPARE fk_stmt FROM @fk_audit;
EXECUTE fk_stmt;
DEALLOCATE PREPARE fk_stmt;


-- RESULT 6: Orphan audit summary
SET @fk_summary = CONCAT(
    'SELECT COUNT(*) AS relationships_checked, ',
    'SUM(orphan_count) AS total_orphan_records, ',
    'SUM(CASE WHEN orphan_count = 0 ',
    'THEN 1 ELSE 0 END) AS passed_checks, ',
    'SUM(CASE WHEN orphan_count > 0 ',
    'THEN 1 ELSE 0 END) AS failed_checks ',
    'FROM (', @fk_query, ') AS fk_results'
);

PREPARE fk_summary_stmt FROM @fk_summary;
EXECUTE fk_summary_stmt;
DEALLOCATE PREPARE fk_summary_stmt;
