
/* =========================================================
   SQL-09D10 | Integrated Patient Outcome Indicators
   Purpose: Consolidate national patient outcome measures.
   Period: 2021-2025
   Sources: CAN_05, CAN_09, CAN_12,
            USA_03, USA_04, USA_06
   Scope: National kidney transplantation outcomes.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Retrieve national populations
WITH population AS (
    SELECT
        p.reporting_year,
        g.country_code,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE p.reporting_year BETWEEN 2021 AND 2025
        AND g.geography_level = 'national'
        AND v.status_code = 'reported'
        AND (
            (g.country_code = 'CAN'
                AND s.dataset_id = 'CAN_12')
            OR
            (g.country_code = 'USA'
                AND s.dataset_id = 'USA_06')
        )

    GROUP BY
        p.reporting_year,
        g.country_code
),

-- 2. Aggregate Canadian waitlist outcomes
canadian_outcomes AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN o.outcome_code = 'can_death'
            THEN f.outcome_count
            ELSE 0
        END) AS reported_deaths,

        SUM(CASE
			WHEN o.outcome_code = 'can_withdrawal'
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
        AND g.country_code = 'CAN'
        AND g.geography_level = 'national'
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Aggregate US waitlist outcomes
us_outcomes AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN o.outcome_code = 'usa_died'
            THEN f.outcome_count
            ELSE 0
        END) AS reported_deaths,

        SUM(CASE
            WHEN o.outcome_code =
                'usa_too_sick_to_transplant'
            THEN f.outcome_count
            ELSE 0
        END) AS too_sick_removals,

        SUM(f.outcome_count)
            AS total_removals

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

    GROUP BY p.reporting_year
),

-- 4. Retrieve Canadian median durations
canadian_durations AS (
    SELECT
        p.reporting_year,

        MAX(CASE
            WHEN d.donor_type_code = 'deceased'
            THEN f.median_duration_days
        END) AS deceased_median_days,

        MAX(CASE
            WHEN d.donor_type_code = 'living'
            THEN f.median_duration_days
        END) AS living_median_days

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

    GROUP BY p.reporting_year
),

-- 5. Aggregate US status at transplantation
us_transplant_status AS (
    SELECT
        p.reporting_year,

        SUM(f.transplant_count)
            AS total_transplants,

        SUM(CASE
            WHEN w.status_code = 'temporarily_inactive'
            THEN f.transplant_count
            ELSE 0
        END) AS inactive_classified_transplants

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

    GROUP BY p.reporting_year
),

-- 6. Integrate country-specific indicators
integrated AS (
    SELECT
        p.reporting_year,
        p.country_code,
        p.population,

        CASE
            WHEN p.country_code = 'CAN'
                THEN c.reported_deaths
            WHEN p.country_code = 'USA'
                THEN u.reported_deaths
        END AS reported_deaths,

        c.reported_withdrawals
            AS canadian_withdrawals,

        u.too_sick_removals
            AS us_too_sick_removals,

        u.total_removals
            AS us_total_removals,

        d.deceased_median_days,
        d.living_median_days,

        t.total_transplants
            AS us_status_total_transplants,

        t.inactive_classified_transplants

    FROM population p

    LEFT JOIN canadian_outcomes c
        ON p.reporting_year = c.reporting_year
        AND p.country_code = 'CAN'

    LEFT JOIN us_outcomes u
        ON p.reporting_year = u.reporting_year
        AND p.country_code = 'USA'

    LEFT JOIN canadian_durations d
        ON p.reporting_year = d.reporting_year
        AND p.country_code = 'CAN'

    LEFT JOIN us_transplant_status t
        ON p.reporting_year = t.reporting_year
        AND p.country_code = 'USA'
),

-- 7. Calculate population-adjusted indicators
metrics AS (
    SELECT
        integrated.*,

        1000000.0 * reported_deaths
            / NULLIF(population, 0)
            AS deaths_per_million,

        1000000.0 * canadian_withdrawals
            / NULLIF(population, 0)
            AS withdrawals_per_million,

        1000000.0 * us_too_sick_removals
            / NULLIF(population, 0)
            AS too_sick_per_million

    FROM integrated
),

-- 8. Establish historical benchmarks
trends AS (
    SELECT
        metrics.*,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN deaths_per_million
        END) OVER (
            PARTITION BY country_code
        ) AS baseline_deaths_per_million

    FROM metrics
)

-- 9. Present integrated outcome indicators
SELECT
    reporting_year,
    country_code,
    population,
    reported_deaths,

    ROUND(deaths_per_million, 2)
        AS reported_deaths_per_million,

    ROUND(
        100.0 * deaths_per_million
        / NULLIF(baseline_deaths_per_million, 0), 2
    ) AS population_adjusted_death_index,

    canadian_withdrawals,

    ROUND(withdrawals_per_million, 2)
        AS canadian_withdrawals_per_million,

    us_too_sick_removals,

    ROUND(too_sick_per_million, 2)
        AS us_too_sick_per_million,

    us_total_removals,

    reported_deaths + us_too_sick_removals
        AS us_combined_clinical_removals,

    ROUND(
        100.0 * (
            reported_deaths + us_too_sick_removals
        ) / NULLIF(us_total_removals, 0), 2
    ) AS us_clinical_removal_share_pct,

    deceased_median_days
        AS canadian_deceased_median_days,

    living_median_days
        AS canadian_living_median_days,

    deceased_median_days - living_median_days
        AS canadian_duration_gap_days,

    us_status_total_transplants,

    inactive_classified_transplants
        AS us_inactive_classified_transplants,

    ROUND(
        100.0 * inactive_classified_transplants
        / NULLIF(us_status_total_transplants, 0), 2
    ) AS us_inactive_transplant_share_pct,

    CASE
        WHEN country_code = 'CAN'
            THEN 'Reported waitlist deaths'
        WHEN country_code = 'USA'
            THEN 'Death-related registration removals'
    END AS death_reporting_basis,

    CASE
        WHEN country_code = 'CAN'
            AND deceased_median_days IS NOT NULL
            THEN 'Excludes Quebec'
        WHEN country_code = 'CAN'
            THEN 'Duration data unavailable'
        ELSE 'Not applicable'
    END AS duration_data_coverage

FROM trends

ORDER BY
   reporting_year,
    country_code;
