
/* =========================================================
   SQL-09A07 | US Waitlist Net Flow
   Purpose: Compare incoming and outgoing registrations.
   Period: 2021-2025
   Sources: USA_05, USA_03, USA_06
   Scope: National, kidney-only, broad age groups.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate annual waitlist additions
WITH annual_additions AS (
    SELECT
        p.reporting_year,
        SUM(f.registration_count) AS new_registrations

    FROM fact_waitlist_addition f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_05'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.period_type = 'annual'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 2. Aggregate annual removals across all reasons
annual_removals AS (
    SELECT
        p.reporting_year,
        SUM(f.outcome_count) AS removed_registrations

    FROM fact_waitlist_outcome f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_03'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.period_type = 'annual'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Retrieve annual population estimates
annual_population AS (
    SELECT
        p.reporting_year,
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

    WHERE s.dataset_id = 'USA_06'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 4. Calculate annual net registration flow
annual_flow AS (
    SELECT
        a.reporting_year,
        a.new_registrations,
        r.removed_registrations,
        p.population,

        a.new_registrations - r.removed_registrations
            AS net_registration_change

    FROM annual_additions a
    JOIN annual_removals r
        ON a.reporting_year = r.reporting_year
    JOIN annual_population p
        ON a.reporting_year = p.reporting_year
)

-- 5. Calculate flow ratios and cumulative net change
SELECT
    reporting_year,
    new_registrations,
    removed_registrations,
    net_registration_change,

    ROUND(
        100.0 * removed_registrations
        / NULLIF(new_registrations, 0), 2
    ) AS removals_to_additions_pct,

    ROUND(
        100.0 * net_registration_change
        / NULLIF(new_registrations, 0), 2
    ) AS net_flow_share_pct,

    ROUND(
        1000000.0 * net_registration_change
        / NULLIF(population, 0), 2
    ) AS net_registrations_per_million,

    SUM(net_registration_change) OVER (
        ORDER BY reporting_year
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) AS cumulative_net_registration_change,

    CASE
        WHEN net_registration_change > 0
            THEN 'Net inflow'
        WHEN net_registration_change < 0
            THEN 'Net outflow'
        ELSE 'Balanced flow'
    END AS flow_classification

FROM annual_flow
ORDER BY reporting_year;
