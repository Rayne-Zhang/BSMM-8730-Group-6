
/* =========================================================
   SQL-09A04 | Canadian Waitlist Age Analysis
   Purpose: Compare adult and pediatric waitlist demand.
   Period: 2021-2025
   Source: CAN_03
   Scope: National, kidney-only, reported observations.
   ========================================================= */

USE kidney_transplant_analytics;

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

FROM age_comparison
ORDER BY reporting_year, age_classification;
