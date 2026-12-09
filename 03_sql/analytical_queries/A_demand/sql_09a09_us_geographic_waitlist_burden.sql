
/* =========================================================
   SQL-09A09 | US Geographic Waitlist Burden
   Purpose: Identify geographic concentrations of demand.
   Period: 2026 snapshot; 2025 population benchmark
   Sources: USA_02, USA_06
   Scope: States/DC, kidney-only, broad age groups.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate geographic waitlist indicators
WITH geographic_waitlist AS (
    SELECT
        p.reference_date AS snapshot_date,
        g.geography_id,
        g.geography_name AS state_name,
        g.geography_level,

        SUM(f.waitlist_count) AS total_registrations,

        SUM(CASE
            WHEN ws.status_code IN (
                'active', 'active_medically_urgent'
            )
            THEN f.waitlist_count ELSE 0
        END) AS active_registrations,

        SUM(CASE
            WHEN ws.status_code = 'temporarily_inactive'
            THEN f.waitlist_count ELSE 0
        END) AS inactive_registrations,

        SUM(CASE
            WHEN wb.sort_order BETWEEN 7 AND 8
            THEN f.waitlist_count ELSE 0
        END) AS waiting_3plus_years,

        SUM(CASE
            WHEN wb.sort_order = 8
            THEN f.waitlist_count ELSE 0
        END) AS waiting_5plus_years

    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_waitlist_status ws
        ON f.status_id = ws.status_id
    JOIN dim_waiting_time_band wb
        ON f.waiting_band_id = wb.waiting_band_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_02'
        AND g.geography_level IN ('state', 'district')
        AND a.age_granularity = 'broad'
        AND p.period_code = 'SNAPSHOT-2026-12-02'
        AND v.status_code = 'reported'

    GROUP BY
        p.reference_date,
        g.geography_id,
        g.geography_name,
        g.geography_level
),

-- 2. Retrieve the latest available population benchmark
geographic_population AS (
    SELECT
        f.geography_id,
        SUM(f.population_count) AS population_2025

    FROM fact_population f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_06'
        AND g.geography_level IN ('state', 'district')
        AND p.reporting_year = 2025
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 3. Calculate geographic demand indicators
geographic_metrics AS (
    SELECT
        w.snapshot_date,
        w.state_name,
        w.geography_level,
        p.population_2025,
        w.total_registrations,
        w.active_registrations,
        w.inactive_registrations,
        w.waiting_3plus_years,
        w.waiting_5plus_years,

        ROUND(
            100.0 * w.active_registrations
            / NULLIF(w.total_registrations, 0), 2
        ) AS active_share_pct,

        ROUND(
            100.0 * w.waiting_3plus_years
            / NULLIF(w.total_registrations, 0), 2
        ) AS waiting_3plus_share_pct,

        ROUND(
            100.0 * w.waiting_5plus_years
            / NULLIF(w.total_registrations, 0), 2
        ) AS waiting_5plus_share_pct,

        ROUND(
            1000000.0 * w.total_registrations
            / NULLIF(p.population_2025, 0), 2
        ) AS registrations_per_million_2025_pop,

        ROUND(
            1000000.0 * w.active_registrations
            / NULLIF(p.population_2025, 0), 2
        ) AS active_per_million_2025_pop

    FROM geographic_waitlist w
    LEFT JOIN geographic_population p
        ON w.geography_id = p.geography_id
)

-- 4. Rank geographic waitlist pressure
SELECT
    *,

    DENSE_RANK() OVER (
        ORDER BY total_registrations DESC
    ) AS absolute_demand_rank,

    CASE
        WHEN active_per_million_2025_pop IS NOT NULL
        THEN DENSE_RANK() OVER (
            ORDER BY active_per_million_2025_pop DESC
        )
    END AS active_burden_rank,

    CASE
        WHEN waiting_5plus_share_pct IS NOT NULL
        THEN DENSE_RANK() OVER (
            ORDER BY waiting_5plus_share_pct DESC
        )
    END AS long_wait_burden_rank

FROM geographic_metrics
ORDER BY active_burden_rank;
