/* =========================================================
   SQL-09A05 | Combined-Organ Kidney Waitlist Demand
   Purpose: Assess demand by kidney-organ combination.
   Period: 2021-2025
   Sources: CAN_03, CAN_04
   Scope: National, reported observations.
   Note: Waitlist status is unavailable for CAN_04.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate waitlist counts by organ
WITH organ_waitlist AS (
    SELECT
        p.reporting_year,
        s.dataset_id,
        o.organ_type_name AS organ_type,

        SUM(f.waitlist_count) AS total_patients

    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_organ_type o
        ON f.organ_type_id = o.organ_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id IN ('CAN_03', 'CAN_04')
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        s.dataset_id,
        o.organ_type_name
),

-- 2. Establish annual combined-organ totals
organ_comparison AS (
    SELECT
        *,

        SUM(CASE
            WHEN dataset_id = 'CAN_04'
            THEN total_patients ELSE 0
        END) OVER (
            PARTITION BY reporting_year
        ) AS combined_organ_total,

        SUM(CASE
            WHEN dataset_id = 'CAN_03'
            THEN total_patients ELSE 0
        END) OVER (
            PARTITION BY reporting_year
        ) AS kidney_only_total,

        LAG(total_patients) OVER (
            PARTITION BY dataset_id, organ_type
            ORDER BY reporting_year
        ) AS previous_year_patients

    FROM organ_waitlist
)

-- 3. Calculate combined-organ demand indicators
SELECT
    reporting_year,
    organ_type,
    total_patients,

    -- Status unavailable in CAN_04
    CAST(NULL AS SIGNED) AS active_patients,
    CAST(NULL AS SIGNED) AS on_hold_patients,
    CAST(NULL AS DECIMAL(10,2)) AS active_share_pct,

    ROUND(
        100.0 * total_patients
        / NULLIF(combined_organ_total, 0), 2
    ) AS combined_waitlist_share_pct,

    total_patients - previous_year_patients
        AS annual_patient_change,

    ROUND(
        100.0 * (total_patients - previous_year_patients)
        / NULLIF(previous_year_patients, 0), 2
    ) AS yoy_growth_pct,

    combined_organ_total,
    kidney_only_total,

    ROUND(
        100.0 * combined_organ_total
        / NULLIF(kidney_only_total, 0), 2
    ) AS combined_to_kidney_only_ratio_pct

FROM organ_comparison
WHERE dataset_id = 'CAN_04'
ORDER BY reporting_year, total_patients DESC;