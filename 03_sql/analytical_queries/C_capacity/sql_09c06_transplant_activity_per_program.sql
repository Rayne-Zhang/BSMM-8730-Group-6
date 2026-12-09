
/* =========================================================
   SQL-09C06 | Transplant Activity per Program
   Purpose: Compare transplantation volumes per program.
   Period: 2024
   Sources: CAN_01, CAN_12, CAN_13
   Scope: National and reporting provinces.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate kidney transplant programs
WITH transplant_programs AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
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
        AND g.geography_level IN ('national', 'province')

    GROUP BY
        g.geography_id,
        g.geography_name,
        g.geography_level
),

-- 2. Aggregate kidney transplantation activity
transplant_activity AS (
    SELECT
        g.geography_id,
        SUM(f.transplant_count) AS total_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'living'
            THEN f.transplant_count ELSE 0
        END) AS living_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'deceased'
            THEN f.transplant_count ELSE 0
        END) AS deceased_transplants,

        SUM(CASE
            WHEN ds.subtype_code = 'DNC'
            THEN f.transplant_count ELSE 0
        END) AS dnc_transplants,

        SUM(CASE
            WHEN ds.subtype_code = 'DCC'
            THEN f.transplant_count ELSE 0
        END) AS dcc_transplants

    FROM fact_transplant f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_organ_type o
        ON f.organ_type_id = o.organ_type_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_donor_type dt
        ON ds.donor_type_id = dt.donor_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_01'
        AND p.reporting_year = 2024
        AND a.age_granularity = 'broad'
       AND o.organ_type_code IN (
    'kidney_single',
    'kidney_en_bloc'
)
        
        AND v.status_code = 'reported'
        AND g.geography_level IN ('national', 'province')

    GROUP BY g.geography_id
),

-- 3. Retrieve population estimates
population AS (
    SELECT
        g.geography_id,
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
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'
        AND g.geography_level IN ('national', 'province')

    GROUP BY g.geography_id
),

-- 4. Integrate infrastructure and activity
program_metrics AS (
    SELECT
        t.geography_name,
        t.geography_level,
        p.population,
        t.transplant_programs,
        a.total_transplants,
        a.living_transplants,
        a.deceased_transplants,
        a.dnc_transplants,
        a.dcc_transplants,

        1.0 * a.total_transplants
            / NULLIF(t.transplant_programs, 0)
            AS transplants_per_program,

        1000000.0 * a.total_transplants
            / NULLIF(p.population, 0)
            AS transplants_per_million,

        1000000.0 * t.transplant_programs
            / NULLIF(p.population, 0)
            AS programs_per_million

    FROM transplant_programs t
    LEFT JOIN transplant_activity a
        ON t.geography_id = a.geography_id
    LEFT JOIN population p
        ON t.geography_id = p.geography_id
),

-- 5. Establish national benchmark
national_benchmark AS (
    SELECT
        transplants_per_program AS national_activity_per_program,
        total_transplants AS national_transplants,
        transplant_programs AS national_programs

    FROM program_metrics
    WHERE geography_level = 'national'
)

-- 6. Present activity and relative indicators
SELECT
    2024 AS reporting_year,
    m.geography_name,
    m.geography_level,
    m.population,
    m.transplant_programs,
    m.total_transplants,
    m.living_transplants,
    m.deceased_transplants,
    m.dnc_transplants,
    m.dcc_transplants,

    ROUND(m.transplants_per_program, 2)
        AS transplants_per_program,

    ROUND(
        1.0 * m.living_transplants
        / NULLIF(m.transplant_programs, 0), 2
    ) AS living_transplants_per_program,

    ROUND(
        1.0 * m.deceased_transplants
        / NULLIF(m.transplant_programs, 0), 2
    ) AS deceased_transplants_per_program,

    ROUND(m.transplants_per_million, 2)
        AS transplants_per_million,

    ROUND(m.programs_per_million, 2)
        AS programs_per_million,

    ROUND(
        100.0 * m.transplants_per_program
        / NULLIF(n.national_activity_per_program, 0), 2
    ) AS national_activity_index,

    ROUND(
        100.0 * m.total_transplants
        / NULLIF(n.national_transplants, 0), 2
    ) AS national_transplant_share_pct,

    ROUND(
        100.0 * m.transplant_programs
        / NULLIF(n.national_programs, 0), 2
    ) AS national_program_share_pct,

    CASE
        WHEN m.geography_level <> 'national'
        AND m.transplants_per_program IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY m.geography_level
            ORDER BY m.transplants_per_program DESC
        )
    END AS activity_per_program_rank

FROM program_metrics m
CROSS JOIN national_benchmark n

ORDER BY
    CASE
        WHEN m.geography_level = 'national' THEN 0
        ELSE 1
    END,
    m.transplants_per_program DESC;
