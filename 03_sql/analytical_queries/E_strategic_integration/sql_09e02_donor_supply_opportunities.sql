
/* =========================================================
   SQL-09E02 | Donor Supply Opportunities
   Purpose: Identify donor-specific performance gaps.
   Period: 2021-2025
   Sources: CAN_01, CAN_12, USA_01, USA_06
   Scope: National kidney-only transplantation.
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

-- 2. Classify transplantation by donor pathway
classified AS (
    SELECT
        p.reporting_year,
        g.country_code,

        CASE
            WHEN dt.donor_type_code = 'living'
                THEN 'Living donor'
            WHEN ds.subtype_code = 'DNC'
                THEN 'DNC'
            WHEN ds.subtype_code = 'DCC'
                THEN 'DCC'
        END AS donor_pathway,

        f.transplant_count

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

    WHERE p.reporting_year BETWEEN 2021 AND 2025
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND v.status_code = 'reported'

        AND (
            dt.donor_type_code = 'living'
            OR (
                dt.donor_type_code = 'deceased'
                AND ds.subtype_code IN ('DNC', 'DCC')
            )
        )

        AND (
            (
                g.country_code = 'CAN'
                AND s.dataset_id = 'CAN_01'
                AND o.organ_type_code IN (
                    'kidney_single', 'kidney_en_bloc'
                )
            )
            OR
            (
                g.country_code = 'USA'
                AND s.dataset_id = 'USA_01'
            )
        )
),

-- 3. Aggregate transplantation by donor pathway
donor_counts AS (
    SELECT
        reporting_year,
        country_code,
        donor_pathway,
        SUM(transplant_count) AS transplants

    FROM classified

    GROUP BY
        reporting_year,
        country_code,
        donor_pathway
),

-- 4. Calculate population-adjusted activity
rates AS (
    SELECT
        d.*,
        p.population,

        1000000.0 * d.transplants
            / NULLIF(p.population, 0)
            AS transplants_per_million

    FROM donor_counts d
    JOIN population p
        USING (reporting_year, country_code)
),

-- 5. Establish historical pathway benchmarks
trends AS (
    SELECT
        rates.*,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN transplants
        END) OVER (
            PARTITION BY country_code, donor_pathway
        ) AS baseline_count,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN transplants_per_million
        END) OVER (
            PARTITION BY country_code, donor_pathway
        ) AS baseline_rate

    FROM rates
),

-- 6. Compare Canadian and US performance
comparison AS (
    SELECT
        c.reporting_year,
        c.donor_pathway,
        c.population AS canadian_population,
        c.transplants AS canadian_transplants,
        u.transplants AS us_transplants,

        c.transplants_per_million AS canadian_rate,
        u.transplants_per_million AS us_rate,

        u.transplants_per_million
            - c.transplants_per_million
            AS rate_gap,

        100.0 * (
            c.transplants - c.baseline_count
        ) / NULLIF(c.baseline_count, 0)
            AS canadian_count_growth_pct,

        100.0 * (
            u.transplants - u.baseline_count
        ) / NULLIF(u.baseline_count, 0)
            AS us_count_growth_pct,

        100.0 * (
            c.transplants_per_million - c.baseline_rate
        ) / NULLIF(c.baseline_rate, 0)
            AS canadian_rate_growth_pct,

        100.0 * (
            u.transplants_per_million - u.baseline_rate
        ) / NULLIF(u.baseline_rate, 0)
            AS us_rate_growth_pct

    FROM trends c

    JOIN trends u
        ON c.reporting_year = u.reporting_year
        AND c.donor_pathway = u.donor_pathway
        AND u.country_code = 'USA'

    WHERE c.country_code = 'CAN'
),

-- 7. Calculate illustrative benchmark opportunities
opportunities AS (
    SELECT
        comparison.*,

        us_rate * canadian_population / 1000000.0
            AS benchmark_canadian_transplants,

        rate_gap * canadian_population / 1000000.0
            AS benchmark_additional_transplants,

        SUM(rate_gap) OVER (
            PARTITION BY reporting_year
        ) AS total_rate_gap,

        MAX(CASE
            WHEN reporting_year = 2021
            THEN rate_gap
        END) OVER (
            PARTITION BY donor_pathway
        ) AS baseline_rate_gap

    FROM comparison
)

-- 8. Present donor-specific opportunities
SELECT
    reporting_year,
    donor_pathway,
    canadian_population,
    canadian_transplants,
    us_transplants,

    ROUND(canadian_rate, 2)
        AS canadian_transplants_per_million,

    ROUND(us_rate, 2)
        AS us_transplants_per_million,

    ROUND(rate_gap, 2)
        AS transplantation_rate_gap,

    ROUND(
        100.0 * canadian_rate
        / NULLIF(us_rate, 0), 2
    ) AS canadian_rate_as_pct_of_us,

    ROUND(canadian_count_growth_pct, 2)
        AS canadian_count_growth_pct,

    ROUND(us_count_growth_pct, 2)
        AS us_count_growth_pct,

    ROUND(canadian_rate_growth_pct, 2)
        AS canadian_rate_growth_pct,

    ROUND(us_rate_growth_pct, 2)
        AS us_rate_growth_pct,

    ROUND(rate_gap - baseline_rate_gap, 2)
        AS rate_gap_change_since_2021,

    ROUND(
        100.0 * rate_gap
        / NULLIF(total_rate_gap, 0), 2
    ) AS contribution_to_total_gap_pct,

    ROUND(benchmark_canadian_transplants, 2)
        AS benchmark_canadian_transplants,

    ROUND(benchmark_additional_transplants, 2)
        AS benchmark_additional_transplants,

    DENSE_RANK() OVER (
        PARTITION BY reporting_year
        ORDER BY rate_gap DESC
    ) AS benchmark_gap_rank

FROM opportunities

ORDER BY
    reporting_year,
    benchmark_gap_rank;
