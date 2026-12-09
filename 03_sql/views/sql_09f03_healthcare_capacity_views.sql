
/* =========================================================
   SQL-09F03 | Healthcare Capacity Views
   Purpose: Create reusable healthcare capacity views.
   Period: 2021-2025; infrastructure benchmark 2024.
   Sources: SQL-09C01 through SQL-09C08
   Scope: Canadian national and subnational indicators.
   ========================================================= */

USE kidney_transplant_analytics;


/* =========================================================
   VIEW 01 | Canadian Nephrology Workforce Trends
   Source: SQL-09C01
   Note: Unavailable 2025 workforce remains NULL.
   ========================================================= */

CREATE OR REPLACE VIEW
vw_canadian_nephrology_workforce_trends AS

-- 1. Aggregate annual workforce
WITH annual_workforce AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN sp.specialty_code = 'nephrology'
            AND v.status_code = 'reported'
            THEN f.physician_count
        END) AS nephrologists,

        SUM(CASE
            WHEN sp.specialty_code = 'pediatric_nephrology'
            AND v.status_code = 'reported'
            THEN f.physician_count
        END) AS pediatric_nephrologists

    FROM fact_nephrology_workforce f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_specialty sp USING (specialty_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_11'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025

    GROUP BY p.reporting_year
),

