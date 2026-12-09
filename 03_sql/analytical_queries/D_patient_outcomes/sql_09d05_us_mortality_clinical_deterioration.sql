
/* =========================================================
   SQL-09D05 | US Mortality and Clinical Deterioration
   Purpose: Examine death and clinical deterioration trends.
   Period: 2021-2025
   Sources: USA_03, USA_06
   Scope: National kidney waitlist registration removals.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate annual removal outcomes
WITH outcomes AS (
    SELECT
        p.reporting_year,
        SUM(f.outcome_count) AS total_removals,

        SUM(CASE
            WHEN o.outcome_code = 'usa_died'
            THEN f.outcome_count
        END) AS waitlist_deaths,

        SUM(CASE
            WHEN o.outcome_code =
                'usa_too_sick_to_transplant'
            THEN f.outcome_count
        END) AS too_sick_removals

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

    WHERE s.dataset_id = 'USA_06'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'USA'
        AND g.geography_level = 'national'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Calculate clinical outcome indicators
metrics AS (
    SELECT
        o.reporting_year,
        p.population,
        o.total_removals,
        o.waitlist_deaths,
        o.too_sick_removals,

        o.waitlist_deaths + o.too_sick_removals
            AS combined_clinical_removals,

        1000000.0 * o.waitlist_deaths
            / NULLIF(p.population, 0)
            AS deaths_per_million,

        1000000.0 * o.too_sick_removals
            / NULLIF(p.population, 0)
            AS too_sick_per_million,

        1000000.0 * (
            o.waitlist_deaths + o.too_sick_removals
        ) / NULLIF(p.population, 0)
            AS combined_clinical_per_million

    FROM outcomes o
    LEFT JOIN population p USING (reporting_year)
),

-- 4. Establish historical benchmarks
trends AS (
    SELECT
        metrics.*,

        FIRST_VALUE(waitlist_deaths) OVER (
            ORDER BY reporting_year
        ) AS baseline_deaths,

        FIRST_VALUE(too_sick_removals) OVER (
            ORDER BY reporting_year
        ) AS baseline_too_sick,

        FIRST_VALUE(combined_clinical_removals) OVER (
            ORDER BY reporting_year
        ) AS baseline_combined,

        FIRST_VALUE(combined_clinical_per_million) OVER (
            ORDER BY reporting_year
        ) AS baseline_combined_per_million

    FROM metrics
)

-- 5. Present clinical removal trends
SELECT
    reporting_year,
    population,
    total_removals,
    waitlist_deaths,
    too_sick_removals,
    combined_clinical_removals,

    ROUND(deaths_per_million, 2)
        AS deaths_per_million,

    ROUND(too_sick_per_million, 2)
        AS too_sick_per_million,

    ROUND(combined_clinical_per_million, 2)
        AS combined_clinical_per_million,

    ROUND(
        100.0 * waitlist_deaths
        / NULLIF(total_removals, 0), 2
    ) AS death_share_of_removals_pct,

    ROUND(
        100.0 * too_sick_removals
        / NULLIF(total_removals, 0), 2
    ) AS too_sick_share_of_removals_pct,

    ROUND(
        100.0 * combined_clinical_removals
        / NULLIF(total_removals, 0), 2
    ) AS combined_clinical_share_pct,

    ROUND(
        1.0 * too_sick_removals
        / NULLIF(waitlist_deaths, 0), 2
    ) AS too_sick_to_death_ratio,

    ROUND(
        100.0 * too_sick_removals
        / NULLIF(combined_clinical_removals, 0), 2
    ) AS too_sick_share_of_clinical_removals_pct,

    ROUND(
        100.0 * (waitlist_deaths - baseline_deaths)
        / NULLIF(baseline_deaths, 0), 2
    ) AS death_growth_since_2021_pct,

    ROUND(
        100.0 * (too_sick_removals - baseline_too_sick)
        / NULLIF(baseline_too_sick, 0), 2
    ) AS too_sick_growth_since_2021_pct,

    ROUND(
        100.0 * (
            combined_clinical_removals - baseline_combined
        ) / NULLIF(baseline_combined, 0), 2
    ) AS combined_growth_since_2021_pct,

    ROUND(
        100.0 * (
            combined_clinical_per_million
            - baseline_combined_per_million
        ) / NULLIF(baseline_combined_per_million, 0), 2
    ) AS population_adjusted_combined_growth_pct,

    SUM(combined_clinical_removals) OVER (
        ORDER BY reporting_year
    ) AS cumulative_clinical_removals

FROM trends
ORDER BY reporting_year;
