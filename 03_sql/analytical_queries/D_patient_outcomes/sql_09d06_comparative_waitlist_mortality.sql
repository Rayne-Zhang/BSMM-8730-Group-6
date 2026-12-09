
/* =========================================================
   SQL-09D06 | Comparative Waitlist Mortality
   Purpose: Compare reported death-related outcome trends.
   Period: 2021-2025
   Sources: CAN_05, CAN_12, USA_03, USA_06
   Scope: National kidney waitlist outcomes.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate Canadian reported deaths
WITH canadian_deaths AS (
    SELECT
        p.reporting_year,
        g.country_code,
        SUM(f.outcome_count) AS reported_deaths

    FROM fact_waitlist_outcome f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_outcome o USING (outcome_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_05'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'CAN'
        AND g.geography_level = 'national'
        AND o.outcome_code = 'can_death'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year, g.country_code
),

-- 2. Aggregate US reported death-related removals
us_deaths AS (
    SELECT
        p.reporting_year,
        g.country_code,
        SUM(f.outcome_count) AS reported_deaths

    FROM fact_waitlist_outcome f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_outcome o USING (outcome_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'USA_03'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'USA'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND o.outcome_code = 'usa_died'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year, g.country_code
),

-- 3. Consolidate country observations
deaths AS (
    SELECT * FROM canadian_deaths
    UNION ALL
    SELECT * FROM us_deaths
),

-- 4. Retrieve national populations
population AS (
    SELECT
        p.reporting_year,
        g.country_code,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE p.reporting_year BETWEEN 2021 AND 2025
        AND g.geography_level = 'national'
        AND v.status_code = 'reported'
        AND (
            (g.country_code = 'CAN'
                AND s.dataset_id = 'CAN_12')
            OR
            (g.country_code = 'USA'
                AND s.dataset_id = 'USA_06')
        )

    GROUP BY p.reporting_year, g.country_code
),

-- 5. Calculate population-adjusted indicators
metrics AS (
    SELECT
        d.reporting_year,
        d.country_code,
        p.population,
        d.reported_deaths,

        1000000.0 * d.reported_deaths
            / NULLIF(p.population, 0)
            AS reported_deaths_per_million

    FROM deaths d
    LEFT JOIN population p
        ON d.reporting_year = p.reporting_year
        AND d.country_code = p.country_code
),

-- 6. Establish country-specific historical benchmarks
trends AS (
    SELECT
        metrics.*,

        LAG(reported_deaths) OVER (
            PARTITION BY country_code
            ORDER BY reporting_year
        ) AS previous_year_deaths,

        FIRST_VALUE(reported_deaths) OVER (
            PARTITION BY country_code
            ORDER BY reporting_year
        ) AS baseline_deaths,

        FIRST_VALUE(reported_deaths_per_million) OVER (
            PARTITION BY country_code
            ORDER BY reporting_year
        ) AS baseline_deaths_per_million

    FROM metrics
)

-- 7. Present comparative descriptive trends
SELECT
    reporting_year,
    country_code,
    population,
    reported_deaths,

    CASE
        WHEN country_code = 'CAN'
            THEN 'Reported waitlist deaths'
        WHEN country_code = 'USA'
            THEN 'Death-related registration removals'
    END AS reporting_basis,

    ROUND(reported_deaths_per_million, 2)
        AS reported_deaths_per_million,

    ROUND(
        100.0 * (
            reported_deaths - previous_year_deaths
        ) / NULLIF(previous_year_deaths, 0), 2
    ) AS annual_change_pct,

    ROUND(
        100.0 * (
            reported_deaths - baseline_deaths
        ) / NULLIF(baseline_deaths, 0), 2
    ) AS death_count_growth_since_2021_pct,

    ROUND(
        100.0 * (
            reported_deaths_per_million
            - baseline_deaths_per_million
        ) / NULLIF(baseline_deaths_per_million, 0), 2
    ) AS population_adjusted_growth_pct,

    ROUND(
        100.0 * reported_deaths
        / NULLIF(baseline_deaths, 0), 2
    ) AS death_count_index,

    ROUND(
        100.0 * reported_deaths_per_million
        / NULLIF(baseline_deaths_per_million, 0), 2
    ) AS population_adjusted_death_index

FROM trends

ORDER BY reporting_year, country_code;