-- 2. Retrieve national population
annual_population AS (
    SELECT
        p.reporting_year,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_12'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Calculate workforce totals and density
annual_metrics AS (
    SELECT
        p.reporting_year,
        p.population,
        w.nephrologists,
        w.pediatric_nephrologists,

        w.nephrologists + w.pediatric_nephrologists
            AS total_nephrology_workforce,

        1000000.0 * (
            w.nephrologists + w.pediatric_nephrologists
        ) / NULLIF(p.population, 0)
            AS workforce_per_million

    FROM annual_population p
    LEFT JOIN annual_workforce w
        ON p.reporting_year = w.reporting_year
),

-- 4. Establish historical comparisons
annual_comparison AS (
    SELECT
        *,

        LAG(total_nephrology_workforce) OVER (
            ORDER BY reporting_year
        ) AS previous_year_workforce,

        FIRST_VALUE(total_nephrology_workforce) OVER (
            ORDER BY reporting_year
        ) AS baseline_workforce,

        FIRST_VALUE(population) OVER (
            ORDER BY reporting_year
        ) AS baseline_population,

        FIRST_VALUE(workforce_per_million) OVER (
            ORDER BY reporting_year
        ) AS baseline_workforce_density

    FROM annual_metrics
)

-- 5. Present workforce indicators
SELECT
    reporting_year,
    population,
    nephrologists,
    pediatric_nephrologists,
    total_nephrology_workforce,

    ROUND(workforce_per_million, 2)
        AS workforce_per_million,

    ROUND(
        100.0 * pediatric_nephrologists
        / NULLIF(total_nephrology_workforce, 0), 2
    ) AS pediatric_workforce_share_pct,

    total_nephrology_workforce - previous_year_workforce
        AS annual_workforce_change,

    ROUND(
        100.0 * (
            total_nephrology_workforce
            - previous_year_workforce
        ) / NULLIF(previous_year_workforce, 0), 2
    ) AS workforce_yoy_growth_pct,

    ROUND(
        100.0 * (
            total_nephrology_workforce
            - baseline_workforce
        ) / NULLIF(baseline_workforce, 0), 2
    ) AS workforce_growth_since_2021_pct,

    ROUND(
        100.0 * (population - baseline_population)
        / NULLIF(baseline_population, 0), 2
    ) AS population_growth_since_2021_pct,

    ROUND(
        100.0 * (
            workforce_per_million
            - baseline_workforce_density
        ) / NULLIF(baseline_workforce_density, 0), 2
    ) AS density_growth_since_2021_pct

FROM annual_comparison;


/* =========================================================
   VIEW 02 | Provincial Nephrologist Density
   Source: SQL-09C02
   Period: 2021-2024
   ========================================================= */

CREATE OR REPLACE VIEW
vw_provincial_nephrologist_density AS

-- 1. Aggregate provincial workforce
WITH provincial_workforce AS (
    SELECT
        g.geography_id,
        g.geography_name,
        p.reporting_year,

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
    JOIN dim_geography g USING (geography_id)
    JOIN dim_specialty sp USING (specialty_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_11'
        AND g.geography_level = 'province'
        AND p.reporting_year BETWEEN 2021 AND 2024
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        g.geography_name,
        p.reporting_year
),

-- 2. Retrieve provincial population
provincial_population AS (
    SELECT
        g.geography_id,
        p.reporting_year,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_12'
        AND g.geography_level = 'province'
        AND p.reporting_year BETWEEN 2021 AND 2024
        AND v.status_code = 'reported'

    GROUP BY g.geography_id, p.reporting_year
),

-- 3. Calculate workforce density
provincial_metrics AS (
    SELECT
        w.*,
        p.population,

        w.nephrologists + w.pediatric_nephrologists
            AS total_nephrology_workforce,

        1000000.0 * w.nephrologists
            / NULLIF(p.population, 0)
            AS nephrologists_per_million,

        1000000.0 * w.pediatric_nephrologists
            / NULLIF(p.population, 0)
            AS pediatric_nephrologists_per_million,

        1000000.0 * (
            w.nephrologists + w.pediatric_nephrologists
        ) / NULLIF(p.population, 0)
            AS total_workforce_per_million

    FROM provincial_workforce w
    LEFT JOIN provincial_population p
        ON w.geography_id = p.geography_id
        AND w.reporting_year = p.reporting_year
),

-- 4. Establish historical comparisons
provincial_comparison AS (
    SELECT
        *,

        FIRST_VALUE(nephrologists) OVER (
            PARTITION BY geography_id
            ORDER BY reporting_year
        ) AS baseline_nephrologists,

        FIRST_VALUE(nephrologists_per_million) OVER (
            PARTITION BY geography_id
            ORDER BY reporting_year
        ) AS baseline_density,

        MIN(reporting_year) OVER (
            PARTITION BY geography_id
        ) AS baseline_year

    FROM provincial_metrics
)

-- 5. Present provincial workforce indicators
SELECT
    reporting_year,
    geography_name,
    population,
    nephrologists,
    pediatric_nephrologists,
    total_nephrology_workforce,

    ROUND(nephrologists_per_million, 2)
        AS nephrologists_per_million,

    ROUND(pediatric_nephrologists_per_million, 2)
        AS pediatric_nephrologists_per_million,

    ROUND(total_workforce_per_million, 2)
        AS total_workforce_per_million,

    CASE WHEN baseline_year = 2021 THEN
        ROUND(
            100.0 * (nephrologists - baseline_nephrologists)
            / NULLIF(baseline_nephrologists, 0), 2
        )
    END AS nephrologist_growth_since_2021_pct,

    CASE WHEN baseline_year = 2021 THEN
        ROUND(
            100.0 * (
                nephrologists_per_million - baseline_density
            ) / NULLIF(baseline_density, 0), 2
        )
    END AS density_growth_since_2021_pct,

    CASE WHEN nephrologists_per_million IS NOT NULL THEN
        DENSE_RANK() OVER (
            PARTITION BY reporting_year
            ORDER BY nephrologists_per_million DESC
        )
    END AS nephrologist_density_rank

FROM provincial_comparison;


/* =========================================================
   VIEW 03 | Pediatric Nephrology Workforce
   Source: SQL-09C03
   Note: Density denominator is total population.
   ========================================================= */

CREATE OR REPLACE VIEW
vw_pediatric_nephrology_workforce AS

-- 1. Retrieve pediatric transplantation
WITH pediatric_transplants AS (
    SELECT
        reporting_year,
        total_transplants AS pediatric_transplants,
        living_transplants,
        deceased_transplants

    FROM vw_age_group_transplantation

    WHERE country_code = 'CAN'
        AND age_group = 'pediatric'
),

-- 2. Aggregate pediatric waitlist demand
pediatric_waitlist AS (
    SELECT
        p.reporting_year,
        SUM(f.waitlist_count) AS pediatric_waitlist,

        SUM(CASE
            WHEN ws.status_code = 'active'
            THEN f.waitlist_count ELSE 0
        END) AS active_pediatric_waitlist

    FROM fact_waitlist_snapshot f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_waitlist_status ws USING (status_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_03'
        AND g.geography_level = 'national'
        AND a.age_group_code = 'pediatric'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Integrate workforce, demand and supply
annual_metrics AS (
    SELECT
        w.reporting_year,
        w.population,
        w.pediatric_nephrologists,
        t.pediatric_transplants,
        t.living_transplants,
        t.deceased_transplants,
        q.pediatric_waitlist,
        q.active_pediatric_waitlist

    FROM vw_canadian_nephrology_workforce_trends w
    LEFT JOIN pediatric_transplants t
        ON w.reporting_year = t.reporting_year
    LEFT JOIN pediatric_waitlist q
        ON w.reporting_year = q.reporting_year
)

-- 4. Present comparative pediatric indicators
SELECT
    reporting_year,
    population,
    pediatric_nephrologists,
    pediatric_waitlist,
    active_pediatric_waitlist,
    pediatric_transplants,
    living_transplants,
    deceased_transplants,

    ROUND(
        1000000.0 * pediatric_nephrologists
        / NULLIF(population, 0), 2
    ) AS pediatric_nephrologists_per_million_total_pop,

    ROUND(
        1.0 * pediatric_transplants
        / NULLIF(pediatric_nephrologists, 0), 2
    ) AS transplants_per_pediatric_nephrologist,

    ROUND(
        1.0 * active_pediatric_waitlist
        / NULLIF(pediatric_nephrologists, 0), 2
    ) AS active_waitlist_per_pediatric_nephrologist,

    ROUND(
        100.0 * (
            pediatric_nephrologists -
            FIRST_VALUE(pediatric_nephrologists) OVER (
                ORDER BY reporting_year
            )
        ) / NULLIF(
            FIRST_VALUE(pediatric_nephrologists) OVER (
                ORDER BY reporting_year
            ), 0
        ), 2
    ) AS workforce_growth_since_2021_pct,

    ROUND(
        100.0 * (
            pediatric_transplants -
            FIRST_VALUE(pediatric_transplants) OVER (
                ORDER BY reporting_year
            )
        ) / NULLIF(
            FIRST_VALUE(pediatric_transplants) OVER (
                ORDER BY reporting_year
            ), 0
        ), 2
    ) AS transplant_growth_since_2021_pct

FROM annual_metrics;


/* =========================================================
   VIEW 04 | Kidney Transplant Program Distribution
   Source: SQL-09C04
   Period: 2024
   ========================================================= */

CREATE OR REPLACE VIEW
vw_kidney_transplant_program_distribution AS

-- 1. Aggregate reported transplant programs
WITH transplant_programs AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year,
        SUM(f.facility_count) AS transplant_programs

    FROM fact_healthcare_infrastructure f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_infrastructure_type i
        USING (infrastructure_type_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_13'
        AND i.infrastructure_code = 'kidney_transplant_program'
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year
),

-- 2. Retrieve population estimates
population AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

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

-- 3. Establish national benchmarks
national_benchmark AS (
    SELECT
        t.transplant_programs AS national_programs,
        p.population AS national_population

    FROM transplant_programs t
    JOIN population p
        ON t.geography_id = p.geography_id
        AND t.reporting_year = p.reporting_year

    WHERE t.geography_level = 'national'
),

-- 4. Calculate infrastructure indicators
geographic_metrics AS (
    SELECT
        p.reporting_year,
        p.geography_name,
        p.geography_level,
        p.population,
        t.transplant_programs,
        n.national_programs,
        n.national_population,

        1000000.0 * t.transplant_programs
            / NULLIF(p.population, 0)
            AS programs_per_million,

        1.0 * p.population
            / NULLIF(t.transplant_programs, 0)
            AS population_per_program

    FROM population p
    LEFT JOIN transplant_programs t
        ON p.geography_id = t.geography_id
        AND p.reporting_year = t.reporting_year

    CROSS JOIN national_benchmark n
)

-- 5. Present program distribution indicators
SELECT
    reporting_year,
    geography_name,
    geography_level,
    population,
    transplant_programs,

    ROUND(programs_per_million, 2)
        AS programs_per_million,

    ROUND(population_per_program, 0)
        AS population_per_program,

    ROUND(
        100.0 * transplant_programs
        / NULLIF(national_programs, 0), 2
    ) AS national_program_share_pct,

    ROUND(
        100.0 * population
        / NULLIF(national_population, 0), 2
    ) AS national_population_share_pct,

    ROUND(
        (100.0 * transplant_programs
            / NULLIF(national_programs, 0))
        -
        (100.0 * population
            / NULLIF(national_population, 0)), 2
    ) AS program_population_share_gap_pp,

    CASE
        WHEN transplant_programs IS NULL
            THEN 'Not reported'
        WHEN transplant_programs = 0
            THEN 'Reported zero'
        ELSE 'Reported programs'
    END AS reporting_status,

    CASE
        WHEN programs_per_million IS NOT NULL
        AND geography_level <> 'national'
        THEN DENSE_RANK() OVER (
            PARTITION BY
                CASE
                    WHEN geography_level = 'national'
                    THEN 'national'
                    ELSE 'subnational'
                END
            ORDER BY programs_per_million DESC
        )
    END AS program_density_rank

FROM geographic_metrics;


/* =========================================================
   VIEW 05 | Dialysis Infrastructure Distribution
   Source: SQL-09C05
   Period: 2024
   ========================================================= */

CREATE OR REPLACE VIEW
vw_dialysis_infrastructure_distribution AS

-- 1. Aggregate dialysis infrastructure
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
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_infrastructure_type i
        USING (infrastructure_type_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_14'
        AND p.reporting_year = 2024
        AND v.status_code = 'reported'

    GROUP BY g.geography_id, p.reporting_year
),

-- 2. Retrieve population estimates
population AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year,
        SUM(f.population_count) AS population

    FROM fact_population f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_value_status v USING (value_status_id)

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

-- 4. Establish national benchmarks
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

-- 6. Present dialysis infrastructure indicators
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

FROM capacity_metrics;


/* =========================================================
   VIEW 06 | Transplant Activity per Program
   Source: SQL-09C06
   Note: Activity ratios do not measure actual efficiency.
   ========================================================= */

CREATE OR REPLACE VIEW
vw_transplant_activity_per_program AS

-- 1. Aggregate kidney transplantation activity
WITH transplant_activity AS (
    SELECT
        g.geography_name,
        g.geography_level,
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
    JOIN dim_geography g USING (geography_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_organ_type o USING (organ_type_id)
    JOIN dim_donor_subtype ds USING (donor_subtype_id)
    JOIN dim_donor_type dt USING (donor_type_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_01'
        AND p.reporting_year = 2024
        AND a.age_granularity = 'broad'
        AND o.organ_type_code IN (
            'kidney_single', 'kidney_en_bloc'
        )
        AND v.status_code = 'reported'
        AND g.geography_level IN ('national', 'province')

    GROUP BY g.geography_name, g.geography_level
),

-- 2. Integrate infrastructure and activity
program_metrics AS (
    SELECT
        t.geography_name,
        t.geography_level,
        t.population,
        t.transplant_programs,
        a.total_transplants,
        a.living_transplants,
        a.deceased_transplants,
        a.dnc_transplants,
        a.dcc_transplants,

        1.0 * a.total_transplants
            / NULLIF(t.transplant_programs, 0)
            AS transplants_per_program,

        1000000.0 * a.total_transplants
            / NULLIF(t.population, 0)
            AS transplants_per_million,

        1000000.0 * t.transplant_programs
            / NULLIF(t.population, 0)
            AS programs_per_million

    FROM vw_kidney_transplant_program_distribution t
    LEFT JOIN transplant_activity a
        ON t.geography_name = a.geography_name
        AND t.geography_level = a.geography_level

    WHERE t.transplant_programs IS NOT NULL
        AND t.geography_level IN ('national', 'province')
),

-- 3. Establish national benchmarks
national_benchmark AS (
    SELECT
        transplants_per_program AS national_activity_per_program,
        total_transplants AS national_transplants,
        transplant_programs AS national_programs

    FROM program_metrics
    WHERE geography_level = 'national'
)

-- 4. Present transplant program activity
SELECT
    2024 AS reporting_year,
    m.geography_name,
    m.geography_level,
    m.population,
    m.transplant_programs,
    m.total_transplants,
    m.living_transplants,
    m.deceased_transplants,
    m.dnc_transplants,
    m.dcc_transplants,

    ROUND(m.transplants_per_program, 2)
        AS transplants_per_program,

    ROUND(
        1.0 * m.living_transplants
        / NULLIF(m.transplant_programs, 0), 2
    ) AS living_transplants_per_program,

    ROUND(
        1.0 * m.deceased_transplants
        / NULLIF(m.transplant_programs, 0), 2
    ) AS deceased_transplants_per_program,

    ROUND(m.transplants_per_million, 2)
        AS transplants_per_million,

    ROUND(m.programs_per_million, 2)
        AS programs_per_million,

    ROUND(
        100.0 * m.transplants_per_program
        / NULLIF(n.national_activity_per_program, 0), 2
    ) AS national_activity_index,

    ROUND(
        100.0 * m.total_transplants
        / NULLIF(n.national_transplants, 0), 2
    ) AS national_transplant_share_pct,

    ROUND(
        100.0 * m.transplant_programs
        / NULLIF(n.national_programs, 0), 2
    ) AS national_program_share_pct,

    CASE
        WHEN m.geography_level <> 'national'
        AND m.transplants_per_program IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY m.geography_level
            ORDER BY m.transplants_per_program DESC
        )
    END AS activity_per_program_rank

FROM program_metrics m
CROSS JOIN national_benchmark n;


/* =========================================================
   VIEW 07 | Waitlist Burden Relative to Workforce
   Source: SQL-09C07
   Note: Ratios do not represent actual physician caseloads.
   ========================================================= */

CREATE OR REPLACE VIEW
vw_waitlist_burden_relative_to_workforce AS

-- 1. Aggregate active kidney waitlist demand
WITH waitlist_demand AS (
    SELECT
        g.geography_id,
        g.geography_name,
        g.geography_level,
        SUM(f.waitlist_count) AS active_waitlist

    FROM fact_waitlist_snapshot f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_age_group a USING (age_group_id)
    JOIN dim_waitlist_status ws USING (status_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_03'
        AND p.reporting_year = 2024
        AND a.age_group_code IN ('adult', 'pediatric')
        AND ws.status_code = 'active'
        AND v.status_code = 'reported'
        AND g.geography_level IN ('national', 'province')

    GROUP BY
        g.geography_id,
        g.geography_name,
        g.geography_level
),

-- 2. Aggregate general nephrology workforce
workforce AS (
    SELECT
        g.geography_id,
        SUM(f.physician_count) AS nephrologists

    FROM fact_nephrology_workforce f
    JOIN dim_source s USING (source_id)
    JOIN dim_period p USING (period_id)
    JOIN dim_geography g USING (geography_id)
    JOIN dim_specialty sp USING (specialty_id)
    JOIN dim_value_status v USING (value_status_id)

    WHERE s.dataset_id = 'CAN_11'
        AND p.reporting_year = 2024
        AND sp.specialty_code = 'nephrology'
        AND v.status_code = 'reported'

    GROUP BY g.geography_id
),

-- 3. Integrate demand and capacity
capacity_metrics AS (
    SELECT
        d.geography_name,
        d.geography_level,
        p.population,
        d.active_waitlist,
        w.nephrologists,
        p.transplant_programs,

        1000000.0 * d.active_waitlist
            / NULLIF(p.population, 0)
            AS active_waitlist_per_million,

        1000000.0 * w.nephrologists
            / NULLIF(p.population, 0)
            AS nephrologists_per_million,

        1.0 * d.active_waitlist
            / NULLIF(w.nephrologists, 0)
            AS active_waitlist_per_nephrologist,

        1.0 * d.active_waitlist
            / NULLIF(p.transplant_programs, 0)
            AS active_waitlist_per_program

    FROM waitlist_demand d
    LEFT JOIN workforce w
        ON d.geography_id = w.geography_id
    LEFT JOIN vw_kidney_transplant_program_distribution p
        ON d.geography_name = p.geography_name
        AND d.geography_level = p.geography_level
),

-- 4. Establish national benchmarks
national_benchmark AS (
    SELECT
        active_waitlist_per_nephrologist
            AS national_workforce_burden,

        active_waitlist_per_program
            AS national_program_burden

    FROM capacity_metrics
    WHERE geography_level = 'national'
)

-- 5. Present relative demand-capacity indicators
SELECT
    2024 AS reporting_year,
    m.geography_name,
    m.geography_level,
    m.population,
    m.active_waitlist,
    m.nephrologists,
    m.transplant_programs,

    ROUND(m.active_waitlist_per_million, 2)
        AS active_waitlist_per_million,

    ROUND(m.nephrologists_per_million, 2)
        AS nephrologists_per_million,

    ROUND(m.active_waitlist_per_nephrologist, 2)
        AS active_waitlist_per_nephrologist,

    ROUND(m.active_waitlist_per_program, 2)
        AS active_waitlist_per_program,

    ROUND(
        100.0 * m.active_waitlist_per_nephrologist
        / NULLIF(n.national_workforce_burden, 0), 2
    ) AS workforce_burden_index,

    ROUND(
        100.0 * m.active_waitlist_per_program
        / NULLIF(n.national_program_burden, 0), 2
    ) AS program_burden_index,

    CASE
        WHEN m.geography_level <> 'national'
        AND m.active_waitlist_per_nephrologist IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY m.geography_level
            ORDER BY m.active_waitlist_per_nephrologist DESC
        )
    END AS workforce_burden_rank,

    CASE
        WHEN m.geography_level <> 'national'
        AND m.active_waitlist_per_program IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY m.geography_level
            ORDER BY m.active_waitlist_per_program DESC
        )
    END AS program_burden_rank

FROM capacity_metrics m
CROSS JOIN national_benchmark n;


/* =========================================================
   VIEW 08 | Integrated Provincial Capacity Indicators
   Source: SQL-09C08
   Period: 2024
   Note: National benchmark index = 100.
   ========================================================= */

CREATE OR REPLACE VIEW
vw_integrated_provincial_capacity_indicators AS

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
            'kidney_single', 'kidney_en_bloc'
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

-- 5. Aggregate healthcare infrastructure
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
CROSS JOIN benchmark b;


/* =========================================================
   VALIDATION 01 | Database View Inventory
   Expected: 27 total views.
   ========================================================= */

SHOW FULL TABLES
WHERE Table_type = 'VIEW';


/* =========================================================
   VALIDATION 02 | Analytical View Row Counts
   ========================================================= */

WITH view_counts AS (

    SELECT
        'vw_canadian_nephrology_workforce_trends' AS view_name,
        COUNT(*) AS actual_rows,
        5 AS expected_rows
    FROM vw_canadian_nephrology_workforce_trends

    UNION ALL

    SELECT 'vw_provincial_nephrologist_density', COUNT(*), 39
    FROM vw_provincial_nephrologist_density

    UNION ALL

    SELECT 'vw_pediatric_nephrology_workforce', COUNT(*), 5
    FROM vw_pediatric_nephrology_workforce

    UNION ALL

    SELECT
        'vw_kidney_transplant_program_distribution',
        COUNT(*), 14
    FROM vw_kidney_transplant_program_distribution

    UNION ALL

    SELECT
        'vw_dialysis_infrastructure_distribution',
        COUNT(*), 14
    FROM vw_dialysis_infrastructure_distribution

    UNION ALL

    SELECT 'vw_transplant_activity_per_program', COUNT(*), 8
    FROM vw_transplant_activity_per_program

    UNION ALL

    SELECT
        'vw_waitlist_burden_relative_to_workforce',
        COUNT(*), 8
    FROM vw_waitlist_burden_relative_to_workforce

    UNION ALL

    SELECT
        'vw_integrated_provincial_capacity_indicators',
        COUNT(*), 8
    FROM vw_integrated_provincial_capacity_indicators
)

SELECT
    *,
    CASE
        WHEN actual_rows = expected_rows THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM view_counts;


/* =========================================================
   VALIDATION 03 | National Workforce Reconciliation
   Preserve unavailable 2025 workforce as NULL.
   ========================================================= */

WITH expected_workforce AS (
    SELECT
        2021 AS reporting_year,
        697 AS expected_nephrologists,
        57 AS expected_pediatric_nephrologists

    UNION ALL SELECT 2022, 729, 61
    UNION ALL SELECT 2023, 752, 61
    UNION ALL SELECT 2024, 766, 64
    UNION ALL SELECT 2025, NULL, NULL
)

SELECT
    e.reporting_year,
    w.nephrologists,
    e.expected_nephrologists,
    w.pediatric_nephrologists,
    e.expected_pediatric_nephrologists,
    w.total_nephrology_workforce,
    w.workforce_per_million,

    CASE
        WHEN w.reporting_year IS NOT NULL
        AND w.population > 0
        AND (
            w.nephrologists
            <=> e.expected_nephrologists
        )
        AND (
            w.pediatric_nephrologists
            <=> e.expected_pediatric_nephrologists
        )
        AND (
            w.total_nephrology_workforce <=>
            (
                e.expected_nephrologists
                + e.expected_pediatric_nephrologists
            )
        )
        AND (
            w.workforce_per_million <=>
            ROUND(
                1000000.0 * (
                    e.expected_nephrologists
                    + e.expected_pediatric_nephrologists
                ) / NULLIF(w.population, 0), 2
            )
        )
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM expected_workforce e
LEFT JOIN vw_canadian_nephrology_workforce_trends w
    ON e.reporting_year = w.reporting_year

ORDER BY e.reporting_year;


/* =========================================================
   VALIDATION 04 | Provincial Workforce Integrity
   ========================================================= */

SELECT
    COUNT(*) AS provincial_rows,

    SUM(CASE
        WHEN population IS NULL OR population <= 0
        THEN 1 ELSE 0
    END) AS invalid_population_rows,

    SUM(CASE
        WHEN NOT (
            total_nephrology_workforce <=>
            (nephrologists + pediatric_nephrologists)
        )
        THEN 1 ELSE 0
    END) AS workforce_total_mismatches,

    SUM(CASE
        WHEN pediatric_nephrologists IS NULL
        THEN 1 ELSE 0
    END) AS unreported_pediatric_workforce_rows,

    SUM(CASE
        WHEN pediatric_nephrologists IS NULL
        AND (
            total_nephrology_workforce IS NOT NULL
            OR pediatric_nephrologists_per_million IS NOT NULL
            OR total_workforce_per_million IS NOT NULL
        )
        THEN 1 ELSE 0
    END) AS missing_value_handling_errors,

    CASE
        WHEN COUNT(*) = 39

        AND SUM(CASE
            WHEN population IS NULL OR population <= 0
            THEN 1 ELSE 0
        END) = 0

        AND SUM(CASE
            WHEN NOT (
                total_nephrology_workforce <=>
                (nephrologists + pediatric_nephrologists)
            )
            THEN 1 ELSE 0
        END) = 0

        AND SUM(CASE
            WHEN pediatric_nephrologists IS NULL
            AND (
                total_nephrology_workforce IS NOT NULL
                OR pediatric_nephrologists_per_million IS NOT NULL
                OR total_workforce_per_million IS NOT NULL
            )
            THEN 1 ELSE 0
        END) = 0

        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_provincial_nephrologist_density;


/* =========================================================
   VALIDATION 05 | Pediatric Workforce and Activity
   ========================================================= */

WITH expected_pediatric AS (
    SELECT
        2021 AS reporting_year,
        57 AS expected_workforce,
        75 AS expected_transplants,
        34 AS expected_living,
        32 AS expected_waitlist,
        23 AS expected_active

    UNION ALL SELECT 2022, 61, 68, 25, 22, 16
    UNION ALL SELECT 2023, 61, 75, 24, 13, 9
    UNION ALL SELECT 2024, 64, 51, 20, 26, 19
    UNION ALL SELECT 2025, NULL, 51, 12, 26, 21
)

SELECT
    e.reporting_year,
    p.pediatric_nephrologists,
    p.pediatric_transplants,
    p.living_transplants,
    p.deceased_transplants,
    p.pediatric_waitlist,
    p.active_pediatric_waitlist,

    CASE
        WHEN p.reporting_year IS NOT NULL
        AND (
            p.pediatric_nephrologists <=> e.expected_workforce
        )
        AND p.pediatric_transplants = e.expected_transplants
        AND p.living_transplants = e.expected_living
        AND p.pediatric_waitlist = e.expected_waitlist
        AND p.active_pediatric_waitlist = e.expected_active
        AND p.pediatric_transplants =
            p.living_transplants + p.deceased_transplants

        AND (
            p.pediatric_nephrologists IS NOT NULL
            OR (
                p.transplants_per_pediatric_nephrologist IS NULL
                AND
                p.active_waitlist_per_pediatric_nephrologist IS NULL
                AND
                p.pediatric_nephrologists_per_million_total_pop IS NULL
            )
        )
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM expected_pediatric e
LEFT JOIN vw_pediatric_nephrology_workforce p
    ON e.reporting_year = p.reporting_year

ORDER BY e.reporting_year;


/* =========================================================
   VALIDATION 06 | National Infrastructure Control Totals
   ========================================================= */

WITH control_totals AS (

    SELECT
        'Kidney transplant programs' AS indicator,
        SUM(transplant_programs) AS actual_value,
        26 AS expected_value
    FROM vw_kidney_transplant_program_distribution
    WHERE geography_level = 'national'

    UNION ALL

    SELECT 'Full-care dialysis programs',
        SUM(full_care_programs), 105
    FROM vw_dialysis_infrastructure_distribution
    WHERE geography_level = 'national'

    UNION ALL

    SELECT 'Community dialysis centres',
        SUM(community_centres), 225
    FROM vw_dialysis_infrastructure_distribution
    WHERE geography_level = 'national'

    UNION ALL

    SELECT 'Independent dialysis facilities',
        SUM(independent_facilities), 10
    FROM vw_dialysis_infrastructure_distribution
    WHERE geography_level = 'national'

    UNION ALL

    SELECT 'Total dialysis facilities',
        SUM(total_dialysis_facilities), 340
    FROM vw_dialysis_infrastructure_distribution
    WHERE geography_level = 'national'

    UNION ALL

    SELECT 'Reported subnational transplant programs',
        SUM(transplant_programs), 26
    FROM vw_kidney_transplant_program_distribution
    WHERE geography_level <> 'national'

    UNION ALL

    SELECT 'Unreported transplant program geographies',
        COUNT(*), 6
    FROM vw_kidney_transplant_program_distribution
    WHERE transplant_programs IS NULL

    UNION ALL

    SELECT 'Unreported dialysis infrastructure geographies',
        COUNT(*), 2
    FROM vw_dialysis_infrastructure_distribution
    WHERE reporting_status = 'Not reported'
)

SELECT
    *,
    CASE
        WHEN actual_value = expected_value THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM control_totals;


/* =========================================================
   VALIDATION 07 | Infrastructure Missing-Value Handling
   ========================================================= */

SELECT
    'Transplant programs' AS indicator,
    COUNT(*) AS geographic_rows,

    SUM(CASE
        WHEN transplant_programs IS NULL
        THEN 1 ELSE 0
    END) AS unreported_rows,

    SUM(CASE
        WHEN transplant_programs IS NULL
        AND (
            programs_per_million IS NOT NULL
            OR population_per_program IS NOT NULL
            OR reporting_status <> 'Not reported'
        )
        THEN 1 ELSE 0
    END) AS missing_value_errors,

    CASE
        WHEN COUNT(*) = 14
        AND SUM(CASE
            WHEN transplant_programs IS NULL
            AND (
                programs_per_million IS NOT NULL
                OR population_per_program IS NOT NULL
                OR reporting_status <> 'Not reported'
            )
            THEN 1 ELSE 0
        END) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_kidney_transplant_program_distribution

UNION ALL

SELECT
    'Dialysis facilities',
    COUNT(*),

    SUM(CASE
        WHEN total_dialysis_facilities IS NULL
        THEN 1 ELSE 0
    END),

    SUM(CASE
        WHEN total_dialysis_facilities IS NULL
        AND (
            facilities_per_million IS NOT NULL
            OR population_per_facility IS NOT NULL
        )
        THEN 1 ELSE 0
    END),

    CASE
        WHEN COUNT(*) = 14
        AND SUM(CASE
            WHEN total_dialysis_facilities IS NULL
            AND (
                facilities_per_million IS NOT NULL
                OR population_per_facility IS NOT NULL
            )
            THEN 1 ELSE 0
        END) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END

FROM vw_dialysis_infrastructure_distribution;


/* =========================================================
   VALIDATION 08 | Integrated National Control Totals
   ========================================================= */

SELECT
    reporting_year,
    population,
    total_waitlist,
    active_waitlist,
    total_transplants,
    living_transplants,
    deceased_transplants,
    dnc_transplants,
    dcc_transplants,
    nephrologists,
    pediatric_nephrologists,
    transplant_programs,
    dialysis_facilities,

    CASE
        WHEN population = 41262329
        AND total_waitlist = 2834
        AND active_waitlist = 1811
        AND total_transplants = 1861
        AND living_transplants = 491
        AND deceased_transplants = 1370
        AND dnc_transplants = 849
        AND dcc_transplants = 521
        AND nephrologists = 766
        AND pediatric_nephrologists = 64
        AND transplant_programs = 26
        AND dialysis_facilities = 340
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_integrated_provincial_capacity_indicators

WHERE geography_level = 'national';


/* =========================================================
   VALIDATION 09 | Cross-View Capacity Reconciliation
   ========================================================= */

SELECT
    i.geography_name,
    i.geography_level,
    i.total_transplants,
    i.active_waitlist,
    i.nephrologists,
    i.transplant_programs,
    i.dialysis_facilities,
    i.transplants_per_program,
    i.active_waitlist_per_nephrologist,
    i.active_waitlist_per_program,

    CASE
        WHEN a.geography_name IS NOT NULL
        AND w.geography_name IS NOT NULL
        AND d.geography_name IS NOT NULL
        AND p.geography_name IS NOT NULL

        AND i.population = a.population
        AND i.population = w.population
        AND i.population = d.population
        AND i.population = p.population

        AND i.total_transplants = a.total_transplants
        AND i.living_transplants = a.living_transplants
        AND i.deceased_transplants = a.deceased_transplants
        AND i.dnc_transplants = a.dnc_transplants
        AND i.dcc_transplants = a.dcc_transplants

        AND i.active_waitlist = w.active_waitlist
        AND i.nephrologists = w.nephrologists
        AND i.transplant_programs = a.transplant_programs
        AND i.transplant_programs = w.transplant_programs
        AND i.transplant_programs = p.transplant_programs
        AND i.dialysis_facilities = d.total_dialysis_facilities

        AND i.transplants_per_program = a.transplants_per_program
        AND i.active_waitlist_per_nephrologist =
            w.active_waitlist_per_nephrologist
        AND i.active_waitlist_per_program =
            w.active_waitlist_per_program

        AND i.program_activity_index = a.national_activity_index
        AND i.workforce_burden_index = w.workforce_burden_index
        AND i.program_burden_index = w.program_burden_index

        THEN 'PASS'
        ELSE 'FAIL'
    END AS reconciliation_status

FROM vw_integrated_provincial_capacity_indicators i

LEFT JOIN vw_transplant_activity_per_program a
    ON i.geography_name = a.geography_name
    AND i.geography_level = a.geography_level

LEFT JOIN vw_waitlist_burden_relative_to_workforce w
    ON i.geography_name = w.geography_name
    AND i.geography_level = w.geography_level

LEFT JOIN vw_dialysis_infrastructure_distribution d
    ON i.geography_name = d.geography_name
    AND i.geography_level = d.geography_level

LEFT JOIN vw_kidney_transplant_program_distribution p
    ON i.geography_name = p.geography_name
    AND i.geography_level = p.geography_level

ORDER BY
    CASE
        WHEN i.geography_level = 'national' THEN 0
        ELSE 1
    END,
    i.geography_name;


/* =========================================================
   VALIDATION 10 | National Benchmark Index Integrity
   Expected: All eight national indices = 100.
   ========================================================= */

SELECT
    geography_name,
    demand_index,
    supply_index,
    workforce_index,
    program_density_index,
    dialysis_infrastructure_index,
    program_activity_index,
    workforce_burden_index,
    program_burden_index,

    CASE
        WHEN demand_index = 100
        AND supply_index = 100
        AND workforce_index = 100
        AND program_density_index = 100
        AND dialysis_infrastructure_index = 100
        AND program_activity_index = 100
        AND workforce_burden_index = 100
        AND program_burden_index = 100
        AND demand_supply_profile = 'National benchmark'
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_integrated_provincial_capacity_indicators

WHERE geography_level = 'national';


/* =========================================================
   VALIDATION 11 | Integrated Geographic Integrity
   ========================================================= */

SELECT
    COUNT(*) AS integrated_rows,

    SUM(CASE
        WHEN geography_level = 'national'
        THEN 1 ELSE 0
    END) AS national_rows,

    SUM(CASE
        WHEN geography_level = 'province'
        THEN 1 ELSE 0
    END) AS provincial_rows,

    SUM(CASE
        WHEN population IS NULL OR population <= 0
        THEN 1 ELSE 0
    END) AS invalid_population_rows,

    SUM(CASE
        WHEN total_waitlist IS NULL
        OR active_waitlist IS NULL
        OR active_waitlist > total_waitlist
        THEN 1 ELSE 0
    END) AS waitlist_mismatches,

    SUM(CASE
        WHEN total_transplants IS NULL
        OR NOT (
            total_transplants <=>
            (living_transplants + deceased_transplants)
        )
        OR NOT (
            deceased_transplants <=>
            (dnc_transplants + dcc_transplants)
        )
        THEN 1 ELSE 0
    END) AS transplant_mismatches,

    CASE
        WHEN COUNT(*) = 8

        AND SUM(CASE
            WHEN geography_level = 'national'
            THEN 1 ELSE 0
        END) = 1

        AND SUM(CASE
            WHEN geography_level = 'province'
            THEN 1 ELSE 0
        END) = 7

        AND SUM(CASE
            WHEN population IS NULL OR population <= 0
            THEN 1 ELSE 0
        END) = 0

        AND SUM(CASE
            WHEN total_waitlist IS NULL
            OR active_waitlist IS NULL
            OR active_waitlist > total_waitlist
            THEN 1 ELSE 0
        END) = 0

        AND SUM(CASE
            WHEN total_transplants IS NULL
            OR NOT (
                total_transplants <=>
                (living_transplants + deceased_transplants)
            )
            OR NOT (
                deceased_transplants <=>
                (dnc_transplants + dcc_transplants)
            )
            THEN 1 ELSE 0
        END) = 0

        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_integrated_provincial_capacity_indicators;


/* =========================================================
   VALIDATION 12 | Final Database View Count
   ========================================================= */

SELECT
    COUNT(*) AS total_database_views,
    27 AS expected_database_views,

    CASE
        WHEN COUNT(*) = 27 THEN 'PASS'
        ELSE 'REVIEW'
    END AS validation_status

FROM information_schema.views
WHERE table_schema = 'kidney_transplant_analytics';


/* =========================================================
   END OF SQL-09F03
   ========================================================= */
