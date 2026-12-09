
/* =========================================================
   SQL-09B04 | Canadian Deceased Donor Trends
   Purpose: Assess deceased donor availability and mix.
   Period: 2021-2025
   Sources: CAN_08, CAN_12
   Scope: National, all-organ deceased donors.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate deceased donors by subtype
WITH annual_donors AS (
    SELECT
        p.reporting_year,
        ds.subtype_code AS donor_subtype,
        SUM(f.donor_count) AS total_donors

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

    GROUP BY
        p.reporting_year,
        ds.subtype_code
),

-- 2. Retrieve national population estimates
annual_population AS (
    SELECT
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

    WHERE s.dataset_id = 'CAN_12'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Calculate annual donor totals and rates
donor_metrics AS (
    SELECT
        d.*,
        p.population,

        SUM(d.total_donors) OVER (
            PARTITION BY d.reporting_year
        ) AS annual_deceased_donors,

        1000000.0 * d.total_donors
            / NULLIF(p.population, 0)
            AS donors_per_million

    FROM annual_donors d
    JOIN annual_population p
        ON d.reporting_year = p.reporting_year
),

-- 4. Establish historical comparisons
donor_comparison AS (
    SELECT
        *,

        LAG(total_donors) OVER (
            PARTITION BY donor_subtype
            ORDER BY reporting_year
        ) AS previous_year_donors,

        FIRST_VALUE(total_donors) OVER (
            PARTITION BY donor_subtype
            ORDER BY reporting_year
        ) AS baseline_donors,

        FIRST_VALUE(donors_per_million) OVER (
            PARTITION BY donor_subtype
            ORDER BY reporting_year
        ) AS baseline_donor_rate

    FROM donor_metrics
)

-- 5. Calculate donor composition and growth
SELECT
    reporting_year,
    donor_subtype,
    total_donors,
    annual_deceased_donors,

    ROUND(
        100.0 * total_donors
        / NULLIF(annual_deceased_donors, 0), 2
    ) AS donor_subtype_share_pct,

    ROUND(
        donors_per_million, 2
    ) AS donors_per_million,

    total_donors - previous_year_donors
        AS annual_donor_change,

    ROUND(
        100.0 * (total_donors - previous_year_donors)
        / NULLIF(previous_year_donors, 0), 2
    ) AS yoy_growth_pct,

    ROUND(
        100.0 * (total_donors - baseline_donors)
        / NULLIF(baseline_donors, 0), 2
    ) AS growth_since_2021_pct,

    ROUND(
        100.0 * (donors_per_million - baseline_donor_rate)
        / NULLIF(baseline_donor_rate, 0), 2
    ) AS rate_growth_since_2021_pct

FROM donor_comparison
ORDER BY
    reporting_year,
    donor_subtype;
