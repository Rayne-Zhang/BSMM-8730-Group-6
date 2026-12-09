
/* =========================================================
   SQL-09D02 | Canadian Waitlist Withdrawal Trends
   Purpose: Examine withdrawals alongside reported deaths.
   Period: 2021-2025
   Sources: CAN_05, CAN_12
   Scope: National kidney waitlist outcomes.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate reported waitlist outcomes
WITH outcomes AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN o.outcome_code = 'can_death'
            THEN f.outcome_count
        END) AS waitlist_deaths,

        SUM(CASE
            WHEN o.outcome_code = 'can_withdrawal'
            THEN f.outcome_count
        END) AS waitlist_withdrawals

    FROM fact_waitlist_outcome f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_outcome o USING (outcome_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_05'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'CAN'
        AND g.geography_level = 'national'
        AND o.outcome_code IN (
            'can_death',
            'can_withdrawal'
        )
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 2. Retrieve national population
population AS (
    SELECT
        p.reporting_year,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_12'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'CAN'
        AND g.geography_level = 'national'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Calculate outcome indicators
metrics AS (
    SELECT
        o.reporting_year,
        p.population,
        o.waitlist_deaths,
        o.waitlist_withdrawals,

        o.waitlist_deaths + o.waitlist_withdrawals
            AS combined_reported_outcomes,

        1000000.0 * o.waitlist_withdrawals
            / NULLIF(p.population, 0)
            AS withdrawals_per_million,

        1000000.0 * (
            o.waitlist_deaths + o.waitlist_withdrawals
        ) / NULLIF(p.population, 0)
            AS combined_outcomes_per_million

    FROM outcomes o
    LEFT JOIN population p USING (reporting_year)
),

-- 4. Establish historical benchmarks
trends AS (
    SELECT
        metrics.*,

        LAG(waitlist_withdrawals) OVER (
            ORDER BY reporting_year
        ) AS previous_year_withdrawals,

        FIRST_VALUE(waitlist_withdrawals) OVER (
            ORDER BY reporting_year
        ) AS baseline_withdrawals,

        FIRST_VALUE(combined_reported_outcomes) OVER (
            ORDER BY reporting_year
        ) AS baseline_combined_outcomes,

        FIRST_VALUE(withdrawals_per_million) OVER (
            ORDER BY reporting_year
        ) AS baseline_withdrawals_per_million

    FROM metrics
)

-- 5. Present withdrawal and outcome trends
SELECT
    reporting_year,
    population,
    waitlist_deaths,
    waitlist_withdrawals,
    combined_reported_outcomes,

    ROUND(withdrawals_per_million, 2)
        AS withdrawals_per_million,

    ROUND(combined_outcomes_per_million, 2)
        AS combined_outcomes_per_million,

    ROUND(
        100.0 * waitlist_deaths
        / NULLIF(combined_reported_outcomes, 0), 2
    ) AS death_share_pct,

    ROUND(
        100.0 * waitlist_withdrawals
        / NULLIF(combined_reported_outcomes, 0), 2
    ) AS withdrawal_share_pct,

    ROUND(
        1.0 * waitlist_withdrawals
        / NULLIF(waitlist_deaths, 0), 2
    ) AS withdrawal_to_death_ratio,

    ROUND(
        100.0 * (
            waitlist_withdrawals
            - previous_year_withdrawals
        ) / NULLIF(previous_year_withdrawals, 0), 2
    ) AS annual_withdrawal_change_pct,

    ROUND(
        100.0 * (
            waitlist_withdrawals - baseline_withdrawals
        ) / NULLIF(baseline_withdrawals, 0), 2
    ) AS withdrawal_growth_since_2021_pct,

    ROUND(
        100.0 * (
            combined_reported_outcomes
            - baseline_combined_outcomes
        ) / NULLIF(baseline_combined_outcomes, 0), 2
    ) AS combined_outcome_growth_since_2021_pct,

    ROUND(
        100.0 * (
            withdrawals_per_million
            - baseline_withdrawals_per_million
        ) / NULLIF(baseline_withdrawals_per_million, 0), 2
    ) AS population_adjusted_withdrawal_growth_pct,

    SUM(waitlist_withdrawals) OVER (
        ORDER BY reporting_year
    ) AS cumulative_withdrawals

FROM trends
ORDER BY reporting_year;
