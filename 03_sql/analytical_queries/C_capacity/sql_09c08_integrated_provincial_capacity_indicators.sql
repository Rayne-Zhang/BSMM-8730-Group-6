
/* =========================================================
   SQL-09C08 | Integrated Provincial Capacity Indicators
   Purpose: Consolidate demand, supply and capacity metrics.
   Period: 2024
   Sources: CAN_01, CAN_03, CAN_11, CAN_12, CAN_13, CAN_14
   Scope: National and reporting provinces.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Aggregate population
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
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        g.geography_name,
        g.geography_level
),

-- 2. Aggregate kidney waitlist demand
waitlist AS (
    SELECT
        f.geography_id,
        SUM(f.waitlist_count) AS total_waitlist,

        SUM(CASE
            WHEN ws.status_code = 'active'
            THEN f.waitlist_count ELSE 0
        END) AS active_waitlist

    FROM fact_waitlist_snapshot f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_waitlist_status ws USING (status_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_03'
        AND p.reporting_year = 2024
        AND a.age_group_code IN ('adult', 'pediatric')
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 3. Aggregate kidney transplantation activity
transplants AS (
    SELECT
        f.geography_id,
        SUM(f.transplant_count) AS total_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'living'
            THEN f.transplant_count ELSE 0
        END) AS living_transplants,

        SUM(CASE
            WHEN dt.donor_type_code = 'deceased'
            THEN f.transplant_count ELSE 0
        END) AS deceased_transplants,

        SUM(CASE
            WHEN ds.subtype_code = 'DNC'
            THEN f.transplant_count ELSE 0
        END) AS dnc_transplants,

        SUM(CASE
            WHEN ds.subtype_code = 'DCC'
            THEN f.transplant_count ELSE 0
        END) AS dcc_transplants

    FROM fact_transplant f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_organ_type o USING (organ_type_id)
    JOIN dim_donor_subtype ds USING (donor_subtype_id)
    JOIN dim_donor_type dt USING (donor_type_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_01'
        AND p.reporting_year = 2024
        AND a.age_granularity = 'broad'
        AND o.organ_type_code IN (
            'kidney_single',
            'kidney_en_bloc'
        )
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 4. Aggregate nephrology workforce
workforce AS (
    SELECT
        f.geography_id,

        SUM(CASE
            WHEN sp.specialty_code = 'nephrology'
            THEN f.physician_count
        END) AS nephrologists,

        SUM(CASE
            WHEN sp.specialty_code = 'pediatric_nephrology'
            THEN f.physician_count
        END) AS pediatric_nephrologists

    FROM fact_nephrology_workforce f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_specialty sp USING (specialty_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_11'
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 5. Aggregate transplant and dialysis infrastructure
infrastructure AS (
    SELECT
        f.geography_id,

        SUM(CASE
            WHEN s.dataset_id = 'CAN_13'
                AND i.infrastructure_code =
                    'kidney_transplant_program'
            THEN f.facility_count
        END) AS transplant_programs,

        SUM(CASE
            WHEN s.dataset_id = 'CAN_14'
                AND i.infrastructure_code =
                    'full_care_dialysis_program'
            THEN f.facility_count
        END) AS full_care_programs,

        SUM(CASE
            WHEN s.dataset_id = 'CAN_14'
                AND i.infrastructure_code =
                    'affiliated_community_centre'
            THEN f.facility_count
        END) AS community_centres,

        SUM(CASE
            WHEN s.dataset_id = 'CAN_14'
                AND i.infrastructure_code =
                    'independent_hemodialysis_facility'
            THEN f.facility_count
        END) AS independent_facilities

    FROM fact_healthcare_infrastructure f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_infrastructure_type i
        USING (infrastructure_type_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id IN ('CAN_13', 'CAN_14')
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 6. Consolidate geographic indicators
integrated AS (
    SELECT
        p.geography_name,
        p.geography_level,
        p.population,
        q.total_waitlist,
        q.active_waitlist,
        t.total_transplants,
        t.living_transplants,
        t.deceased_transplants,
        t.dnc_transplants,
        t.dcc_transplants,
        w.nephrologists,
        w.pediatric_nephrologists,
        i.transplant_programs,

        i.full_care_programs
            + i.community_centres
            + i.independent_facilities
            AS dialysis_facilities

    FROM population p
    JOIN waitlist q USING (geography_id)
    LEFT JOIN transplants t USING (geography_id)
    LEFT JOIN workforce w USING (geography_id)
    LEFT JOIN infrastructure i USING (geography_id)

    WHERE p.geography_level IN ('national', 'province')
),

-- 7. Calculate standardized indicators
metrics AS (
    SELECT
        integrated.*,

        1000000.0 * active_waitlist
            / NULLIF(population, 0)
            AS active_waitlist_per_million,

        1000000.0 * total_transplants
            / NULLIF(population, 0)
            AS transplants_per_million,

        1000000.0 * nephrologists
            / NULLIF(population, 0)
            AS nephrologists_per_million,

        1000000.0 * transplant_programs
            / NULLIF(population, 0)
            AS programs_per_million,

        1000000.0 * dialysis_facilities
            / NULLIF(population, 0)
            AS dialysis_facilities_per_million,

        1.0 * total_transplants
            / NULLIF(transplant_programs, 0)
            AS transplants_per_program,

        1.0 * active_waitlist
            / NULLIF(nephrologists, 0)
            AS active_waitlist_per_nephrologist,

        1.0 * active_waitlist
            / NULLIF(transplant_programs, 0)
            AS active_waitlist_per_program

    FROM integrated
),

-- 8. Establish national benchmarks
benchmark AS (
    SELECT
        active_waitlist_per_million AS national_demand,
        transplants_per_million AS national_supply,
        nephrologists_per_million AS national_workforce,
        programs_per_million AS national_program_density,
        dialysis_facilities_per_million AS national_dialysis,
        transplants_per_program AS national_program_activity,
        active_waitlist_per_nephrologist
            AS national_workforce_burden,
        active_waitlist_per_program
            AS national_program_burden

    FROM metrics
    WHERE geography_level = 'national'
)

-- 9. Present integrated capacity profiles
SELECT
    2024 AS reporting_year,
    m.geography_name,
    m.geography_level,
    m.population,
    m.total_waitlist,
    m.active_waitlist,
    m.total_transplants,
    m.living_transplants,
    m.deceased_transplants,
    m.dnc_transplants,
    m.dcc_transplants,
    m.nephrologists,
    m.pediatric_nephrologists,
    m.transplant_programs,
    m.dialysis_facilities,

    ROUND(m.active_waitlist_per_million, 2)
        AS active_waitlist_per_million,

    ROUND(m.transplants_per_million, 2)
        AS transplants_per_million,

    ROUND(m.nephrologists_per_million, 2)
        AS nephrologists_per_million,

    ROUND(m.programs_per_million, 2)
        AS programs_per_million,

    ROUND(m.dialysis_facilities_per_million, 2)
        AS dialysis_facilities_per_million,

    ROUND(m.transplants_per_program, 2)
        AS transplants_per_program,

    ROUND(m.active_waitlist_per_nephrologist, 2)
        AS active_waitlist_per_nephrologist,

    ROUND(m.active_waitlist_per_program, 2)
        AS active_waitlist_per_program,

    ROUND(100.0 * m.active_waitlist_per_million
        / NULLIF(b.national_demand, 0), 2)
        AS demand_index,

    ROUND(100.0 * m.transplants_per_million
        / NULLIF(b.national_supply, 0), 2)
        AS supply_index,

    ROUND(100.0 * m.nephrologists_per_million
        / NULLIF(b.national_workforce, 0), 2)
        AS workforce_index,

    ROUND(100.0 * m.programs_per_million
        / NULLIF(b.national_program_density, 0), 2)
        AS program_density_index,

    ROUND(100.0 * m.dialysis_facilities_per_million
        / NULLIF(b.national_dialysis, 0), 2)
        AS dialysis_infrastructure_index,

    ROUND(100.0 * m.transplants_per_program
        / NULLIF(b.national_program_activity, 0), 2)
        AS program_activity_index,

    ROUND(100.0 * m.active_waitlist_per_nephrologist
        / NULLIF(b.national_workforce_burden, 0), 2)
        AS workforce_burden_index,

    ROUND(100.0 * m.active_waitlist_per_program
        / NULLIF(b.national_program_burden, 0), 2)
        AS program_burden_index,

    CASE
        WHEN m.geography_level = 'national'
            THEN 'National benchmark'
        WHEN m.active_waitlist_per_million IS NULL
            OR m.transplants_per_million IS NULL
            THEN 'Insufficient data'
        WHEN m.active_waitlist_per_million > b.national_demand
            AND m.transplants_per_million < b.national_supply
            THEN 'Higher demand / Lower activity'
        WHEN m.active_waitlist_per_million > b.national_demand
            AND m.transplants_per_million >= b.national_supply
            THEN 'Higher demand / Higher activity'
        WHEN m.active_waitlist_per_million <= b.national_demand
            AND m.transplants_per_million < b.national_supply
            THEN 'Lower demand / Lower activity'
        ELSE 'Lower demand / Higher activity'
    END AS demand_supply_profile

FROM metrics m
CROSS JOIN benchmark b

ORDER BY
    CASE
        WHEN m.geography_level = 'national' THEN 0
        ELSE 1
    END,
    m.active_waitlist_per_million DESC;
