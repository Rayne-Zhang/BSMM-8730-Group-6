
/* =========================================================
   SQL-09C01 | Nephrology Workforce Trends
   Purpose: Assess workforce growth and population density.
   Period: 2021-2025
   Sources: CAN_11, CAN_12
   Scope: National.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate annual nephrology workforce
WITH annual_workforce AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN sp.specialty_code = 'nephrology'
            AND v.status_code = 'reported'
            THEN f.physician_count
        END) AS nephrologists,

        SUM(CASE
            WHEN sp.specialty_code = 'pediatric_nephrology'
            AND v.status_code = 'reported'
            THEN f.physician_count
        END) AS pediatric_nephrologists

    FROM fact_nephrology_workforce f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_specialty sp
        ON f.specialty_id = sp.specialty_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_11'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025

    GROUP BY p.reporting_year
),

-- 2. Retrieve national population estimates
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

    WHERE s.dataset_id = 'CAN_12'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Calculate workforce totals and density
annual_metrics AS (
    SELECT
        p.reporting_year,
        p.population,
        w.nephrologists,
        w.pediatric_nephrologists,

        w.nephrologists + w.pediatric_nephrologists
            AS total_nephrology_workforce,

        1000000.0 * (
            w.nephrologists + w.pediatric_nephrologists
        ) / NULLIF(p.population, 0)
            AS workforce_per_million

    FROM annual_population p
    LEFT JOIN annual_workforce w
        ON p.reporting_year = w.reporting_year
),

-- 4. Establish historical comparisons
annual_comparison AS (
    SELECT
        *,

        LAG(total_nephrology_workforce) OVER (
            ORDER BY reporting_year
        ) AS previous_year_workforce,

        FIRST_VALUE(total_nephrology_workforce) OVER (
            ORDER BY reporting_year
        ) AS baseline_workforce,

        FIRST_VALUE(population) OVER (
            ORDER BY reporting_year
        ) AS baseline_population,

        FIRST_VALUE(workforce_per_million) OVER (
            ORDER BY reporting_year
        ) AS baseline_workforce_density

    FROM annual_metrics
)

-- 5. Present workforce and population growth
SELECT
    reporting_year,
    population,
    nephrologists,
    pediatric_nephrologists,
    total_nephrology_workforce,

    ROUND(workforce_per_million, 2)
        AS workforce_per_million,

    ROUND(
        100.0 * pediatric_nephrologists
        / NULLIF(total_nephrology_workforce, 0), 2
    ) AS pediatric_workforce_share_pct,

    total_nephrology_workforce - previous_year_workforce
        AS annual_workforce_change,

    ROUND(
        100.0 * (
            total_nephrology_workforce
            - previous_year_workforce
        ) / NULLIF(previous_year_workforce, 0), 2
    ) AS workforce_yoy_growth_pct,

    ROUND(
        100.0 * (
            total_nephrology_workforce
            - baseline_workforce
        ) / NULLIF(baseline_workforce, 0), 2
    ) AS workforce_growth_since_2021_pct,

    ROUND(
        100.0 * (population - baseline_population)
        / NULLIF(baseline_population, 0), 2
    ) AS population_growth_since_2021_pct,

    ROUND(
        100.0 * (
            workforce_per_million
            - baseline_workforce_density
        ) / NULLIF(baseline_workforce_density, 0), 2
    ) AS density_growth_since_2021_pct

FROM annual_comparison
ORDER BY reporting_year;
