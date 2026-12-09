
/* =========================================================
   SQL-09E03 | Integrated Provincial Performance
   Purpose: Identify provincial performance disparities.
   Period: 2024
   Sources: CAN_01, CAN_03, CAN_05, CAN_09, CAN_12
   Scope: Canadian kidney-only transplantation.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Retrieve national and provincial populations
WITH population AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_12'
        AND p.reporting_year = 2024
        AND g.country_code = 'CAN'
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        g.geography_name,
        g.geography_level
),

-- 2. Aggregate waitlist demand
demand AS (
    SELECT
        f.geography_id,
        SUM(f.waitlist_count) AS total_waitlist,

        SUM(CASE
            WHEN w.status_code = 'active'
            THEN f.waitlist_count
            ELSE 0
        END) AS active_waitlist

    FROM fact_waitlist_snapshot f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_organ_type o USING (organ_type_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_waitlist_status w USING (status_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_03'
        AND p.reporting_year = 2024
        AND o.organ_type_code IN (
            'kidney_single', 'kidney_en_bloc'
        )
        AND a.age_granularity = 'broad'
        AND w.status_code IN ('active', 'on_hold')
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 3. Aggregate transplantation by donor pathway
supply AS (
    SELECT
        f.geography_id,
        SUM(f.transplant_count) AS total_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'living'
            THEN f.transplant_count
            ELSE 0
        END) AS living_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'deceased'
            THEN f.transplant_count
            ELSE 0
        END) AS deceased_transplants,

        SUM(CASE
            WHEN ds.subtype_code = 'DNC'
            THEN f.transplant_count
            ELSE 0
        END) AS dnc_transplants,

        SUM(CASE
            WHEN ds.subtype_code = 'DCC'
            THEN f.transplant_count
            ELSE 0
        END) AS dcc_transplants

    FROM fact_transplant f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_organ_type o USING (organ_type_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_donor_subtype ds USING (donor_subtype_id)
    JOIN dim_donor_type dt
        ON ds.donor_type_id = dt.donor_type_id
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_01'
        AND p.reporting_year = 2024
        AND o.organ_type_code IN (
            'kidney_single', 'kidney_en_bloc'
        )
        AND a.age_granularity = 'broad'
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 4. Aggregate reported waitlist outcomes
outcomes AS (
    SELECT
        f.geography_id,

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
    JOIN dim_outcome o USING (outcome_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_05'
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 5. Retrieve median dialysis-to-transplant durations
duration AS (
    SELECT
        f.geography_id,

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
    JOIN dim_donor_type dt USING (donor_type_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_09'
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 6. Integrate provincial indicators
integrated AS (
    SELECT
        p.geography_name,
        p.geography_level,
        p.population,
        d.total_waitlist,
        d.active_waitlist,
        s.total_transplants,
        s.living_transplants,
        s.deceased_transplants,
        s.dnc_transplants,
        s.dcc_transplants,
        o.reported_deaths,
        o.reported_withdrawals,
        t.deceased_median_days,
        t.living_median_days,

        1000000.0 * d.active_waitlist
            / NULLIF(p.population, 0)
            AS active_waitlist_per_million,

        1000000.0 * s.total_transplants
            / NULLIF(p.population, 0)
            AS transplants_per_million,

        1000000.0 * s.living_transplants
            / NULLIF(p.population, 0)
            AS living_transplants_per_million,

        1000000.0 * s.dcc_transplants
            / NULLIF(p.population, 0)
            AS dcc_transplants_per_million,

        1000000.0 * o.reported_deaths
            / NULLIF(p.population, 0)
            AS deaths_per_million,

        1000000.0 * o.reported_withdrawals
            / NULLIF(p.population, 0)
            AS withdrawals_per_million

    FROM population p
    JOIN demand d USING (geography_id)
    LEFT JOIN supply s USING (geography_id)
    LEFT JOIN outcomes o USING (geography_id)
    LEFT JOIN duration t USING (geography_id)
),

-- 7. Establish national benchmarks
benchmarks AS (
    SELECT
        integrated.*,

        MAX(CASE
            WHEN geography_level = 'national'
            THEN active_waitlist_per_million
        END) OVER () AS national_demand_rate,

        MAX(CASE
            WHEN geography_level = 'national'
            THEN transplants_per_million
        END) OVER () AS national_supply_rate,

        MAX(CASE
            WHEN geography_level = 'national'
            THEN living_transplants_per_million
        END) OVER () AS national_living_rate,

        MAX(CASE
            WHEN geography_level = 'national'
            THEN dcc_transplants_per_million
        END) OVER () AS national_dcc_rate,

        MAX(CASE
            WHEN geography_level = 'national'
            THEN deaths_per_million
        END) OVER () AS national_death_rate

    FROM integrated
)

-- 8. Present integrated provincial performance
SELECT
    2024 AS reporting_year,
    geography_name,
    geography_level,
    population,
    total_waitlist,
    active_waitlist,
    total_transplants,
    living_transplants,
    deceased_transplants,
    dnc_transplants,
    dcc_transplants,
    reported_deaths,
    reported_withdrawals,

    ROUND(active_waitlist_per_million, 2)
        AS active_waitlist_per_million,

    ROUND(transplants_per_million, 2)
        AS transplants_per_million,

    ROUND(living_transplants_per_million, 2)
        AS living_transplants_per_million,

    ROUND(dcc_transplants_per_million, 2)
        AS dcc_transplants_per_million,

    ROUND(deaths_per_million, 2)
        AS deaths_per_million,

    ROUND(withdrawals_per_million, 2)
        AS withdrawals_per_million,

    ROUND(
        100.0 * living_transplants
        / NULLIF(total_transplants, 0), 2
    ) AS living_donor_share_pct,

    ROUND(
        100.0 * dcc_transplants
        / NULLIF(deceased_transplants, 0), 2
    ) AS dcc_share_of_deceased_pct,

    deceased_median_days,
    living_median_days,

    deceased_median_days - living_median_days
        AS duration_gap_days,

    ROUND(
        100.0 * active_waitlist_per_million
        / NULLIF(national_demand_rate, 0), 2
    ) AS demand_index,

    ROUND(
        100.0 * transplants_per_million
        / NULLIF(national_supply_rate, 0), 2
    ) AS supply_index,

    ROUND(
        100.0 * living_transplants_per_million
        / NULLIF(national_living_rate, 0), 2
    ) AS living_donor_index,

    ROUND(
        100.0 * dcc_transplants_per_million
        / NULLIF(national_dcc_rate, 0), 2
    ) AS dcc_index,

    ROUND(
        100.0 * deaths_per_million
        / NULLIF(national_death_rate, 0), 2
    ) AS reported_death_burden_index,

    CASE
        WHEN geography_level = 'national'
            THEN 'National benchmark'

        WHEN active_waitlist_per_million IS NULL
            OR transplants_per_million IS NULL
            THEN 'Insufficient data'

        WHEN active_waitlist_per_million
                > national_demand_rate
            AND transplants_per_million
                < national_supply_rate
            THEN 'Higher demand / Lower activity'

        WHEN active_waitlist_per_million
                > national_demand_rate
            AND transplants_per_million
                >= national_supply_rate
            THEN 'Higher demand / Higher activity'

        WHEN active_waitlist_per_million
                <= national_demand_rate
            AND transplants_per_million
                < national_supply_rate
            THEN 'Lower demand / Lower activity'

        ELSE 'Lower demand / Higher activity'

    END AS demand_supply_profile,

    CASE
        WHEN deceased_median_days IS NULL
            AND living_median_days IS NULL
            THEN 'Duration data unavailable'
        WHEN geography_level = 'national'
            THEN 'Excludes Quebec'
        WHEN living_median_days IS NULL
            OR deceased_median_days IS NULL
            THEN 'Partial duration coverage'
        ELSE 'Both donor durations reported'
    END AS duration_coverage

FROM benchmarks

ORDER BY
    CASE
        WHEN geography_level = 'national'
        THEN 0 ELSE 1
    END,
    demand_index DESC;
