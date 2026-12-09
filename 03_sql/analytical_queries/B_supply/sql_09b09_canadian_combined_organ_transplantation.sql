
/* =========================================================
   SQL-09B09 | Combined-Organ Transplantation
   Purpose: Assess combined-organ kidney transplant activity.
   Period: 2021-2025
   Sources: CAN_01, CAN_02
   Scope: National, reported observations.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate combined-organ transplantation
WITH combined_transplants AS (
    SELECT
        p.reporting_year,
        o.organ_type_code,
        o.organ_type_name,

        SUM(f.transplant_count) AS total_transplants,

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
    JOIN dim_organ_type o
        ON f.organ_type_id = o.organ_type_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_02'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        o.organ_type_code,
        o.organ_type_name
),

-- 2. Aggregate kidney-only transplantation
kidney_only AS (
    SELECT
        p.reporting_year,
        SUM(f.transplant_count) AS kidney_only_transplants

    FROM fact_transplant f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_01'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Establish annual totals and historical comparisons
combined_metrics AS (
    SELECT
        c.*,
        k.kidney_only_transplants,

        SUM(c.total_transplants) OVER (
            PARTITION BY c.reporting_year
        ) AS annual_combined_total,

        LAG(c.total_transplants) OVER (
            PARTITION BY c.organ_type_code
            ORDER BY c.reporting_year
        ) AS previous_year_transplants,

        FIRST_VALUE(c.total_transplants) OVER (
            PARTITION BY c.organ_type_code
            ORDER BY c.reporting_year
        ) AS baseline_transplants

    FROM combined_transplants c
    JOIN kidney_only k
        ON c.reporting_year = k.reporting_year
)

-- 4. Calculate composition and growth indicators
SELECT
    reporting_year,
    organ_type_code,
    organ_type_name,
    total_transplants,
    dnc_transplants,
    dcc_transplants,
    annual_combined_total,
    kidney_only_transplants,

    ROUND(
        100.0 * total_transplants
        / NULLIF(annual_combined_total, 0), 2
    ) AS combined_organ_share_pct,

    ROUND(
        100.0 * annual_combined_total
        / NULLIF(kidney_only_transplants, 0), 2
    ) AS combined_to_kidney_only_pct,

    ROUND(
        100.0 * dcc_transplants
        / NULLIF(total_transplants, 0), 2
    ) AS dcc_share_pct,

    total_transplants - previous_year_transplants
        AS annual_transplant_change,

    ROUND(
        100.0 * (total_transplants
        - baseline_transplants)
        / NULLIF(baseline_transplants, 0), 2
    ) AS growth_since_2021_pct

FROM combined_metrics
ORDER BY
    reporting_year,
    organ_type_code;
