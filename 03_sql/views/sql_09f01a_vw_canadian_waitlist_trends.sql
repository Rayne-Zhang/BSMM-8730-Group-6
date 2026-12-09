/* =========================================================
   SQL-09F01A | Canadian Kidney Waitlist Trends View
   Purpose: Provide Power BI-ready waitlist growth indicators.
   Period: 2021-2025
   Sources: CAN_03, CAN_12
   Reference: SQL-09A01
   Scope: National, kidney-only, reported observations.
   ========================================================= */

USE kidney_transplant_analytics;

CREATE OR REPLACE VIEW vw_canadian_waitlist_trends AS

-- 1. Aggregate annual waitlist counts
WITH annual_waitlist AS (
    SELECT
        p.reporting_year,
        SUM(f.waitlist_count) AS waitlisted_patients
    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id = 'CAN_03'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY p.reporting_year
),

-- 2. Retrieve annual population estimates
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
    WHERE s.dataset_id = 'CAN_12'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
    GROUP BY p.reporting_year
),

-- 3. Establish previous-year and baseline values
combined AS (
    SELECT
        w.reporting_year,
        w.waitlisted_patients,
        p.population,
        LAG(w.waitlisted_patients) OVER (
            ORDER BY w.reporting_year
        ) AS previous_year_waitlist,
        FIRST_VALUE(w.waitlisted_patients) OVER (
            ORDER BY w.reporting_year
        ) AS baseline_waitlist,
        FIRST_VALUE(p.population) OVER (
            ORDER BY w.reporting_year
        ) AS baseline_population
    FROM annual_waitlist w
    JOIN annual_population p
        ON w.reporting_year = p.reporting_year
)

-- 4. Calculate growth and population-adjusted indicators
SELECT
    reporting_year,
    waitlisted_patients,
    population,

    waitlisted_patients - previous_year_waitlist
        AS annual_patient_change,

    ROUND(
        100.0 *
        (waitlisted_patients - previous_year_waitlist)
        / NULLIF(previous_year_waitlist, 0), 2
    ) AS yoy_waitlist_growth_pct,

    ROUND(
        1000000.0 * waitlisted_patients
        / NULLIF(population, 0), 2
    ) AS waitlisted_patients_per_million,

    ROUND(
        100.0 *
        (waitlisted_patients - baseline_waitlist)
        / NULLIF(baseline_waitlist, 0), 2
    ) AS waitlist_growth_since_2021_pct,

    ROUND(
        100.0 *
        (population - baseline_population)
        / NULLIF(baseline_population, 0), 2
    ) AS population_growth_since_2021_pct

FROM combined;


-- 5. Validate analytical view
SELECT *
FROM vw_canadian_waitlist_trends
ORDER BY reporting_year;