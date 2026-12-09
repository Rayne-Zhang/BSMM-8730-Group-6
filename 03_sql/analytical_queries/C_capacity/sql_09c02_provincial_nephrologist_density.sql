
/* =========================================================
   SQL-09C02 | Provincial Nephrologist Density
   Purpose: Assess geographic workforce distribution.
   Period: 2021-2024
   Sources: CAN_11, CAN_12
   Scope: Canadian provinces.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate provincial nephrology workforce
WITH provincial_workforce AS (
    SELECT
        g.geography_id,
        g.geography_name,
        p.reporting_year,

        SUM(CASE
            WHEN sp.specialty_code = 'nephrology'
            THEN f.physician_count
        END) AS nephrologists,

        SUM(CASE
            WHEN sp.specialty_code = 'pediatric_nephrology'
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
        AND g.geography_level = 'province'
        AND p.reporting_year BETWEEN 2021 AND 2024
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        g.geography_name,
        p.reporting_year
),

-- 2. Retrieve provincial population estimates
provincial_population AS (
    SELECT
        g.geography_id,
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
        AND g.geography_level = 'province'
        AND p.reporting_year BETWEEN 2021 AND 2024
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        p.reporting_year
),

-- 3. Calculate provincial workforce density
provincial_metrics AS (
    SELECT
        w.*,
        p.population,

        w.nephrologists + w.pediatric_nephrologists
            AS total_nephrology_workforce,

        1000000.0 * w.nephrologists
            / NULLIF(p.population, 0)
            AS nephrologists_per_million,

        1000000.0 * w.pediatric_nephrologists
            / NULLIF(p.population, 0)
            AS pediatric_nephrologists_per_million,

        1000000.0 * (
            w.nephrologists + w.pediatric_nephrologists
        ) / NULLIF(p.population, 0)
            AS total_workforce_per_million

    FROM provincial_workforce w
    LEFT JOIN provincial_population p
        ON w.geography_id = p.geography_id
        AND w.reporting_year = p.reporting_year
),

-- 4. Establish historical comparisons
provincial_comparison AS (
    SELECT
        *,

        FIRST_VALUE(nephrologists) OVER (
            PARTITION BY geography_id
            ORDER BY reporting_year
        ) AS baseline_nephrologists,

        FIRST_VALUE(nephrologists_per_million) OVER (
            PARTITION BY geography_id
            ORDER BY reporting_year
        ) AS baseline_density,

        MIN(reporting_year) OVER (
            PARTITION BY geography_id
        ) AS baseline_year

    FROM provincial_metrics
)

-- 5. Present geographic indicators and rankings
SELECT
    reporting_year,
    geography_name,
    population,
    nephrologists,
    pediatric_nephrologists,
    total_nephrology_workforce,

    ROUND(nephrologists_per_million, 2)
        AS nephrologists_per_million,

    ROUND(pediatric_nephrologists_per_million, 2)
        AS pediatric_nephrologists_per_million,

    ROUND(total_workforce_per_million, 2)
        AS total_workforce_per_million,

    CASE WHEN baseline_year = 2021 THEN
        ROUND(
            100.0 * (nephrologists - baseline_nephrologists)
            / NULLIF(baseline_nephrologists, 0), 2
        )
    END AS nephrologist_growth_since_2021_pct,

    CASE WHEN baseline_year = 2021 THEN
        ROUND(
            100.0 * (
                nephrologists_per_million - baseline_density
            ) / NULLIF(baseline_density, 0), 2
        )
    END AS density_growth_since_2021_pct,

    CASE WHEN nephrologists_per_million IS NOT NULL THEN
        DENSE_RANK() OVER (
            PARTITION BY reporting_year
            ORDER BY nephrologists_per_million DESC
        )
    END AS nephrologist_density_rank

FROM provincial_comparison
ORDER BY
    reporting_year,
    nephrologist_density_rank IS NULL,
    nephrologist_density_rank;
