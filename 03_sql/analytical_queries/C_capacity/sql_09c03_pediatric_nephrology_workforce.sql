
/* =========================================================
   SQL-09C03 | Pediatric Nephrology Workforce
   Purpose: Compare pediatric workforce and transplant trends.
   Period: 2021-2025
   Sources: CAN_11, CAN_12, CAN_01, CAN_03
   Scope: National.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate pediatric nephrology workforce
WITH pediatric_workforce AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN v.status_code = 'reported'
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
        AND sp.specialty_code = 'pediatric_nephrology'
        AND p.reporting_year BETWEEN 2021 AND 2025

    GROUP BY p.reporting_year
),

-- 2. Aggregate national population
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

-- 3. Aggregate pediatric transplantation
pediatric_transplants AS (
    SELECT
        p.reporting_year,
        SUM(f.transplant_count) AS pediatric_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'living'
            THEN f.transplant_count ELSE 0
        END) AS living_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'deceased'
            THEN f.transplant_count ELSE 0
        END) AS deceased_transplants

    FROM fact_transplant f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_donor_type dt
        ON ds.donor_type_id = dt.donor_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_01'
        AND g.geography_level = 'national'
        AND a.age_group_code = 'pediatric'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 4. Aggregate pediatric waitlist demand
pediatric_waitlist AS (
    SELECT
        p.reporting_year,
        SUM(f.waitlist_count) AS pediatric_waitlist,

        SUM(CASE
            WHEN ws.status_code = 'active'
            THEN f.waitlist_count ELSE 0
        END) AS active_pediatric_waitlist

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
        AND g.geography_level = 'national'
        AND a.age_group_code = 'pediatric'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 5. Integrate workforce, demand and supply
annual_metrics AS (
    SELECT
        p.reporting_year,
        p.population,
        w.pediatric_nephrologists,
        t.pediatric_transplants,
        t.living_transplants,
        t.deceased_transplants,
        q.pediatric_waitlist,
        q.active_pediatric_waitlist

    FROM annual_population p
    LEFT JOIN pediatric_workforce w
        ON p.reporting_year = w.reporting_year
    LEFT JOIN pediatric_transplants t
        ON p.reporting_year = t.reporting_year
    LEFT JOIN pediatric_waitlist q
        ON p.reporting_year = q.reporting_year
)

-- 6. Calculate comparative indicators
SELECT
    reporting_year,
    population,
    pediatric_nephrologists,
    pediatric_waitlist,
    active_pediatric_waitlist,
    pediatric_transplants,
    living_transplants,
    deceased_transplants,

    ROUND(
        1000000.0 * pediatric_nephrologists
        / NULLIF(population, 0), 2
    ) AS pediatric_nephrologists_per_million_total_pop,

    ROUND(
        1.0 * pediatric_transplants
        / NULLIF(pediatric_nephrologists, 0), 2
    ) AS transplants_per_pediatric_nephrologist,

    ROUND(
        1.0 * active_pediatric_waitlist
        / NULLIF(pediatric_nephrologists, 0), 2
    ) AS active_waitlist_per_pediatric_nephrologist,

    ROUND(
        100.0 * (
            pediatric_nephrologists -
            FIRST_VALUE(pediatric_nephrologists) OVER (
                ORDER BY reporting_year
            )
        ) / NULLIF(
            FIRST_VALUE(pediatric_nephrologists) OVER (
                ORDER BY reporting_year
            ), 0
        ), 2
    ) AS workforce_growth_since_2021_pct,

    ROUND(
        100.0 * (
            pediatric_transplants -
            FIRST_VALUE(pediatric_transplants) OVER (
                ORDER BY reporting_year
            )
        ) / NULLIF(
            FIRST_VALUE(pediatric_transplants) OVER (
                ORDER BY reporting_year
            ), 0
        ), 2
    ) AS transplant_growth_since_2021_pct

FROM annual_metrics
ORDER BY reporting_year;
