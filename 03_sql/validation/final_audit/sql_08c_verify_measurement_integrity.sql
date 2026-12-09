-- Result 1: Value status distribution
USE kidney_transplant_analytics;

SET SESSION group_concat_max_len = 1000000;

SELECT GROUP_CONCAT(
    CONCAT(
        'SELECT ''', table_name,
        ''' AS fact_table, ',
        'v.status_code, COUNT(*) AS record_count ',
        'FROM `', table_name, '` f ',
        'JOIN dim_value_status v ',
        'ON f.value_status_id = v.value_status_id ',
        'GROUP BY v.status_code'
    )
    ORDER BY table_name
    SEPARATOR ' UNION ALL '
)
INTO @status_query
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND LEFT(table_name, 5) = 'fact_'
  AND column_name = 'value_status_id';

SET @status_audit = CONCAT(
    @status_query,
    ' ORDER BY fact_table, status_code'
);

PREPARE status_stmt FROM @status_audit;
EXECUTE status_stmt;
DEALLOCATE PREPARE status_stmt;


-- Result 2: Missing values and numerical integrity
SELECT GROUP_CONCAT(
    CONCAT(
        'SELECT ''', table_name,
        ''' AS fact_table, ''', column_name,
        ''' AS measurement_column, ',
        'COUNT(*) AS total_records, ',
        'SUM(CASE WHEN f.`', column_name,
        '` IS NULL THEN 1 ELSE 0 END) AS null_values, ',
        'SUM(CASE WHEN v.status_code = ''reported'' ',
        'AND f.`', column_name,
        '` = 0 THEN 1 ELSE 0 END) AS reported_zeros, ',
        'SUM(CASE WHEN v.status_code = ''reported'' ',
        'AND f.`', column_name,
        '` IS NULL THEN 1 ELSE 0 END) AS reported_nulls, ',
        'SUM(CASE WHEN v.status_code <> ''reported'' ',
        'AND f.`', column_name,
        '` IS NOT NULL THEN 1 ELSE 0 END) ',
        'AS nonreported_numeric, ',
        'SUM(CASE WHEN f.`', column_name,
        '` < 0 THEN 1 ELSE 0 END) AS negative_values ',
        'FROM `', table_name, '` f ',
        'JOIN dim_value_status v ',
        'ON f.value_status_id = v.value_status_id'
    )
    ORDER BY table_name
    SEPARATOR ' UNION ALL '
)
INTO @numeric_query
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND LEFT(table_name, 5) = 'fact_'
  AND column_name IN (
      'donor_count',
      'facility_count',
      'reported_count',
      'physician_count',
      'organ_count',
      'population_count',
      'transplant_count',
      'median_duration_days',
      'registration_count',
      'outcome_count',
      'waitlist_count'
  );

PREPARE numeric_stmt FROM @numeric_query;
EXECUTE numeric_stmt;
DEALLOCATE PREPARE numeric_stmt;


-- Result 3: Explicit measurement units

SELECT GROUP_CONCAT(
    CONCAT(
        'SELECT ''', table_name,
        ''' AS fact_table, s.dataset_id, ',
        'u.unit_code, COUNT(*) AS record_count ',
        'FROM `', table_name, '` f ',
        'JOIN dim_measurement_unit u ',
        'ON f.measurement_unit_id = u.measurement_unit_id ',
        'JOIN dim_source s ',
        'ON f.source_id = s.source_id ',
        'GROUP BY s.dataset_id, u.unit_code'
    )
    ORDER BY table_name
    SEPARATOR ' UNION ALL '
)
INTO @unit_query
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND LEFT(table_name, 5) = 'fact_'
  AND column_name = 'measurement_unit_id';

SET @unit_audit = CONCAT(
    @unit_query,
    ' ORDER BY fact_table, dataset_id, unit_code'
);

PREPARE unit_stmt FROM @unit_audit;
EXECUTE unit_stmt;
DEALLOCATE PREPARE unit_stmt;

-- Result 4: Metric-derived measurement units

SELECT
    'fact_maid_activity' AS fact_table,
    m.metric_code,
    m.statistic_type,
    u.unit_code,
    COUNT(*) AS record_count
FROM fact_maid_activity f
JOIN dim_metric m
    ON f.metric_id = m.metric_id
JOIN dim_measurement_unit u
    ON m.measurement_unit_id = u.measurement_unit_id
GROUP BY m.metric_code, m.statistic_type, u.unit_code

UNION ALL

SELECT
    'fact_wait_duration',
    m.metric_code,
    m.statistic_type,
    u.unit_code,
    COUNT(*)
FROM fact_wait_duration f
JOIN dim_metric m
    ON f.metric_id = m.metric_id
JOIN dim_measurement_unit u
    ON m.measurement_unit_id = u.measurement_unit_id
GROUP BY m.metric_code, m.statistic_type, u.unit_code

ORDER BY 1, 2;

-- Result 5: Suppressed duration observations

SELECT
    g.geography_name,
    p.reporting_year,
    d.donor_type_code,
    f.median_duration_days,
    v.status_code,
    f.data_coverage
FROM fact_wait_duration f
JOIN dim_geography g
    ON f.geography_id = g.geography_id
JOIN dim_period p
    ON f.period_id = p.period_id
JOIN dim_donor_type d
    ON f.donor_type_id = d.donor_type_id
JOIN dim_value_status v
    ON f.value_status_id = v.value_status_id
WHERE v.status_code <> 'reported'
ORDER BY g.geography_name, p.reporting_year;

