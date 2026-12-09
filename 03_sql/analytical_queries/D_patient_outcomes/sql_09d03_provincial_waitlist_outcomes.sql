
/* =========================================================
   SQL-09D03 | Provincial Waitlist Outcomes
   Purpose: Examine geographic variation in reported outcomes.
   Period: 2021-2025
   Sources: CAN_05, CAN_12
   Scope: National and reporting provinces.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate geographic waitlist outcomes
WITH outcomes AS (
    SELECT
        p.reporting_year,
        g.geography_id,
        g.geography_name,
        g.geography_level,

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
        AND g.geography_level IN ('national', 'province')
        AND o.outcome_code IN (
            'can_death',
            'can_withdrawal'
        )
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        g.geography_id,
        g.geography_name,
        g.geography_level
),

-- 2. Retrieve annual population estimates
population AS (
    SELECT
        p.reporting_year,
        g.geography_id,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_12'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.country_code = 'CAN'
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        g.geography_id
),

-- 3. Calculate population-adjusted outcomes
metrics AS (
    SELECT
        o.reporting_year,
        o.geography_name,
        o.geography_level,
        p.population,
        o.waitlist_deaths,
        o.waitlist_withdrawals,

        o.waitlist_deaths + o.waitlist_withdrawals
            AS combined_reported_outcomes,

        1000000.0 * o.waitlist_deaths
            / NULLIF(p.population, 0)
            AS deaths_per_million,

        1000000.0 * o.waitlist_withdrawals
            / NULLIF(p.population, 0)
            AS withdrawals_per_million,

        1000000.0 * (
            o.waitlist_deaths + o.waitlist_withdrawals
        ) / NULLIF(p.population, 0)
            AS combined_outcomes_per_million

    FROM outcomes o
    LEFT JOIN population p
        ON o.reporting_year = p.reporting_year
        AND o.geography_id = p.geography_id
),

-- 4. Establish annual national benchmarks
benchmark AS (
    SELECT
        reporting_year,
        waitlist_deaths AS national_deaths,
        waitlist_withdrawals AS national_withdrawals,
        deaths_per_million AS national_deaths_per_million,
        withdrawals_per_million
            AS national_withdrawals_per_million,
        combined_outcomes_per_million
            AS national_combined_per_million

    FROM metrics
    WHERE geography_level = 'national'
),

-- 5. Establish historical geographic benchmarks
trends AS (
    SELECT
        metrics.*,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN waitlist_deaths
        END) OVER (
            PARTITION BY geography_name, geography_level
        ) AS baseline_deaths,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN waitlist_withdrawals
        END) OVER (
            PARTITION BY geography_name, geography_level
        ) AS baseline_withdrawals

    FROM metrics
)

-- 6. Present geographic outcome profiles
SELECT
    m.reporting_year,
    m.geography_name,
    m.geography_level,
    m.population,
    m.waitlist_deaths,
    m.waitlist_withdrawals,
    m.combined_reported_outcomes,

    ROUND(m.deaths_per_million, 2)
        AS deaths_per_million,

    ROUND(m.withdrawals_per_million, 2)
        AS withdrawals_per_million,

    ROUND(m.combined_outcomes_per_million, 2)
        AS combined_outcomes_per_million,

    ROUND(
        100.0 * m.waitlist_withdrawals
        / NULLIF(m.combined_reported_outcomes, 0), 2
    ) AS withdrawal_share_pct,

    ROUND(
        100.0 * m.waitlist_deaths
        / NULLIF(b.national_deaths, 0), 2
    ) AS national_death_share_pct,

    ROUND(
        100.0 * m.waitlist_withdrawals
        / NULLIF(b.national_withdrawals, 0), 2
    ) AS national_withdrawal_share_pct,

    ROUND(
        100.0 * m.deaths_per_million
        / NULLIF(b.national_deaths_per_million, 0), 2
    ) AS death_burden_index,

    ROUND(
        100.0 * m.withdrawals_per_million
        / NULLIF(b.national_withdrawals_per_million, 0), 2
    ) AS withdrawal_burden_index,

    ROUND(
        100.0 * m.combined_outcomes_per_million
        / NULLIF(b.national_combined_per_million, 0), 2
    ) AS combined_outcome_burden_index,

    ROUND(
        100.0 * (
            m.waitlist_deaths - m.baseline_deaths
        ) / NULLIF(m.baseline_deaths, 0), 2
    ) AS death_growth_since_2021_pct,

    ROUND(
        100.0 * (
            m.waitlist_withdrawals
            - m.baseline_withdrawals
        ) / NULLIF(m.baseline_withdrawals, 0), 2
    ) AS withdrawal_growth_since_2021_pct,

    CASE
        WHEN m.geography_level = 'province'
            AND m.deaths_per_million IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY
                m.reporting_year,
                m.geography_level
            ORDER BY m.deaths_per_million DESC
        )
    END AS death_burden_rank,

    CASE
        WHEN m.geography_level = 'province'
            AND m.combined_outcomes_per_million IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY
                m.reporting_year,
                m.geography_level
            ORDER BY m.combined_outcomes_per_million DESC
        )
    END AS combined_outcome_burden_rank

FROM trends m
JOIN benchmark b
    ON m.reporting_year = b.reporting_year

ORDER BY
    m.reporting_year,
    CASE
        WHEN m.geography_level = 'national' THEN 0
        ELSE 1
    END,
    m.combined_outcomes_per_million DESC;
