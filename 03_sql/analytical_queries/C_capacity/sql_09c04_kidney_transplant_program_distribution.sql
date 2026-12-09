
/* =========================================================
   SQL-09C04 | Kidney Transplant Program Distribution
   Purpose: Assess geographic transplant infrastructure.
   Period: 2024
   Sources: CAN_13, CAN_12
   Scope: National and provincial.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate reported kidney transplant programs
WITH transplant_programs AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year,
        SUM(f.facility_count) AS transplant_programs

    FROM fact_healthcare_infrastructure f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_infrastructure_type i
        ON f.infrastructure_type_id = i.infrastructure_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_13'
        AND i.infrastructure_code = 'kidney_transplant_program'
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year
),

-- 2. Retrieve corresponding population estimates
population AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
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
        AND g.geography_level IN (
            'national', 'province', 'territory'
        )
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year
),

-- 3. Establish national benchmarks
national_benchmark AS (
    SELECT
        t.transplant_programs AS national_programs,
        p.population AS national_population

    FROM transplant_programs t
    JOIN population p
        ON t.geography_id = p.geography_id
        AND t.reporting_year = p.reporting_year

    WHERE t.geography_level = 'national'
),

-- 4. Calculate infrastructure indicators
geographic_metrics AS (
    SELECT
        p.reporting_year,
        p.geography_name,
        p.geography_level,
        p.population,
        t.transplant_programs,
        n.national_programs,
        n.national_population,

        1000000.0 * t.transplant_programs
            / NULLIF(p.population, 0)
            AS programs_per_million,

        1.0 * p.population
            / NULLIF(t.transplant_programs, 0)
            AS population_per_program

    FROM population p
    LEFT JOIN transplant_programs t
        ON p.geography_id = t.geography_id
        AND p.reporting_year = t.reporting_year

    CROSS JOIN national_benchmark n
)

-- 5. Present distribution and relative availability
SELECT
    reporting_year,
    geography_name,
    geography_level,
    population,
    transplant_programs,

    ROUND(programs_per_million, 2)
        AS programs_per_million,

    ROUND(population_per_program, 0)
        AS population_per_program,

    ROUND(
        100.0 * transplant_programs
        / NULLIF(national_programs, 0), 2
    ) AS national_program_share_pct,

    ROUND(
        100.0 * population
        / NULLIF(national_population, 0), 2
    ) AS national_population_share_pct,

    ROUND(
        (100.0 * transplant_programs
            / NULLIF(national_programs, 0))
        -
        (100.0 * population
            / NULLIF(national_population, 0)), 2
    ) AS program_population_share_gap_pp,

    CASE
        WHEN transplant_programs IS NULL
            THEN 'Not reported'
        WHEN transplant_programs = 0
            THEN 'Reported zero'
        ELSE 'Reported programs'
    END AS reporting_status,

    CASE
        WHEN programs_per_million IS NOT NULL
        AND geography_level <> 'national'
        THEN DENSE_RANK() OVER (
            PARTITION BY
                CASE
                    WHEN geography_level = 'national'
                    THEN 'national'
                    ELSE 'subnational'
                END
            ORDER BY programs_per_million DESC
        )
    END AS program_density_rank

FROM geographic_metrics
ORDER BY
    CASE
        WHEN geography_level = 'national' THEN 0
        ELSE 1
    END,
    programs_per_million IS NULL,
    programs_per_million DESC,
    geography_name;
