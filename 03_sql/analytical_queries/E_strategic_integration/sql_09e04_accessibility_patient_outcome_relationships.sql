
/* =========================================================
   SQL-09E04 | Accessibility and Patient Outcome Relationships
   Purpose: Examine national accessibility and outcome trends.
   Period: 2021-2025
   Sources: CAN_01, CAN_03, CAN_05, CAN_09, CAN_12
   Scope: Canadian kidney-only transplantation.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Retrieve national population
WITH population AS (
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

-- 2. Aggregate waitlist demand
demand AS (
    SELECT
        p.reporting_year,

        SUM(f.waitlist_count)
            AS total_waitlist,

        SUM(CASE
            WHEN w.status_code = 'active'
            THEN f.waitlist_count
            ELSE 0
        END) AS active_waitlist

    FROM fact_waitlist_snapshot f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_organ_type o USING (organ_type_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_waitlist_status w USING (status_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_03'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.geography_level = 'national'
        AND o.organ_type_code IN (
            'kidney_single', 'kidney_en_bloc'
        )
        AND a.age_granularity = 'broad'
        AND w.status_code IN ('active', 'on_hold')
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Aggregate transplantation activity
supply AS (
    SELECT
        p.reporting_year,

        SUM(f.transplant_count)
            AS total_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'living'
            THEN f.transplant_count
            ELSE 0
        END) AS living_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'deceased'
            THEN f.transplant_count
            ELSE 0
        END) AS deceased_transplants

    FROM fact_transplant f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_organ_type o USING (organ_type_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_donor_subtype ds USING (donor_subtype_id)
    JOIN dim_donor_type dt
        ON ds.donor_type_id = dt.donor_type_id
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_01'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.geography_level = 'national'
        AND o.organ_type_code IN (
            'kidney_single', 'kidney_en_bloc'
        )
        AND a.age_granularity = 'broad'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 4. Aggregate reported waitlist outcomes
outcomes AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN o.outcome_code = 'can_death'
            THEN f.outcome_count
            ELSE 0
        END) AS reported_deaths,

        SUM(CASE
            WHEN o.outcome_code <> 'can_death'
            THEN f.outcome_count
            ELSE 0
        END) AS reported_withdrawals

    FROM fact_waitlist_outcome f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_outcome o USING (outcome_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_05'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.geography_level = 'national'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 5. Retrieve reported median durations
duration AS (
    SELECT
        p.reporting_year,

        MAX(CASE
            WHEN dt.donor_type_code = 'deceased'
            THEN f.median_duration_days
        END) AS deceased_median_days,

        MAX(CASE
            WHEN dt.donor_type_code = 'living'
            THEN f.median_duration_days
        END) AS living_median_days

    FROM fact_wait_duration f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_donor_type dt USING (donor_type_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_09'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND g.geography_level = 'national'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 6. Integrate national accessibility indicators
integrated AS (
    SELECT
        p.reporting_year,
        p.population,
        d.total_waitlist,
        d.active_waitlist,
        s.total_transplants,
        s.living_transplants,
        s.deceased_transplants,
        o.reported_deaths,
        o.reported_withdrawals,

        o.reported_deaths + o.reported_withdrawals
            AS combined_reported_outcomes,

        t.deceased_median_days,
        t.living_median_days,

        t.deceased_median_days - t.living_median_days
            AS duration_gap_days

    FROM population p
    LEFT JOIN demand d USING (reporting_year)
    LEFT JOIN supply s USING (reporting_year)
    LEFT JOIN outcomes o USING (reporting_year)
    LEFT JOIN duration t USING (reporting_year)
),

-- 7. Calculate population-adjusted indicators
metrics AS (
    SELECT
        integrated.*,

        1000000.0 * active_waitlist
            / NULLIF(population, 0)
            AS active_waitlist_per_million,

        1000000.0 * total_transplants
            / NULLIF(population, 0)
            AS transplants_per_million,

        1000000.0 * living_transplants
            / NULLIF(population, 0)
            AS living_transplants_per_million,

        1000000.0 * deceased_transplants
            / NULLIF(population, 0)
            AS deceased_transplants_per_million,

        1000000.0 * reported_deaths
            / NULLIF(population, 0)
            AS deaths_per_million,

        1000000.0 * reported_withdrawals
            / NULLIF(population, 0)
            AS withdrawals_per_million

    FROM integrated
),

-- 8. Establish 2021 indicator baselines
baselines AS (
    SELECT
        metrics.*,

        FIRST_VALUE(active_waitlist_per_million)
            OVER (ORDER BY reporting_year)
            AS baseline_demand,

        FIRST_VALUE(transplants_per_million)
            OVER (ORDER BY reporting_year)
            AS baseline_supply,

        FIRST_VALUE(living_transplants_per_million)
            OVER (ORDER BY reporting_year)
            AS baseline_living,

        FIRST_VALUE(deceased_transplants_per_million)
            OVER (ORDER BY reporting_year)
            AS baseline_deceased,

        FIRST_VALUE(deaths_per_million)
            OVER (ORDER BY reporting_year)
            AS baseline_deaths,

        FIRST_VALUE(withdrawals_per_million)
            OVER (ORDER BY reporting_year)
            AS baseline_withdrawals,

        FIRST_VALUE(deceased_median_days)
            OVER (ORDER BY reporting_year)
            AS baseline_deceased_duration,

        FIRST_VALUE(living_median_days)
            OVER (ORDER BY reporting_year)
            AS baseline_living_duration,

        FIRST_VALUE(duration_gap_days)
            OVER (ORDER BY reporting_year)
            AS baseline_duration_gap

    FROM metrics
)

-- 9. Present integrated accessibility trends
SELECT
    reporting_year,
    population,
    total_waitlist,
    active_waitlist,
    total_transplants,
    living_transplants,
    deceased_transplants,
    reported_deaths,
    reported_withdrawals,
    combined_reported_outcomes,

    ROUND(active_waitlist_per_million, 2)
        AS active_waitlist_per_million,

    ROUND(transplants_per_million, 2)
        AS transplants_per_million,

    ROUND(living_transplants_per_million, 2)
        AS living_transplants_per_million,

    ROUND(deceased_transplants_per_million, 2)
        AS deceased_transplants_per_million,

    ROUND(deaths_per_million, 2)
        AS deaths_per_million,

    ROUND(withdrawals_per_million, 2)
        AS withdrawals_per_million,

    deceased_median_days,
    living_median_days,
    duration_gap_days,

    ROUND(
        100.0 * active_waitlist_per_million
        / NULLIF(baseline_demand, 0), 2
    ) AS demand_index,

    ROUND(
        100.0 * transplants_per_million
        / NULLIF(baseline_supply, 0), 2
    ) AS supply_index,

    ROUND(
        100.0 * living_transplants_per_million
        / NULLIF(baseline_living, 0), 2
    ) AS living_supply_index,

    ROUND(
        100.0 * deceased_transplants_per_million
        / NULLIF(baseline_deceased, 0), 2
    ) AS deceased_supply_index,

    ROUND(
        100.0 * deaths_per_million
        / NULLIF(baseline_deaths, 0), 2
    ) AS reported_death_index,

    ROUND(
        100.0 * withdrawals_per_million
        / NULLIF(baseline_withdrawals, 0), 2
    ) AS reported_withdrawal_index,

    ROUND(
        100.0 * deceased_median_days
        / NULLIF(baseline_deceased_duration, 0), 2
    ) AS deceased_duration_index,

    ROUND(
        100.0 * living_median_days
        / NULLIF(baseline_living_duration, 0), 2
    ) AS living_duration_index,

    ROUND(
        100.0 * duration_gap_days
        / NULLIF(baseline_duration_gap, 0), 2
    ) AS duration_gap_index,

    CASE
        WHEN deceased_median_days IS NULL
            AND living_median_days IS NULL
            THEN 'Duration data unavailable'
        ELSE 'Duration excludes Quebec'
    END AS duration_coverage

FROM baselines

ORDER BY reporting_year;
