
/* =========================================================
   SQL-09B05 | Canadian MAID Contribution
   Purpose: Assess MAID-associated donation activity.
   Period: 2021-2025
   Sources: CAN_08, CAN_10
   Scope: National, all-organ activity.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate MAID donors and transplants
WITH annual_maid AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN m.metric_code = 'maid_donors'
            THEN f.reported_count
        END) AS maid_donors,

        SUM(CASE
            WHEN m.metric_code = 'maid_transplants'
            THEN f.reported_count
        END) AS maid_transplants

    FROM fact_maid_activity f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_metric m
        ON f.metric_id = m.metric_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_10'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 2. Aggregate deceased donor counts
annual_deceased AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN ds.subtype_code = 'DCC'
            THEN f.donor_count
        END) AS dcc_donors,

        SUM(CASE
            WHEN ds.subtype_code = 'DNC'
            THEN f.donor_count
        END) AS dnc_donors,

        SUM(f.donor_count) AS total_deceased_donors

    FROM fact_deceased_donor f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_08'
        AND g.geography_level = 'national'
        AND ds.subtype_code IN ('DNC', 'DCC')
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Combine MAID and deceased donor activity
annual_metrics AS (
    SELECT
        m.reporting_year,
        m.maid_donors,
        m.maid_transplants,
        d.dcc_donors,
        d.dnc_donors,
        d.total_deceased_donors,

        CAST(d.dcc_donors AS SIGNED)
        - CAST(m.maid_donors AS SIGNED)
            AS non_maid_dcc_donors

    FROM annual_maid m
    JOIN annual_deceased d
        ON m.reporting_year = d.reporting_year
),

-- 4. Establish baseline comparisons
annual_comparison AS (
    SELECT
        *,

        FIRST_VALUE(maid_donors) OVER (
            ORDER BY reporting_year
        ) AS baseline_maid_donors,

        FIRST_VALUE(non_maid_dcc_donors) OVER (
            ORDER BY reporting_year
        ) AS baseline_non_maid_dcc_donors

    FROM annual_metrics
)

-- 5. Calculate MAID contribution and growth
SELECT
    reporting_year,
    maid_donors,
    maid_transplants,
    dcc_donors,
    dnc_donors,
    total_deceased_donors,
    non_maid_dcc_donors,

    ROUND(
        100.0 * maid_donors
        / NULLIF(dcc_donors, 0), 2
    ) AS maid_share_of_dcc_pct,

    ROUND(
        100.0 * maid_donors
        / NULLIF(total_deceased_donors, 0), 2
    ) AS maid_share_of_deceased_pct,

    ROUND(
        100.0 * (maid_donors - baseline_maid_donors)
        / NULLIF(baseline_maid_donors, 0), 2
    ) AS maid_donor_growth_since_2021_pct,

    ROUND(
        100.0 * (non_maid_dcc_donors
        - baseline_non_maid_dcc_donors)
        / NULLIF(baseline_non_maid_dcc_donors, 0), 2
    ) AS non_maid_dcc_growth_since_2021_pct

FROM annual_comparison
ORDER BY reporting_year;
