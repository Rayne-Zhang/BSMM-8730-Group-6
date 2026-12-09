
/* =========================================================
   SQL-09D01 | Canadian Waitlist Mortality Trends
   Purpose: Examine annual waitlist deaths.
   Period: 2021-2025
   Sources: CAN_05, CAN_12
   Scope: National kidney waitlist mortality.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate reported waitlist deaths
WITH mortality AS (
    SELECT
        p.reporting_year,
        SUM(f.outcome_count) AS waitlist_deaths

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

    GROUP BY p.reporting_year
),

-- 2. Retrieve national population
population AS (
    SELECT
        p.reporting_year,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_12'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'CAN'
        AND g.geography_level = 'national'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Calculate population-adjusted indicators
metrics AS (
    SELECT
        m.reporting_year,
        p.population,
        m.waitlist_deaths,

        1000000.0 * m.waitlist_deaths
            / NULLIF(p.population, 0)
            AS deaths_per_million_population

    FROM mortality m
    LEFT JOIN population p USING (reporting_year)
),

-- 4. Establish historical benchmarks
trends AS (
    SELECT
        metrics.*,

        LAG(waitlist_deaths) OVER (
            ORDER BY reporting_year
        ) AS previous_year_deaths,

        FIRST_VALUE(waitlist_deaths) OVER (
            ORDER BY reporting_year
        ) AS baseline_deaths,

        FIRST_VALUE(deaths_per_million_population) OVER (
            ORDER BY reporting_year
        ) AS baseline_deaths_per_million

    FROM metrics
)

-- 5. Present annual mortality trends
SELECT
    reporting_year,
    population,
    waitlist_deaths,

    ROUND(deaths_per_million_population, 2)
        AS deaths_per_million_population,

    waitlist_deaths - previous_year_deaths
        AS annual_death_count_change,

    ROUND(
        100.0 * (waitlist_deaths - previous_year_deaths)
        / NULLIF(previous_year_deaths, 0), 2
    ) AS annual_change_pct,

    ROUND(
        100.0 * (waitlist_deaths - baseline_deaths)
        / NULLIF(baseline_deaths, 0), 2
    ) AS death_count_growth_since_2021_pct,

    ROUND(
        100.0 * (
            deaths_per_million_population
            - baseline_deaths_per_million
        )
        / NULLIF(baseline_deaths_per_million, 0), 2
    ) AS population_adjusted_growth_since_2021_pct,

    SUM(waitlist_deaths) OVER (
        ORDER BY reporting_year
    ) AS cumulative_waitlist_deaths

FROM trends
ORDER BY reporting_year;
