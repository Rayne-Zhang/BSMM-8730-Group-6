
/* =========================================================
   SQL-09B03 | DNC versus DCC Transplantation
   Purpose: Compare deceased donor transplant pathways.
   Period: 2021-2025
   Sources: CAN_01, USA_01, CAN_12, USA_06
   Scope: National, kidney-only, broad age groups.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate deceased donor transplants by subtype
WITH deceased_transplants AS (
    SELECT
        g.country_code,
        p.reporting_year,
        ds.subtype_code AS donor_subtype,
        SUM(f.transplant_count) AS total_transplants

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
        AND dt.donor_type_code = 'deceased'
        AND ds.subtype_code IN ('DNC', 'DCC')
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        g.country_code,
        p.reporting_year,
        ds.subtype_code
),

-- 2. Retrieve annual population estimates
annual_population AS (
    SELECT
        g.country_code,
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

    WHERE s.dataset_id IN ('CAN_12', 'USA_06')
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        g.country_code,
        p.reporting_year
),

-- 3. Establish deceased donor subtype shares and rates
subtype_metrics AS (
    SELECT
        t.*,
        p.population,

        SUM(t.total_transplants) OVER (
            PARTITION BY t.country_code, t.reporting_year
        ) AS deceased_transplant_total,

        1000000.0 * t.total_transplants
            / NULLIF(p.population, 0)
            AS transplants_per_million

    FROM deceased_transplants t
    JOIN annual_population p
        ON t.country_code = p.country_code
        AND t.reporting_year = p.reporting_year
),

-- 4. Establish annual and baseline comparisons
subtype_comparison AS (
    SELECT
        *,

        LAG(total_transplants) OVER (
            PARTITION BY country_code, donor_subtype
            ORDER BY reporting_year
        ) AS previous_year_transplants,

        FIRST_VALUE(total_transplants) OVER (
            PARTITION BY country_code, donor_subtype
            ORDER BY reporting_year
        ) AS baseline_transplants,

        FIRST_VALUE(transplants_per_million) OVER (
            PARTITION BY country_code, donor_subtype
            ORDER BY reporting_year
        ) AS baseline_transplant_rate

    FROM subtype_metrics
)

-- 5. Calculate subtype contribution and growth
SELECT
    country_code,
    reporting_year,
    donor_subtype,
    total_transplants,
    deceased_transplant_total,

    ROUND(
        100.0 * total_transplants
        / NULLIF(deceased_transplant_total, 0), 2
    ) AS deceased_subtype_share_pct,

    ROUND(
        transplants_per_million, 2
    ) AS transplants_per_million,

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
    ) AS growth_since_2021_pct,

    ROUND(
        100.0 * (transplants_per_million
        - baseline_transplant_rate)
        / NULLIF(baseline_transplant_rate, 0), 2
    ) AS rate_growth_since_2021_pct

FROM subtype_comparison
ORDER BY
    reporting_year,
    country_code,
    donor_subtype;
