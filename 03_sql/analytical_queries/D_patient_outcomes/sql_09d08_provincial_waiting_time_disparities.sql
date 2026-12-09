
/* =========================================================
   SQL-09D08 | Provincial Waiting-Time Disparities
   Purpose: Compare median durations across provinces.
   Period: 2021-2024
   Sources: CAN_09
   Scope: Dialysis-to-kidney-transplant duration.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Retrieve geographic median durations
WITH durations AS (
    SELECT
        p.reporting_year,
        g.geography_name,
        g.geography_level,

        CASE
            WHEN g.geography_level = 'national'
                THEN 'Excludes Quebec'
            WHEN SUM(
                CASE
                    WHEN v.status_code = 'suppressed'
                    THEN 1 ELSE 0
                END
            ) > 0
                THEN 'Partial data coverage'
            ELSE 'Complete data coverage'
        END AS data_coverage,

        MAX(CASE
            WHEN d.donor_type_code = 'deceased'
                AND v.status_code = 'reported'
            THEN f.median_duration_days
        END) AS deceased_donor_median_days,

        MAX(CASE
            WHEN d.donor_type_code = 'living'
                AND v.status_code = 'reported'
            THEN f.median_duration_days
        END) AS living_donor_median_days,

        MAX(CASE
            WHEN d.donor_type_code = 'deceased'
            THEN v.status_code
        END) AS deceased_duration_status,

        MAX(CASE
            WHEN d.donor_type_code = 'living'
            THEN v.status_code
        END) AS living_duration_status

    FROM fact_wait_duration f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_donor_type d USING (donor_type_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_09'
        AND p.reporting_year BETWEEN 2021 AND 2024
        AND g.country_code = 'CAN'
        AND g.geography_level IN ('national', 'province')

    GROUP BY
        p.reporting_year,
        g.geography_name,
        g.geography_level
),

-- 2. Establish annual national benchmarks
benchmark AS (
    SELECT
        reporting_year,
        deceased_donor_median_days
            AS national_deceased_days,
        living_donor_median_days
            AS national_living_days

    FROM durations
    WHERE geography_level = 'national'
),

-- 3. Establish geographic historical benchmarks
trends AS (
    SELECT
        durations.*,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN deceased_donor_median_days
        END) OVER (
            PARTITION BY geography_name, geography_level
        ) AS baseline_deceased_days,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN living_donor_median_days
        END) OVER (
            PARTITION BY geography_name, geography_level
        ) AS baseline_living_days

    FROM durations
)

-- 4. Present geographic duration profiles
SELECT
    t.reporting_year,
    t.geography_name,
    t.geography_level,
    t.data_coverage,
    t.deceased_donor_median_days,
    t.living_donor_median_days,
    t.deceased_duration_status,
    t.living_duration_status,

    ROUND(t.deceased_donor_median_days / 365.25, 2)
        AS deceased_donor_median_years,

    ROUND(t.living_donor_median_days / 365.25, 2)
        AS living_donor_median_years,

    t.deceased_donor_median_days
        - t.living_donor_median_days
        AS median_duration_gap_days,

    ROUND(
        100.0 * (
            t.deceased_donor_median_days
            - t.living_donor_median_days
        ) / NULLIF(t.deceased_donor_median_days, 0), 2
    ) AS living_donor_shorter_duration_pct,

    ROUND(
        100.0 * t.deceased_donor_median_days
        / NULLIF(b.national_deceased_days, 0), 2
    ) AS deceased_duration_index,

    ROUND(
        100.0 * t.living_donor_median_days
        / NULLIF(b.national_living_days, 0), 2
    ) AS living_duration_index,

    t.deceased_donor_median_days
        - b.national_deceased_days
        AS deceased_days_above_national,

    t.living_donor_median_days
        - b.national_living_days
        AS living_days_above_national,

    ROUND(
        100.0 * (
            t.deceased_donor_median_days
            - t.baseline_deceased_days
        ) / NULLIF(t.baseline_deceased_days, 0), 2
    ) AS deceased_growth_since_2021_pct,

    ROUND(
        100.0 * (
            t.living_donor_median_days
            - t.baseline_living_days
        ) / NULLIF(t.baseline_living_days, 0), 2
    ) AS living_growth_since_2021_pct,

    CASE
        WHEN t.geography_level = 'province'
            AND t.deceased_donor_median_days IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY
                t.reporting_year,
                t.geography_level
            ORDER BY t.deceased_donor_median_days DESC
        )
    END AS deceased_duration_rank,

    CASE
        WHEN t.geography_level = 'province'
            AND t.living_donor_median_days IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY
                t.reporting_year,
                t.geography_level
            ORDER BY t.living_donor_median_days DESC
        )
    END AS living_duration_rank

FROM trends t
JOIN benchmark b USING (reporting_year)

ORDER BY
    t.reporting_year,
    CASE
        WHEN t.geography_level = 'national' THEN 0
        ELSE 1
    END,
    t.deceased_donor_median_days DESC;
