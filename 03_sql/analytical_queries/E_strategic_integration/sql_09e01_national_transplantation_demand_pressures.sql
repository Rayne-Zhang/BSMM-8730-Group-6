
/* SQL-09E01 | Metadata Verification
   Purpose: Confirm demand dataset and dimension codes.
*/

USE kidney_transplant_analytics;

-- 1. Canadian waitlist snapshot classifications
SELECT DISTINCT
    s.dataset_id,
    o.organ_type_code,
    a.age_granularity,
    w.status_code

FROM fact_waitlist_snapshot f
JOIN dim_source s USING (source_id)
JOIN dim_geography g USING (geography_id)
JOIN dim_organ_type o USING (organ_type_id)
JOIN dim_age_group a USING (age_group_id)
JOIN dim_waitlist_status w USING (status_id)

WHERE g.country_code = 'CAN'
    AND g.geography_level = 'national'

ORDER BY 1, 2, 3, 4;

-- 2. US waitlist addition classifications
SELECT DISTINCT
    s.dataset_id,
    o.organ_type_code,
    a.age_granularity

FROM fact_waitlist_addition f
JOIN dim_source s USING (source_id)
JOIN dim_geography g USING (geography_id)
JOIN dim_organ_type o USING (organ_type_id)
JOIN dim_age_group a USING (age_group_id)

WHERE g.country_code = 'USA'
    AND g.geography_level = 'national'

ORDER BY 1, 2, 3;

SELECT DISTINCT
    s.dataset_id,
    o.organ_type_code,
    a.age_granularity,
    w.status_code
    

FROM fact_waitlist_snapshot f
JOIN dim_source s USING (source_id)
JOIN dim_geography g USING (geography_id)
JOIN dim_organ_type o USING (organ_type_id)
JOIN dim_age_group a USING (age_group_id)
JOIN dim_waitlist_status w USING (status_id)

WHERE g.country_code = 'CAN'
    AND g.geography_level = 'national'

ORDER BY 1, 2, 3, 4;



