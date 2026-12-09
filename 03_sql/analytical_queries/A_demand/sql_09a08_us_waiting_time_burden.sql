
/* =========================================================
   SQL-09A08 | US Waiting-Time Burden
   Purpose: Examine accumulated waiting time by age/status.
   Period: December 2, 2026 (supplementary snapshot)
   Source: USA_02
   Scope: National, kidney-only, broad age groups.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate registrations by age, status and wait band
WITH waiting_distribution AS (
    SELECT
        p.reference_date AS snapshot_date,
        c.classification_code AS age_classification,
        ws.status_code AS waitlist_status,
        wb.band_label AS waiting_time_band,
        wb.sort_order,

        SUM(f.waitlist_count) AS registration_count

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
    JOIN dim_waiting_time_band wb
        ON f.waiting_band_id = wb.waiting_band_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_02'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.period_code = 'SNAPSHOT-2026-12-02'
        AND v.status_code = 'reported'

    GROUP BY
        p.reference_date,
        c.classification_code,
        ws.status_code,
        wb.band_label,
        wb.sort_order
),

-- 2. Establish national, age and status denominators
waiting_comparison AS (
    SELECT
        *,

        SUM(registration_count) OVER ()
            AS national_registrations,

        SUM(registration_count) OVER (
            PARTITION BY age_classification
        ) AS age_group_registrations,

        SUM(registration_count) OVER (
            PARTITION BY age_classification, waitlist_status
        ) AS age_status_registrations

    FROM waiting_distribution
)

-- 3. Calculate waiting-time distribution shares
SELECT
    snapshot_date,
    age_classification,
    waitlist_status,
    waiting_time_band,
    sort_order,
    registration_count,

    ROUND(
        100.0 * registration_count
        / NULLIF(national_registrations, 0), 2
    ) AS national_waitlist_share_pct,

    ROUND(
        100.0 * registration_count
        / NULLIF(age_group_registrations, 0), 2
    ) AS age_group_share_pct,

    ROUND(
        100.0 * registration_count
        / NULLIF(age_status_registrations, 0), 2
    ) AS age_status_share_pct

FROM waiting_comparison
ORDER BY
    age_classification,
    waitlist_status,
    sort_order;
