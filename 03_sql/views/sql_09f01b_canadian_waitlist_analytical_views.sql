/* =========================================================
   SQL-09F01B | Canadian Waitlist Analytical Views
   Purpose: Supply Power BI with status, geographic and
            age-specific waitlist indicators.
   Period: 2021-2025
   Sources: CAN_03, CAN_12
   References: SQL-09A02, SQL-09A03, SQL-09A04
   Scope: Kidney-only, reported observations.
   ========================================================= */

USE kidney_transplant_analytics;


/* =========================================================
   VIEW 1 | Canadian Waitlist Status
   Reference: SQL-09A02
   ========================================================= */

CREATE OR REPLACE VIEW vw_canadian_waitlist_status AS

-- 1. Aggregate annual waitlist counts by status
WITH status_totals AS (
    SELECT
        p.reporting_year,
        ws.status_code,
        SUM(f.waitlist_count) AS patient_count
    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_waitlist_status ws
        ON f.status_id = ws.status_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id = 'CAN_03'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY
        p.reporting_year,
        ws.status_code
),

-- 2. Separate active and other waitlist observations
annual_status AS (
    SELECT
        reporting_year,
        SUM(CASE
            WHEN status_code = 'active'
            THEN patient_count ELSE 0
        END) AS active_patients,

        SUM(CASE
            WHEN status_code <> 'active'
            THEN patient_count ELSE 0
        END) AS on_hold_patients,

        SUM(patient_count) AS total_patients
    FROM status_totals
    GROUP BY reporting_year
),

-- 3. Retrieve previous-year counts
annual_comparison AS (
    SELECT
        *,
        LAG(active_patients) OVER (
            ORDER BY reporting_year
        ) AS previous_active,

        LAG(on_hold_patients) OVER (
            ORDER BY reporting_year
        ) AS previous_on_hold
    FROM annual_status
)

-- 4. Calculate status proportions and annual growth
SELECT
    reporting_year,
    active_patients,
    on_hold_patients,
    total_patients,

    ROUND(
        100.0 * active_patients
        / NULLIF(total_patients, 0), 2
    ) AS active_share_pct,

    ROUND(
        100.0 * on_hold_patients
        / NULLIF(total_patients, 0), 2
    ) AS on_hold_share_pct,

    active_patients - previous_active
        AS active_patient_change,

    on_hold_patients - previous_on_hold
        AS on_hold_patient_change,

    ROUND(
        100.0 * (active_patients - previous_active)
        / NULLIF(previous_active, 0), 2
    ) AS active_yoy_growth_pct,

    ROUND(
        100.0 * (on_hold_patients - previous_on_hold)
        / NULLIF(previous_on_hold, 0), 2
    ) AS on_hold_yoy_growth_pct

FROM annual_comparison;


/* =========================================================
   VIEW 2 | Provincial Kidney Waitlist Burden
   Reference: SQL-09A03
   ========================================================= */

CREATE OR REPLACE VIEW vw_provincial_waitlist_burden AS

-- 1. Aggregate provincial waitlist counts by status
WITH provincial_waitlist AS (
    SELECT
        p.reporting_year,
        g.geography_id,
        g.geography_name AS province,

        SUM(f.waitlist_count) AS total_patients,

        SUM(CASE
            WHEN ws.status_code = 'active'
            THEN f.waitlist_count ELSE 0
        END) AS active_patients,

        SUM(CASE
            WHEN ws.status_code <> 'active'
            THEN f.waitlist_count ELSE 0
        END) AS on_hold_patients

    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_waitlist_status ws
        ON f.status_id = ws.status_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_03'
        AND g.geography_level = 'province'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        g.geography_id,
        g.geography_name
),

-- 2. Retrieve provincial population estimates
provincial_population AS (
    SELECT
        p.reporting_year,
        f.geography_id,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_12'
        AND g.geography_level = 'province'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        f.geography_id
),

-- 3. Calculate population-adjusted demand indicators
provincial_metrics AS (
    SELECT
        w.reporting_year,
        w.province,
        p.population,
        w.total_patients,
        w.active_patients,
        w.on_hold_patients,

        ROUND(
            100.0 * w.active_patients
            / NULLIF(w.total_patients, 0), 2
        ) AS active_share_pct,

        ROUND(
            1000000.0 * w.total_patients
            / NULLIF(p.population, 0), 2
        ) AS waitlisted_patients_per_million,

        ROUND(
            1000000.0 * w.active_patients
            / NULLIF(p.population, 0), 2
        ) AS active_patients_per_million

    FROM provincial_waitlist w
    LEFT JOIN provincial_population p
        ON w.geography_id = p.geography_id
        AND w.reporting_year = p.reporting_year
)

-- 4. Rank provinces by recorded active waitlist burden
SELECT
    *,
    CASE
        WHEN active_patients_per_million IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY reporting_year
            ORDER BY active_patients_per_million DESC
        )
    END AS active_burden_rank

FROM provincial_metrics;


/* =========================================================
   VIEW 3 | Canadian Waitlist Age Analysis
   Reference: SQL-09A04
   ========================================================= */