/* =========================================================
   SQL-09E01 | National Transplantation and Demand Pressures
   Purpose: Examine relative demand and supply trends.
   Period: 2021-2025
   Sources: CAN_01, CAN_03, CAN_12,
            USA_01, USA_05, USA_06
   Scope: National kidney-only transplantation.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Retrieve national populations
WITH population AS (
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

    GROUP BY
        p.reporting_year,
        g.country_code
),

-- 2. Aggregate Canadian waitlist demand
canadian_demand AS (
    SELECT
        p.reporting_year,

        SUM(f.waitlist_count)
            AS total_waitlist,

        SUM(CASE
            WHEN w.status_code = 'active'
            THEN f.waitlist_count
            ELSE 0
        END) AS active_waitlist,

        SUM(CASE
            WHEN w.status_code = 'on_hold'
            THEN f.waitlist_count
            ELSE 0
        END) AS on_hold_waitlist

    FROM fact_waitlist_snapshot f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_organ_type o USING (organ_type_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_waitlist_status w USING (status_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_03'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'CAN'
        AND g.geography_level = 'national'
        AND o.organ_type_code IN (
            'kidney_single', 'kidney_en_bloc'
        )
        AND a.age_granularity = 'broad'
        AND w.status_code IN ('active', 'on_hold')
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Aggregate US annual registration demand
us_demand AS (
    SELECT
        p.reporting_year,
        SUM(f.registration_count)
            AS annual_registrations

    FROM fact_waitlist_addition f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_organ_type o USING (organ_type_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'USA_05'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'USA'
        AND g.geography_level = 'national'
        AND o.organ_type_code = 'kidney'
        AND a.age_granularity = 'broad'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 4. Aggregate national transplantation activity
transplantation AS (
    SELECT
        p.reporting_year,
        g.country_code,
        SUM(f.transplant_count)
            AS total_transplants

    FROM fact_transplant f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_organ_type o USING (organ_type_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE p.reporting_year BETWEEN 2021 AND 2025
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND v.status_code = 'reported'
        AND (
            (
                g.country_code = 'CAN'
                AND s.dataset_id = 'CAN_01'
                AND o.organ_type_code IN (
                    'kidney_single', 'kidney_en_bloc'
                )
            )
            OR
            (
                g.country_code = 'USA'
                AND s.dataset_id = 'USA_01'
            )
        )

    GROUP BY
        p.reporting_year,
        g.country_code
),

-- 5. Integrate national demand and supply indicators
integrated AS (
    SELECT
        p.reporting_year,
        p.country_code,
        p.population,

        c.total_waitlist
            AS canadian_total_waitlist,

        c.active_waitlist
            AS canadian_active_waitlist,

        c.on_hold_waitlist
            AS canadian_on_hold_waitlist,

        u.annual_registrations
            AS us_annual_registrations,

        CASE
            WHEN p.country_code = 'CAN'
                THEN c.active_waitlist
            WHEN p.country_code = 'USA'
                THEN u.annual_registrations
        END AS demand_indicator_count,

        CASE
            WHEN p.country_code = 'CAN'
                THEN 'Active waitlist snapshot'
            WHEN p.country_code = 'USA'
                THEN 'Annual registration additions'
        END AS demand_indicator_definition,

        t.total_transplants

    FROM population p

    LEFT JOIN canadian_demand c
        ON p.reporting_year = c.reporting_year
        AND p.country_code = 'CAN'

    LEFT JOIN us_demand u
        ON p.reporting_year = u.reporting_year
        AND p.country_code = 'USA'

    LEFT JOIN transplantation t
        ON p.reporting_year = t.reporting_year
        AND p.country_code = t.country_code
),

-- 6. Calculate population-adjusted indicators
metrics AS (
    SELECT
        integrated.*,

        1000000.0 * demand_indicator_count
            / NULLIF(population, 0)
            AS demand_per_million,

        1000000.0 * total_transplants
            / NULLIF(population, 0)
            AS transplants_per_million

    FROM integrated
),

-- 7. Establish 2021 national baselines
baselines AS (
    SELECT
        metrics.*,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN demand_indicator_count
        END) OVER (
            PARTITION BY country_code
        ) AS baseline_demand,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN total_transplants
        END) OVER (
            PARTITION BY country_code
        ) AS baseline_transplants,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN demand_per_million
        END) OVER (
            PARTITION BY country_code
        ) AS baseline_demand_per_million,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN transplants_per_million
        END) OVER (
            PARTITION BY country_code
        ) AS baseline_transplants_per_million,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN population
        END) OVER (
            PARTITION BY country_code
        ) AS baseline_population

    FROM metrics
),

-- 8. Calculate indexed demand and supply trends
indices AS (
    SELECT
        baselines.*,

        100.0 * demand_indicator_count
            / NULLIF(baseline_demand, 0)
            AS demand_index,

        100.0 * total_transplants
            / NULLIF(baseline_transplants, 0)
            AS transplant_index,

        100.0 * demand_per_million
            / NULLIF(baseline_demand_per_million, 0)
            AS adjusted_demand_index,

        100.0 * transplants_per_million
            / NULLIF(
                baseline_transplants_per_million, 0
            ) AS adjusted_transplant_index

    FROM baselines
)

-- 9. Present integrated national demand pressures
SELECT
    reporting_year,
    country_code,
    population,
    canadian_total_waitlist,
    canadian_active_waitlist,
    canadian_on_hold_waitlist,
    us_annual_registrations,
    demand_indicator_count,
    demand_indicator_definition,
    total_transplants,

    ROUND(demand_per_million, 2)
        AS demand_per_million,

    ROUND(transplants_per_million, 2)
        AS transplants_per_million,

    ROUND(
        100.0 * population
        / NULLIF(baseline_population, 0), 2
    ) AS population_index,

    ROUND(demand_index, 2)
        AS demand_index,

    ROUND(transplant_index, 2)
        AS transplant_index,

    ROUND(demand_index - transplant_index, 2)
        AS demand_supply_growth_gap_pp,

    ROUND(adjusted_demand_index, 2)
        AS population_adjusted_demand_index,

    ROUND(adjusted_transplant_index, 2)
        AS population_adjusted_transplant_index,

    ROUND(
        adjusted_demand_index
        - adjusted_transplant_index, 2
    ) AS adjusted_demand_supply_gap_pp,

    CASE
        WHEN reporting_year = 2021
            THEN 'Baseline'
        WHEN demand_index > transplant_index
            THEN 'Demand growth exceeds supply growth'
        WHEN demand_index < transplant_index
            THEN 'Supply growth exceeds demand growth'
        WHEN demand_index = transplant_index
            THEN 'Equal relative growth'
        ELSE 'Insufficient data'
    END AS relative_growth_profile

FROM indices

ORDER BY
    country_code,
    reporting_year;
