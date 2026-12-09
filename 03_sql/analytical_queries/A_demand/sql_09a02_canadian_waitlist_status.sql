
/* =========================================================
   SQL-09A02 | Canadian Waitlist Status Analysis
   Purpose: Examine active and on-hold waitlist trends.
   Period: 2021-2025
   Source: CAN_03
   Scope: National, kidney-only, reported observations.
   ========================================================= */

USE kidney_transplant_analytics;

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

FROM annual_comparison
ORDER BY reporting_year;
