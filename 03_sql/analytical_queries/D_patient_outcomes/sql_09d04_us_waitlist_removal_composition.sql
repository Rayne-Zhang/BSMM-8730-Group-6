
/* =========================================================
   SQL-09D04 | US Waitlist Removal Composition
   Purpose: Examine removal reasons and annual composition.
   Period: 2021-2025
   Sources: USA_03
   Scope: National kidney waitlist registrations.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate removals by reported reason
WITH outcomes AS (
    SELECT
        p.reporting_year,
        o.outcome_code,
        o.outcome_name,
        SUM(f.outcome_count) AS removal_count

    FROM fact_waitlist_outcome f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_outcome o USING (outcome_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'USA_03'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'USA'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        o.outcome_code,
        o.outcome_name
),

-- 2. Calculate annual removal totals
annual_totals AS (
    SELECT
        reporting_year,
        SUM(removal_count) AS total_removals

    FROM outcomes
    GROUP BY reporting_year
),

-- 3. Calculate outcome shares
metrics AS (
    SELECT
        o.*,
        t.total_removals,

        100.0 * o.removal_count
            / NULLIF(t.total_removals, 0)
            AS removal_share_pct

    FROM outcomes o
    JOIN annual_totals t USING (reporting_year)
),

-- 4. Establish historical benchmarks
trends AS (
    SELECT
        metrics.*,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN removal_count
        END) OVER (
            PARTITION BY outcome_code
        ) AS baseline_count,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN removal_share_pct
        END) OVER (
            PARTITION BY outcome_code
        ) AS baseline_share_pct

    FROM metrics
)

-- 5. Present annual removal composition
SELECT
    reporting_year,
    outcome_code,
    outcome_name,
    removal_count,
    total_removals,

    ROUND(removal_share_pct, 2)
        AS removal_share_pct,

    ROUND(
        100.0 * (removal_count - baseline_count)
        / NULLIF(baseline_count, 0), 2
    ) AS removal_growth_since_2021_pct,

    ROUND(
        removal_share_pct - baseline_share_pct, 2
    ) AS share_change_since_2021_pp,

    DENSE_RANK() OVER (
        PARTITION BY reporting_year
        ORDER BY removal_count DESC
    ) AS annual_removal_reason_rank

FROM trends

ORDER BY
    reporting_year,
    removal_count DESC;
