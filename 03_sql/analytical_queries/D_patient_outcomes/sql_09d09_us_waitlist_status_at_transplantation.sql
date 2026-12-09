
/* =========================================================
   SQL-09D09 | US Waitlist Status at Transplantation
   Purpose: Examine status composition at transplantation.
   Period: 2021-2025
   Sources: USA_04
   Scope: National kidney transplantation.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate transplantation counts by waitlist status
WITH status_counts AS (
    SELECT
        p.reporting_year,
        w.status_code,
        w.status_name,
        SUM(f.transplant_count) AS transplant_count

    FROM fact_status_at_transplant f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_waitlist_status w USING (status_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'USA_04'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'USA'
        AND g.geography_level = 'national'
        AND a.age_granularity IN (
            'broad', 'not_reported'
        )
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        w.status_code,
        w.status_name
),

-- 2. Calculate annual transplantation totals
annual_totals AS (
    SELECT
        reporting_year,
        SUM(transplant_count) AS total_transplants

    FROM status_counts
    GROUP BY reporting_year
),

-- 3. Calculate status composition
metrics AS (
    SELECT
        s.*,
        t.total_transplants,

        100.0 * s.transplant_count
            / NULLIF(t.total_transplants, 0)
            AS status_share_pct

    FROM status_counts s
    JOIN annual_totals t USING (reporting_year)
),

-- 4. Establish historical benchmarks
trends AS (
    SELECT
        metrics.*,

        LAG(transplant_count) OVER (
            PARTITION BY status_code
            ORDER BY reporting_year
        ) AS previous_year_count,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN transplant_count
        END) OVER (
            PARTITION BY status_code
        ) AS baseline_count,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN status_share_pct
        END) OVER (
            PARTITION BY status_code
        ) AS baseline_share_pct

    FROM metrics
)

-- 5. Present annual status trends
SELECT
    reporting_year,
    status_code,
    status_name,
    transplant_count,
    total_transplants,

    ROUND(status_share_pct, 2)
        AS status_share_pct,

    transplant_count - previous_year_count
        AS annual_count_change,

    ROUND(
        100.0 * (
            transplant_count - previous_year_count
        ) / NULLIF(previous_year_count, 0), 2
    ) AS annual_growth_pct,

    ROUND(
        100.0 * (
            transplant_count - baseline_count
        ) / NULLIF(baseline_count, 0), 2
    ) AS growth_since_2021_pct,

    ROUND(
        status_share_pct - baseline_share_pct, 2
    ) AS share_change_since_2021_pp,

    SUM(transplant_count) OVER (
        PARTITION BY status_code
        ORDER BY reporting_year
    ) AS cumulative_transplants_by_status

FROM trends

ORDER BY
    reporting_year,
    transplant_count DESC;
