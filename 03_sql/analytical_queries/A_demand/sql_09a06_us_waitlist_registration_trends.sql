
/* =========================================================
   SQL-09A06 | US Waitlist Registration Trends
   Purpose: Assess incoming demand and population growth.
   Period: 2021-2025
   Sources: USA_05, USA_06
   Scope: National, kidney-only, broad age groups.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate annual registrations without age duplication
WITH annual_registrations AS (
    SELECT
        p.reporting_year,

        SUM(f.registration_count) AS total_registrations,

        SUM(CASE
            WHEN c.classification_code = 'adult'
            THEN f.registration_count ELSE 0
        END) AS adult_registrations,

        SUM(CASE
            WHEN c.classification_code = 'pediatric'
            THEN f.registration_count ELSE 0
        END) AS pediatric_registrations

    FROM fact_waitlist_addition f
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

-- 2. Retrieve annual US population estimates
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

-- 3. Establish annual and baseline comparisons
registration_comparison AS (
    SELECT
        r.*,
        p.population,

        LAG(r.total_registrations) OVER (
            ORDER BY r.reporting_year
        ) AS previous_year_registrations,

        FIRST_VALUE(r.total_registrations) OVER (
            ORDER BY r.reporting_year
        ) AS baseline_registrations,

        FIRST_VALUE(p.population) OVER (
            ORDER BY r.reporting_year
        ) AS baseline_population

    FROM annual_registrations r
    JOIN annual_population p
        ON r.reporting_year = p.reporting_year
)

-- 4. Calculate registration growth and demand indicators
SELECT
    reporting_year,
    total_registrations,
    adult_registrations,
    pediatric_registrations,
    population,

    total_registrations - previous_year_registrations
        AS annual_registration_change,

    ROUND(
        100.0 * (total_registrations
        - previous_year_registrations)
        / NULLIF(previous_year_registrations, 0), 2
    ) AS yoy_registration_growth_pct,

    ROUND(
        1000000.0 * total_registrations
        / NULLIF(population, 0), 2
    ) AS new_registrations_per_million,

    ROUND(
        100.0 * pediatric_registrations
        / NULLIF(total_registrations, 0), 2
    ) AS pediatric_registration_share_pct,

    ROUND(
        100.0 * (total_registrations
        - baseline_registrations)
        / NULLIF(baseline_registrations, 0), 2
    ) AS registration_growth_since_2021_pct,

    ROUND(
        100.0 * (population - baseline_population)
        / NULLIF(baseline_population, 0), 2
    ) AS population_growth_since_2021_pct

FROM registration_comparison
ORDER BY reporting_year;
