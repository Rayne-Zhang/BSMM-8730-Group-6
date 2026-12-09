
/* =========================================================
   SQL-09D07 | Dialysis-to-Transplant Duration
   Purpose: Compare median durations by donor type.
   Period: 2021-2024
   Sources: CAN_09
   Scope: National kidney transplantation, excluding Quebec.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Retrieve reported national median durations
WITH durations AS (
    SELECT
        p.reporting_year,
        g.geography_name,
        f.data_coverage,

        MAX(CASE
            WHEN d.donor_type_code = 'deceased'
            THEN f.median_duration_days
        END) AS deceased_donor_median_days,

        MAX(CASE
            WHEN d.donor_type_code = 'living'
            THEN f.median_duration_days
        END) AS living_donor_median_days

    FROM fact_wait_duration f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_donor_type d USING (donor_type_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_09'
        AND p.reporting_year BETWEEN 2021 AND 2024
        AND g.country_code = 'CAN'
        AND g.geography_level = 'national'
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        g.geography_name,
        f.data_coverage
),

-- 2. Establish historical benchmarks
trends AS (
    SELECT
        durations.*,

        LAG(deceased_donor_median_days) OVER (
            ORDER BY reporting_year
        ) AS previous_deceased_days,

        LAG(living_donor_median_days) OVER (
            ORDER BY reporting_year
        ) AS previous_living_days,

        FIRST_VALUE(deceased_donor_median_days) OVER (
            ORDER BY reporting_year
        ) AS baseline_deceased_days,

        FIRST_VALUE(living_donor_median_days) OVER (
            ORDER BY reporting_year
        ) AS baseline_living_days

    FROM durations
)

-- 3. Present donor-specific duration indicators
SELECT
    reporting_year,
    geography_name,
    data_coverage,
    deceased_donor_median_days,
    living_donor_median_days,

    ROUND(deceased_donor_median_days / 365.25, 2)
        AS deceased_donor_median_years,

    ROUND(living_donor_median_days / 365.25, 2)
        AS living_donor_median_years,

    deceased_donor_median_days
        - living_donor_median_days
        AS median_duration_gap_days,

    ROUND(
        (deceased_donor_median_days
        - living_donor_median_days) / 365.25, 2
    ) AS median_duration_gap_years,

    ROUND(
        1.0 * deceased_donor_median_days
        / NULLIF(living_donor_median_days, 0), 2
    ) AS deceased_to_living_duration_ratio,

    ROUND(
        100.0 * (
            deceased_donor_median_days
            - living_donor_median_days
        ) / NULLIF(deceased_donor_median_days, 0), 2
    ) AS living_donor_shorter_duration_pct,

    ROUND(
        100.0 * (
            deceased_donor_median_days
            - previous_deceased_days
        ) / NULLIF(previous_deceased_days, 0), 2
    ) AS deceased_duration_annual_change_pct,

    ROUND(
        100.0 * (
            living_donor_median_days
            - previous_living_days
        ) / NULLIF(previous_living_days, 0), 2
    ) AS living_duration_annual_change_pct,

    ROUND(
        100.0 * (
            deceased_donor_median_days
            - baseline_deceased_days
        ) / NULLIF(baseline_deceased_days, 0), 2
    ) AS deceased_duration_growth_since_2021_pct,

    ROUND(
        100.0 * (
            living_donor_median_days
            - baseline_living_days
        ) / NULLIF(baseline_living_days, 0), 2
    ) AS living_duration_growth_since_2021_pct

FROM trends
ORDER BY reporting_year;