CREATE OR REPLACE VIEW vw_canadian_waitlist_age AS

-- 1. Aggregate waitlist counts by age and status
WITH age_totals AS (
    SELECT
        p.reporting_year,
        c.classification_code AS age_classification,

        SUM(f.waitlist_count) AS total_patients,

        SUM(CASE
            WHEN ws.status_code = 'active'
            THEN f.waitlist_count ELSE 0
        END) AS active_patients,

        SUM(CASE
            WHEN ws.status_code <> 'active'
            THEN f.waitlist_count ELSE 0
        END) AS on_hold_patients

    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_age_classification c
        ON a.age_classification_id = c.age_classification_id
    JOIN dim_waitlist_status ws
        ON f.status_id = ws.status_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_03'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        c.classification_code
),

-- 2. Establish annual totals and previous-year counts
age_comparison AS (
    SELECT
        *,

        SUM(total_patients) OVER (
            PARTITION BY reporting_year
        ) AS national_waitlist,

        LAG(total_patients) OVER (
            PARTITION BY age_classification
            ORDER BY reporting_year
        ) AS previous_year_patients,

        FIRST_VALUE(total_patients) OVER (
            PARTITION BY age_classification
            ORDER BY reporting_year
        ) AS baseline_patients

    FROM age_totals
)

-- 3. Calculate age-specific demand indicators
SELECT
    reporting_year,
    age_classification,
    total_patients,
    active_patients,
    on_hold_patients,

    ROUND(
        100.0 * total_patients
        / NULLIF(national_waitlist, 0), 2
    ) AS national_waitlist_share_pct,

    ROUND(
        100.0 * active_patients
        / NULLIF(total_patients, 0), 2
    ) AS active_share_pct,

    total_patients - previous_year_patients
        AS annual_patient_change,

    ROUND(
        100.0 * (total_patients - previous_year_patients)
        / NULLIF(previous_year_patients, 0), 2
    ) AS yoy_growth_pct,

    ROUND(
        100.0 * (total_patients - baseline_patients)
        / NULLIF(baseline_patients, 0), 2
    ) AS growth_since_2021_pct

FROM age_comparison;


/* =========================================================
   VALIDATION | Canadian Waitlist Analytical Views
   ========================================================= */

-- 1. Confirm all views exist
SHOW FULL TABLES
WHERE Table_type = 'VIEW';


-- 2. Validate row counts
SELECT
    'vw_canadian_waitlist_trends' AS view_name,
    COUNT(*) AS actual_rows,
    5 AS expected_rows,
    CASE WHEN COUNT(*) = 5
        THEN 'PASS' ELSE 'REVIEW'
    END AS validation_status
FROM vw_canadian_waitlist_trends

UNION ALL

SELECT
    'vw_canadian_waitlist_status',
    COUNT(*),
    5,
    CASE WHEN COUNT(*) = 5
        THEN 'PASS' ELSE 'REVIEW'
    END
FROM vw_canadian_waitlist_status

UNION ALL

SELECT
    'vw_provincial_waitlist_burden',
    COUNT(*),
    35,
    CASE WHEN COUNT(*) = 35
        THEN 'PASS' ELSE 'REVIEW'
    END
FROM vw_provincial_waitlist_burden

UNION ALL

SELECT
    'vw_canadian_waitlist_age',
    COUNT(*),
    10,
    CASE WHEN COUNT(*) = 10
        THEN 'PASS' ELSE 'REVIEW'
    END
FROM vw_canadian_waitlist_age;


-- 3. Inspect analytical results
SELECT *
FROM vw_canadian_waitlist_status
ORDER BY reporting_year;

SELECT *
FROM vw_provincial_waitlist_burden
ORDER BY reporting_year DESC, active_burden_rank;

SELECT *
FROM vw_canadian_waitlist_age
ORDER BY reporting_year, age_classification;


-- 4. Reconcile national totals across views
WITH provincial_totals AS (
    SELECT
        reporting_year,
        SUM(total_patients) AS total_patients
    FROM vw_provincial_waitlist_burden
    GROUP BY reporting_year
),

age_totals AS (
    SELECT
        reporting_year,
        SUM(total_patients) AS total_patients
    FROM vw_canadian_waitlist_age
    GROUP BY reporting_year
)

SELECT
    t.reporting_year,
    t.waitlisted_patients AS national_total,
    s.total_patients AS status_total,
    p.total_patients AS provincial_total,
    a.total_patients AS age_total,

    CASE
        WHEN t.waitlisted_patients = s.total_patients
         AND t.waitlisted_patients = p.total_patients
         AND t.waitlisted_patients = a.total_patients
        THEN 'PASS'
        ELSE 'REVIEW'
    END AS reconciliation_status

FROM vw_canadian_waitlist_trends t
LEFT JOIN vw_canadian_waitlist_status s
    ON t.reporting_year = s.reporting_year
LEFT JOIN provincial_totals p
    ON t.reporting_year = p.reporting_year
LEFT JOIN age_totals a
    ON t.reporting_year = a.reporting_year

ORDER BY t.reporting_year;