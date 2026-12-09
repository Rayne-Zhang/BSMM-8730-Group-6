
/* =========================================================
   SQL-09C07 | Waitlist Burden Relative to Workforce
   Purpose: Compare active waitlist demand with capacity.
   Period: 2024
   Sources: CAN_03, CAN_11, CAN_12, CAN_13
   Scope: National and reporting provinces.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate active kidney waitlist demand
WITH waitlist_demand AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
        SUM(f.waitlist_count) AS active_waitlist

    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_waitlist_status ws
        ON f.status_id = ws.status_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_03'
        AND p.reporting_year = 2024
        AND a.age_group_code IN ('adult', 'pediatric')
        AND ws.status_code = 'active'
        AND v.status_code = 'reported'
        AND g.geography_level IN ('national', 'province')

    GROUP BY
        g.geography_id,
        g.geography_name,
        g.geography_level
),

-- 2. Aggregate general nephrology workforce
workforce AS (
    SELECT
        g.geography_id,
        SUM(f.physician_count) AS nephrologists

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
        AND p.reporting_year = 2024
        AND sp.specialty_code = 'nephrology'
        AND v.status_code = 'reported'

    GROUP BY g.geography_id
),

-- 3. Aggregate kidney transplant programs
transplant_programs AS (
    SELECT
        g.geography_id,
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
        AND p.reporting_year = 2024
        AND i.infrastructure_code = 'kidney_transplant_program'
        AND v.status_code = 'reported'

    GROUP BY g.geography_id
),

-- 4. Retrieve population estimates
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

    GROUP BY g.geography_id
),

-- 5. Integrate demand and capacity indicators
capacity_metrics AS (
    SELECT
        d.geography_name,
        d.geography_level,
        p.population,
        d.active_waitlist,
        w.nephrologists,
        t.transplant_programs,

        1000000.0 * d.active_waitlist
            / NULLIF(p.population, 0)
            AS active_waitlist_per_million,

        1000000.0 * w.nephrologists
            / NULLIF(p.population, 0)
            AS nephrologists_per_million,

        1.0 * d.active_waitlist
            / NULLIF(w.nephrologists, 0)
            AS active_waitlist_per_nephrologist,

        1.0 * d.active_waitlist
            / NULLIF(t.transplant_programs, 0)
            AS active_waitlist_per_program

    FROM waitlist_demand d
    LEFT JOIN workforce w
        ON d.geography_id = w.geography_id
    LEFT JOIN transplant_programs t
        ON d.geography_id = t.geography_id
    LEFT JOIN population p
        ON d.geography_id = p.geography_id
),

-- 6. Establish national benchmarks
national_benchmark AS (
    SELECT
        active_waitlist_per_nephrologist
            AS national_workforce_burden,
        active_waitlist_per_program
            AS national_program_burden

    FROM capacity_metrics
    WHERE geography_level = 'national'
)

-- 7. Present relative demand-capacity indicators
SELECT
    2024 AS reporting_year,
    m.geography_name,
    m.geography_level,
    m.population,
    m.active_waitlist,
    m.nephrologists,
    m.transplant_programs,

    ROUND(m.active_waitlist_per_million, 2)
        AS active_waitlist_per_million,

    ROUND(m.nephrologists_per_million, 2)
        AS nephrologists_per_million,

    ROUND(m.active_waitlist_per_nephrologist, 2)
        AS active_waitlist_per_nephrologist,

    ROUND(m.active_waitlist_per_program, 2)
        AS active_waitlist_per_program,

    ROUND(
        100.0 * m.active_waitlist_per_nephrologist
        / NULLIF(n.national_workforce_burden, 0), 2
    ) AS workforce_burden_index,

    ROUND(
        100.0 * m.active_waitlist_per_program
        / NULLIF(n.national_program_burden, 0), 2
    ) AS program_burden_index,

    CASE
        WHEN m.geography_level <> 'national'
        AND m.active_waitlist_per_nephrologist IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY m.geography_level
            ORDER BY m.active_waitlist_per_nephrologist DESC
        )
    END AS workforce_burden_rank,

    CASE
        WHEN m.geography_level <> 'national'
        AND m.active_waitlist_per_program IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY m.geography_level
            ORDER BY m.active_waitlist_per_program DESC
        )
    END AS program_burden_rank

FROM capacity_metrics m
CROSS JOIN national_benchmark n

ORDER BY
    CASE
        WHEN m.geography_level = 'national' THEN 0
        ELSE 1
    END,
    m.active_waitlist_per_nephrologist DESC;
