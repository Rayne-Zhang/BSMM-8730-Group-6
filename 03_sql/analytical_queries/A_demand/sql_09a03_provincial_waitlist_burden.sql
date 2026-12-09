
/* =========================================================
   SQL-09A03 | Provincial Kidney Waitlist Burden
   Purpose: Identify geographic disparities in demand.
   Period: 2021-2025
   Sources: CAN_03, CAN_12
   Scope: Provincial, kidney-only, reported observations.
   ========================================================= */

USE kidney_transplant_analytics;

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

FROM provincial_metrics
ORDER BY
    reporting_year DESC,
    active_burden_rank;
