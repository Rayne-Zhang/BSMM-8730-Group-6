
/* =========================================================
   SQL-09B10 | Transplantation Gap Decomposition
   Purpose: Quantify donor pathway contributions to the gap.
   Period: 2021-2025
   Sources: CAN_01, USA_01, CAN_12, USA_06
   Scope: National, kidney-only, broad age groups.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate transplantation by donor pathway
WITH annual_transplants AS (
    SELECT
        g.country_code,
        p.reporting_year,

        SUM(f.transplant_count) AS total_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'living'
            THEN f.transplant_count ELSE 0
        END) AS living_transplants,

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
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        g.country_code,
        p.reporting_year
),

-- 2. Aggregate national population estimates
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

-- 3. Calculate unrounded transplantation rates
annual_rates AS (
    SELECT
        t.country_code,
        t.reporting_year,
        p.population,
        t.total_transplants,

        1000000.0 * t.total_transplants
            / NULLIF(p.population, 0) AS total_rate,

        1000000.0 * t.living_transplants
            / NULLIF(p.population, 0) AS living_rate,

        1000000.0 * t.dnc_transplants
            / NULLIF(p.population, 0) AS dnc_rate,

        1000000.0 * t.dcc_transplants
            / NULLIF(p.population, 0) AS dcc_rate

    FROM annual_transplants t
    JOIN annual_population p
        ON t.country_code = p.country_code
        AND t.reporting_year = p.reporting_year
),

-- 4. Calculate US-Canada transplantation rate gaps
annual_gap AS (
    SELECT
        c.reporting_year,
        c.population AS canadian_population,
        c.total_transplants AS canadian_transplants,

        c.total_rate AS canadian_rate,
        u.total_rate AS us_rate,

        u.total_rate - c.total_rate AS total_rate_gap,
        u.living_rate - c.living_rate AS living_rate_gap,
        u.dnc_rate - c.dnc_rate AS dnc_rate_gap,
        u.dcc_rate - c.dcc_rate AS dcc_rate_gap

    FROM annual_rates c
    JOIN annual_rates u
        ON c.reporting_year = u.reporting_year

    WHERE c.country_code = 'CAN'
        AND u.country_code = 'USA'
)

-- 5. Quantify pathway contributions and benchmark volumes
SELECT
    reporting_year,
    ROUND(canadian_rate, 2) AS canadian_rate,
    ROUND(us_rate, 2) AS us_rate,
    ROUND(total_rate_gap, 2) AS total_rate_gap,

    ROUND(living_rate_gap, 2) AS living_rate_gap,
    ROUND(dnc_rate_gap, 2) AS dnc_rate_gap,
    ROUND(dcc_rate_gap, 2) AS dcc_rate_gap,

    ROUND(
        100.0 * living_rate_gap
        / NULLIF(total_rate_gap, 0), 2
    ) AS living_gap_contribution_pct,

    ROUND(
        100.0 * dnc_rate_gap
        / NULLIF(total_rate_gap, 0), 2
    ) AS dnc_gap_contribution_pct,

    ROUND(
        100.0 * dcc_rate_gap
        / NULLIF(total_rate_gap, 0), 2
    ) AS dcc_gap_contribution_pct,

    ROUND(
        living_rate_gap * canadian_population
        / 1000000.0, 2
    ) AS benchmark_additional_living,

    ROUND(
        dnc_rate_gap * canadian_population
        / 1000000.0, 2
    ) AS benchmark_additional_dnc,

    ROUND(
        dcc_rate_gap * canadian_population
        / 1000000.0, 2
    ) AS benchmark_additional_dcc,

    ROUND(
        us_rate * canadian_population
        / 1000000.0, 2
    ) AS benchmark_canadian_transplants,

    ROUND(
        total_rate_gap * canadian_population
        / 1000000.0, 2
    ) AS benchmark_additional_transplants,

    ROUND(
        total_rate_gap
        - living_rate_gap
        - dnc_rate_gap
        - dcc_rate_gap, 6
    ) AS gap_reconciliation_difference

FROM annual_gap
ORDER BY reporting_year;
