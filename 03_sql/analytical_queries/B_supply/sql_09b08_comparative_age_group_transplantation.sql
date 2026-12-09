
/* =========================================================
   SQL-09B08 | Age Group Transplantation
   Purpose: Compare adult and pediatric transplant activity.
   Period: 2021-2025
   Sources: CAN_01, USA_01
   Scope: National, kidney-only, broad age groups.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate transplantation by recipient age group
WITH age_transplants AS (
    SELECT
        g.country_code,
        p.reporting_year,
        a.age_group_code AS age_group,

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
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_donor_type dt
        ON ds.donor_type_id = dt.donor_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id IN ('CAN_01', 'USA_01')
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND a.age_group_code IN ('adult', 'pediatric')
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        g.country_code,
        p.reporting_year,
        a.age_group_code
),

-- 2. Establish annual totals and historical comparisons
age_comparison AS (
    SELECT
        *,

        SUM(total_transplants) OVER (
            PARTITION BY country_code, reporting_year
        ) AS annual_transplant_total,

        LAG(total_transplants) OVER (
            PARTITION BY country_code, age_group
            ORDER BY reporting_year
        ) AS previous_year_transplants,

        FIRST_VALUE(total_transplants) OVER (
            PARTITION BY country_code, age_group
            ORDER BY reporting_year
        ) AS baseline_transplants

    FROM age_transplants
)

-- 3. Calculate age and donor pathway indicators
SELECT
    country_code,
    reporting_year,
    age_group,
    total_transplants,
    annual_transplant_total,
    living_transplants,
    deceased_transplants,
    dnc_transplants,
    dcc_transplants,

    ROUND(
        100.0 * total_transplants
        / NULLIF(annual_transplant_total, 0), 2
    ) AS age_group_share_pct,

    ROUND(
        100.0 * living_transplants
        / NULLIF(total_transplants, 0), 2
    ) AS living_share_pct,

    ROUND(
        100.0 * dcc_transplants
        / NULLIF(deceased_transplants, 0), 2
    ) AS dcc_share_of_deceased_pct,

    total_transplants - previous_year_transplants
        AS annual_transplant_change,

    ROUND(
        100.0 * (total_transplants
        - previous_year_transplants)
        / NULLIF(previous_year_transplants, 0), 2
    ) AS yoy_growth_pct,

    ROUND(
        100.0 * (total_transplants
        - baseline_transplants)
        / NULLIF(baseline_transplants, 0), 2
    ) AS growth_since_2021_pct

FROM age_comparison
ORDER BY
    reporting_year,
    country_code,
    age_group;
