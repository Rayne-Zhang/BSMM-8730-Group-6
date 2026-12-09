-- Result 1: Duplicate observation audit

USE kidney_transplant_analytics;

SET SESSION group_concat_max_len = 1000000;

SELECT GROUP_CONCAT(
    CONCAT(
        'SELECT ''', table_name,
        ''' AS fact_table, ''', index_name,
        ''' AS observation_key, ',
        'COUNT(*) AS duplicate_groups, ',
        'COALESCE(SUM(n - 1), 0) AS excess_records ',
        'FROM (SELECT COUNT(*) AS n FROM `',
        table_name, '` GROUP BY ',
        key_columns,
        ' HAVING COUNT(*) > 1) AS duplicates'
    )
    ORDER BY table_name, index_name
    SEPARATOR ' UNION ALL '
)
INTO @duplicate_query
FROM (
    SELECT
        table_name,
        index_name,
        GROUP_CONCAT(
            CONCAT('`', column_name, '`')
            ORDER BY seq_in_index
            SEPARATOR ', '
        ) AS key_columns
    FROM information_schema.statistics
    WHERE table_schema = DATABASE()
      AND LEFT(table_name, 5) = 'fact_'
      AND non_unique = 0
      AND index_name <> 'PRIMARY'
    GROUP BY table_name, index_name
) AS observation_keys;

PREPARE duplicate_stmt FROM @duplicate_query;
EXECUTE duplicate_stmt;
DEALLOCATE PREPARE duplicate_stmt;


-- Result 2: Geography aggregation inventory

SELECT GROUP_CONCAT(
    CONCAT(
        'SELECT ''', table_name,
        ''' AS fact_table, s.dataset_id, ',
        'g.country_code, g.geography_level, ',
        'COUNT(*) AS record_count ',
        'FROM `', table_name, '` f ',
        'JOIN dim_geography g ',
        'ON f.geography_id = g.geography_id ',
        'JOIN dim_source s ',
        'ON f.source_id = s.source_id ',
        'GROUP BY s.dataset_id, g.country_code, ',
        'g.geography_level'
    )
    ORDER BY table_name
    SEPARATOR ' UNION ALL '
)
INTO @geography_query
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND LEFT(table_name, 5) = 'fact_'
  AND column_name = 'geography_id';

SET @geography_audit = CONCAT(
    @geography_query,
    ' ORDER BY fact_table, dataset_id, geography_level'
);

PREPARE geography_stmt FROM @geography_audit;
EXECUTE geography_stmt;
DEALLOCATE PREPARE geography_stmt;


-- Result 3: Age aggregation inventory

SELECT GROUP_CONCAT(
    CONCAT(
        'SELECT ''', table_name,
        ''' AS fact_table, s.dataset_id, ',
        'a.age_granularity, ',
        'c.classification_code, ',
        'COUNT(*) AS record_count ',
        'FROM `', table_name, '` f ',
        'JOIN dim_age_group a ',
        'ON f.age_group_id = a.age_group_id ',
        'JOIN dim_age_classification c ',
        'ON a.age_classification_id = ',
        'c.age_classification_id ',
        'JOIN dim_source s ',
        'ON f.source_id = s.source_id ',
        'GROUP BY s.dataset_id, ',
        'a.age_granularity, c.classification_code'
    )
    ORDER BY table_name
    SEPARATOR ' UNION ALL '
)
INTO @age_query
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND LEFT(table_name, 5) = 'fact_'
  AND column_name = 'age_group_id';

SET @age_audit = CONCAT(
    @age_query,
    ' ORDER BY fact_table, dataset_id, ',
    'age_granularity, classification_code'
);

PREPARE age_stmt FROM @age_audit;
EXECUTE age_stmt;
DEALLOCATE PREPARE age_stmt;


-- Result 4: US transplant double-counting demonstration


SELECT
    p.reporting_year,

    SUM(f.transplant_count)
        AS unrestricted_total,

    SUM(
        CASE
            WHEN a.age_granularity <> 'detailed'
            THEN f.transplant_count
            ELSE 0
        END
    ) AS broad_total,

    SUM(
        CASE
            WHEN a.age_granularity = 'detailed'
            THEN f.transplant_count
            ELSE 0
        END
    ) AS detailed_total

FROM fact_transplant f

JOIN dim_source s
    ON f.source_id = s.source_id

JOIN dim_period p
    ON f.period_id = p.period_id

JOIN dim_geography g
    ON f.geography_id = g.geography_id

JOIN dim_age_group a
    ON f.age_group_id = a.age_group_id

WHERE s.dataset_id = 'USA_01'
    AND g.geography_level = 'national'

GROUP BY p.reporting_year
ORDER BY p.reporting_year;

-- Result 5: Reporting period inventory

SELECT GROUP_CONCAT(
    CONCAT(
        'SELECT ''', table_name,
        ''' AS fact_table, s.dataset_id, ',
        'p.period_type, ',
        'MIN(p.reporting_year) AS first_year, ',
        'MAX(p.reporting_year) AS last_year, ',
        'COUNT(*) AS record_count ',
        'FROM `', table_name, '` f ',
        'JOIN dim_period p ',
        'ON f.period_id = p.period_id ',
        'JOIN dim_source s ',
        'ON f.source_id = s.source_id ',
        'GROUP BY s.dataset_id, p.period_type'
    )
    ORDER BY table_name
    SEPARATOR ' UNION ALL '
)
INTO @period_query
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND LEFT(table_name, 5) = 'fact_'
  AND column_name = 'period_id';

SET @period_audit = CONCAT(
    @period_query,
    ' ORDER BY fact_table, dataset_id, period_type'
);

PREPARE period_stmt FROM @period_audit;
EXECUTE period_stmt;
DEALLOCATE PREPARE period_stmt;



