
/* =========================================================
   SQL-09B01 | Comparative Kidney Transplant Trends
   Purpose: Compare transplantation activity and growth.
   Period: 2021-2025
   Sources: CAN_01, USA_01, CAN_12, USA_06
   Scope: National, kidney-only, broad age groups.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate annual kidney transplants by country
WITH annual_transplants AS (
    SELECT
        g.country_code,
        p.reporting_year,
        SUM(f.transplant_count) AS total_transplants

    FROM fact_transplant f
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

    WHERE s.dataset_id IN ('CAN_01', 'USA_01')
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        g.country_code,
        p.reporting_year
),

-- 2. Retrieve annual national population estimates
annual_population AS (
    SELECT
        g.country_code,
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

    WHERE s.dataset_id IN ('CAN_12', 'USA_06')
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        g.country_code,
        p.reporting_year
),

-- 3. Establish population-adjusted transplant activity
annual_metrics AS (
    SELECT
        t.country_code,
        t.reporting_year,
        t.total_transplants,
        p.population,

        1000000.0 * t.total_transplants
            / NULLIF(p.population, 0)
            AS transplants_per_million

    FROM annual_transplants t
    JOIN annual_population p
        ON t.country_code = p.country_code
        AND t.reporting_year = p.reporting_year
),

-- 4. Establish historical comparisons
annual_comparison AS (
    SELECT
        *,

        LAG(total_transplants) OVER (
            PARTITION BY country_code
            ORDER BY reporting_year
        ) AS previous_year_transplants,

        FIRST_VALUE(total_transplants) OVER (
            PARTITION BY country_code
            ORDER BY reporting_year
        ) AS baseline_transplants,

        FIRST_VALUE(transplants_per_million) OVER (
            PARTITION BY country_code
            ORDER BY reporting_year
        ) AS baseline_transplant_rate

    FROM annual_metrics
)

-- 5. Calculate annual and cumulative growth
SELECT
    country_code,
    reporting_year,
    total_transplants,
    population,

    ROUND(
        transplants_per_million, 2
    ) AS transplants_per_million,

    total_transplants - previous_year_transplants
        AS annual_transplant_change,

    ROUND(
        100.0 * (total_transplants
        - previous_year_transplants)
        / NULLIF(previous_year_transplants, 0), 2
    ) AS yoy_transplant_growth_pct,

    ROUND(
        100.0 * (total_transplants
        - baseline_transplants)
        / NULLIF(baseline_transplants, 0), 2
    ) AS transplant_growth_since_2021_pct,

    ROUND(
        100.0 * (transplants_per_million
        - baseline_transplant_rate)
        / NULLIF(baseline_transplant_rate, 0), 2
    ) AS rate_growth_since_2021_pct

FROM annual_comparison
ORDER BY reporting_year, country_code;
