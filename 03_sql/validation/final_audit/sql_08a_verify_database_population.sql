
USE kidney_transplant_analytics;

-- RESULT 1: Database and environment
SELECT
    DATABASE() AS active_database,
    VERSION() AS mysql_version;

-- RESULT 2: Table structure reconciliation
SELECT
    COUNT(*) AS total_tables,
    SUM(LEFT(table_name, 4) = 'dim_') AS dimension_tables,
    SUM(LEFT(table_name, 5) = 'fact_') AS fact_tables
FROM information_schema.tables
WHERE table_schema = DATABASE()
  AND table_type = 'BASE TABLE';

-- RESULT 3: Exact record counts for every table
SET SESSION group_concat_max_len = 1000000;

SELECT GROUP_CONCAT(
    CONCAT(
        'SELECT ''', table_name,
        ''' AS table_name, COUNT(*) AS record_count FROM `',
        table_name, '`'
    )
    ORDER BY table_name
    SEPARATOR ' UNION ALL '
)
INTO @count_query
FROM information_schema.tables
WHERE table_schema = DATABASE()
  AND table_type = 'BASE TABLE';

SET @audit_query = CONCAT(
    'SELECT table_name, record_count, ',
    'SUM(record_count) OVER () AS database_total ',
    'FROM (', @count_query, ') AS counts ',
    'ORDER BY table_name'
);

PREPARE audit_stmt FROM @audit_query;
EXECUTE audit_stmt;
DEALLOCATE PREPARE audit_stmt;
