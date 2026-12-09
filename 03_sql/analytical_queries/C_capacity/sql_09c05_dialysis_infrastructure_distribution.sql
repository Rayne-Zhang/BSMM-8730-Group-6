
/* =========================================================
   SQL-09C05 | Dialysis Infrastructure Distribution
   Purpose: Assess dialysis infrastructure and composition.
   Period: 2024
   Sources: CAN_14, CAN_12
   Scope: National, provincial and territorial.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate dialysis infrastructure by type
WITH dialysis_infrastructure AS (
    SELECT
        g.geography_id,
        p.reporting_year,

        SUM(CASE
            WHEN i.infrastructure_code =
                'full_care_dialysis_program'
            THEN f.facility_count
        END) AS full_care_programs,

        SUM(CASE
            WHEN i.infrastructure_code =
                'affiliated_community_centre'
            THEN f.facility_count
        END) AS community_centres,

        SUM(CASE
            WHEN i.infrastructure_code =
                'independent_hemodialysis_facility'
            THEN f.facility_count
        END) AS independent_facilities

    FROM fact_healthcare_infrastructure f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_infrastructure_type i
        ON f.infrastructure_type_id = i.infrastructure_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'CAN_14'
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        p.reporting_year
),

-- 2. Retrieve corresponding population estimates
population AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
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
        AND g.geography_level IN (
            'national', 'province', 'territory'
        )
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year
),

-- 3. Integrate infrastructure and population
geographic_metrics AS (
    SELECT
        p.reporting_year,
        p.geography_name,
        p.geography_level,
        p.population,

        d.full_care_programs,
        d.community_centres,
        d.independent_facilities,

        d.full_care_programs
            + d.community_centres
            + d.independent_facilities
            AS total_dialysis_facilities

    FROM population p
    LEFT JOIN dialysis_infrastructure d
        ON p.geography_id = d.geography_id
        AND p.reporting_year = d.reporting_year
),

-- 4. Establish national infrastructure benchmark
national_benchmark AS (
    SELECT
        total_dialysis_facilities AS national_facilities,
        population AS national_population

    FROM geographic_metrics
    WHERE geography_level = 'national'
),

-- 5. Calculate population-adjusted indicators
capacity_metrics AS (
    SELECT
        g.*,
        n.national_facilities,
        n.national_population,

        1000000.0 * total_dialysis_facilities
            / NULLIF(population, 0)
            AS facilities_per_million

    FROM geographic_metrics g
    CROSS JOIN national_benchmark n
)

-- 6. Present infrastructure composition and rankings
SELECT
    reporting_year,
    geography_name,
    geography_level,
    population,
    full_care_programs,
    community_centres,
    independent_facilities,
    total_dialysis_facilities,

    ROUND(facilities_per_million, 2)
        AS facilities_per_million,

    ROUND(
        1.0 * population
        / NULLIF(total_dialysis_facilities, 0), 0
    ) AS population_per_facility,

    ROUND(
        100.0 * full_care_programs
        / NULLIF(total_dialysis_facilities, 0), 2
    ) AS full_care_share_pct,

    ROUND(
        100.0 * community_centres
        / NULLIF(total_dialysis_facilities, 0), 2
    ) AS community_centre_share_pct,

    ROUND(
        100.0 * independent_facilities
        / NULLIF(total_dialysis_facilities, 0), 2
    ) AS independent_facility_share_pct,

    ROUND(
        100.0 * total_dialysis_facilities
        / NULLIF(national_facilities, 0), 2
    ) AS national_facility_share_pct,

    ROUND(
        100.0 * population
        / NULLIF(national_population, 0), 2
    ) AS national_population_share_pct,

    CASE
        WHEN full_care_programs IS NULL
            AND community_centres IS NULL
            AND independent_facilities IS NULL
            THEN 'Not reported'
        WHEN total_dialysis_facilities IS NULL
            THEN 'Incomplete reporting'
        ELSE 'Reported'
    END AS reporting_status,

    CASE
        WHEN facilities_per_million IS NOT NULL
            AND geography_level <> 'national'
        THEN DENSE_RANK() OVER (
            PARTITION BY
                CASE
                    WHEN geography_level = 'national'
                    THEN 'national'
                    ELSE 'subnational'
                END
            ORDER BY facilities_per_million DESC
        )
    END AS facility_density_rank

FROM capacity_metrics
ORDER BY
    CASE
        WHEN geography_level = 'national' THEN 0
        ELSE 1
    END,
    facilities_per_million IS NULL,
    facilities_per_million DESC,
    geography_name;
