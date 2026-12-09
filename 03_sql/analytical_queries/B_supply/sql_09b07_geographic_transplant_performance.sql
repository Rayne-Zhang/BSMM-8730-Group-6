
/* =========================================================
   SQL-09B07 | Geographic Transplant Performance
   Purpose: Compare regional transplantation activity.
   Period: 2021-2025
   Sources: CAN_01, USA_01, CAN_12, USA_06
   Scope: Subnational, kidney-only, broad age groups.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate regional transplant activity
WITH geographic_transplants AS (
    SELECT
        g.country_code,
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year,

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
        AND g.geography_level IN (
            'province', 'state', 'district'
        )
        AND a.age_granularity = 'broad'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        g.country_code,
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year
),

-- 2. Retrieve regional population estimates
geographic_population AS (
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

    WHERE s.dataset_id IN ('CAN_12', 'USA_06')
        AND g.geography_level IN (
            'province', 'state', 'district'
        )
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        p.reporting_year
),

-- 3. Calculate regional transplantation indicators
geographic_metrics AS (
    SELECT
        t.*,
        p.population,

        ROUND(
            1000000.0 * t.total_transplants
            / NULLIF(p.population, 0), 2
        ) AS transplants_per_million,

        ROUND(
            1000000.0 * t.living_transplants
            / NULLIF(p.population, 0), 2
        ) AS living_transplants_per_million,

        ROUND(
            1000000.0 * t.deceased_transplants
            / NULLIF(p.population, 0), 2
        ) AS deceased_transplants_per_million,

        ROUND(
            100.0 * t.living_transplants
            / NULLIF(t.total_transplants, 0), 2
        ) AS living_share_pct,

        ROUND(
            100.0 * t.dcc_transplants
            / NULLIF(t.deceased_transplants, 0), 2
        ) AS dcc_share_of_deceased_pct

    FROM geographic_transplants t
    LEFT JOIN geographic_population p
        ON t.geography_id = p.geography_id
        AND t.reporting_year = p.reporting_year
)

-- 4. Rank regional performance within each country
SELECT
    country_code,
    reporting_year,
    geography_name,
    geography_level,
    population,
    total_transplants,
    living_transplants,
    deceased_transplants,
    dnc_transplants,
    dcc_transplants,
    transplants_per_million,
    living_transplants_per_million,
    deceased_transplants_per_million,
    living_share_pct,
    dcc_share_of_deceased_pct,

    DENSE_RANK() OVER (
        PARTITION BY country_code, reporting_year
        ORDER BY total_transplants DESC
    ) AS absolute_transplant_rank,

    CASE
        WHEN transplants_per_million IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY country_code, reporting_year
            ORDER BY transplants_per_million DESC
        )
    END AS transplant_rate_rank

FROM geographic_metrics
ORDER BY
    reporting_year,
    country_code,
    transplant_rate_rank;
