
/* =========================================================
   SQL-09B06 | Organ Retrieval and Utilization
   Purpose: Assess retrieval, local use and organ sharing.
   Period: 2021-2025
   Sources: CAN_07
   Scope: National, deceased donor kidneys.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate annual organ disposition counts
WITH annual_disposition AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN d.disposition_code = 'locally_retrieved'
            THEN f.organ_count
        END) AS locally_retrieved,

        SUM(CASE
            WHEN d.disposition_code =
                'transplanted_from_locally_retrieved'
            THEN f.organ_count
        END) AS transplanted_from_local_retrieval,

        SUM(CASE
            WHEN d.disposition_code =
                'imported_other_provinces'
            THEN f.organ_count
        END) AS interprovincial_imports,

        SUM(CASE
            WHEN d.disposition_code =
                'imported_united_states'
            THEN f.organ_count
        END) AS us_imports,

        SUM(CASE
            WHEN d.disposition_code =
                'exported_other_provinces'
            THEN f.organ_count
        END) AS interprovincial_exports,

        SUM(CASE
            WHEN d.disposition_code =
                'exported_united_states'
            THEN f.organ_count
        END) AS us_exports

    FROM fact_organ_disposition f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_disposition d
        ON f.disposition_id = d.disposition_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_07'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 2. Calculate local transplantation indicators
annual_metrics AS (
    SELECT
        *,

        CAST(locally_retrieved AS SIGNED)
        - CAST(transplanted_from_local_retrieval AS SIGNED)
            AS local_retrieval_difference,

        100.0 * transplanted_from_local_retrieval
            / NULLIF(locally_retrieved, 0)
            AS local_transplantation_pct,

        100.0 * interprovincial_exports
            / NULLIF(locally_retrieved, 0)
            AS interprovincial_export_pct

    FROM annual_disposition
),

-- 3. Establish historical comparisons
annual_comparison AS (
    SELECT
        *,

        FIRST_VALUE(locally_retrieved) OVER (
            ORDER BY reporting_year
        ) AS baseline_retrieved,

        FIRST_VALUE(transplanted_from_local_retrieval)
            OVER (
                ORDER BY reporting_year
            ) AS baseline_local_transplants

    FROM annual_metrics
)

-- 4. Present annual disposition and growth indicators
SELECT
    reporting_year,
    locally_retrieved,
    transplanted_from_local_retrieval,
    local_retrieval_difference,

    ROUND(local_transplantation_pct, 2)
        AS local_transplantation_pct,

    interprovincial_imports,
    interprovincial_exports,
    us_imports,
    us_exports,

    ROUND(interprovincial_export_pct, 2)
        AS interprovincial_export_pct,

    ROUND(
        100.0 * (locally_retrieved - baseline_retrieved)
        / NULLIF(baseline_retrieved, 0), 2
    ) AS retrieval_growth_since_2021_pct,

    ROUND(
        100.0 * (transplanted_from_local_retrieval
        - baseline_local_transplants)
        / NULLIF(baseline_local_transplants, 0), 2
    ) AS local_transplant_growth_since_2021_pct

FROM annual_comparison
ORDER BY reporting_year;
