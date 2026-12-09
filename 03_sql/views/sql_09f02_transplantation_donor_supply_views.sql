
/* =========================================================
   SQL-09F02 | Transplantation and Donor Supply Views
   Purpose: Create reusable analytical views for Power BI.
   Period: 2021-2025
   Sources: SQL-09B01 through SQL-09B10
   Scope: National and subnational transplantation activity.
   ========================================================= */

USE kidney_transplant_analytics;


/* =========================================================
   VIEW 01 | Comparative Kidney Transplant Trends
   Source: SQL-09B01
   ========================================================= */

CREATE OR REPLACE VIEW vw_comparative_transplant_trends AS

-- 1. Aggregate annual kidney transplants
WITH annual_transplants AS (
    SELECT
        g.country_code,
        p.reporting_year,
        SUM(f.transplant_count) AS total_transplants
    FROM fact_transplant f
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_age_group a ON f.age_group_id = a.age_group_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id IN ('CAN_01', 'USA_01')
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY g.country_code, p.reporting_year
),

-- 2. Retrieve national population estimates
annual_population AS (
    SELECT
        g.country_code,
        p.reporting_year,
        SUM(f.population_count) AS population
    FROM fact_population f
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id IN ('CAN_12', 'USA_06')
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY g.country_code, p.reporting_year
),

-- 3. Calculate population-adjusted activity
annual_metrics AS (
    SELECT
        t.*,
        p.population,
        1000000.0 * t.total_transplants
            / NULLIF(p.population, 0)
            AS transplants_per_million
    FROM annual_transplants t
    JOIN annual_population p
        ON t.country_code = p.country_code
        AND t.reporting_year = p.reporting_year
),

-- 4. Establish historical comparisons
annual_comparison AS (
    SELECT
        *,
        LAG(total_transplants) OVER (
            PARTITION BY country_code
            ORDER BY reporting_year
        ) AS previous_year_transplants,

        FIRST_VALUE(total_transplants) OVER (
            PARTITION BY country_code
            ORDER BY reporting_year
        ) AS baseline_transplants,

        FIRST_VALUE(transplants_per_million) OVER (
            PARTITION BY country_code
            ORDER BY reporting_year
        ) AS baseline_transplant_rate
    FROM annual_metrics
)

-- 5. Present transplantation indicators
SELECT
    country_code,
    reporting_year,
    total_transplants,
    population,

    ROUND(transplants_per_million, 2)
        AS transplants_per_million,

    total_transplants - previous_year_transplants
        AS annual_transplant_change,

    ROUND(
        100.0 * (total_transplants - previous_year_transplants)
        / NULLIF(previous_year_transplants, 0), 2
    ) AS yoy_transplant_growth_pct,

    ROUND(
        100.0 * (total_transplants - baseline_transplants)
        / NULLIF(baseline_transplants, 0), 2
    ) AS transplant_growth_since_2021_pct,

    ROUND(
        100.0 * (transplants_per_million - baseline_transplant_rate)
        / NULLIF(baseline_transplant_rate, 0), 2
    ) AS rate_growth_since_2021_pct

FROM annual_comparison;


/* =========================================================
   VIEW 02 | Comparative Donor Type Analysis
   Source: SQL-09B02
   ========================================================= */

CREATE OR REPLACE VIEW vw_comparative_donor_types AS

-- 1. Aggregate transplants by donor type
WITH donor_transplants AS (
    SELECT
        g.country_code,
        p.reporting_year,
        dt.donor_type_code AS donor_type,
        SUM(f.transplant_count) AS total_transplants
    FROM fact_transplant f
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_age_group a ON f.age_group_id = a.age_group_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_donor_type dt
        ON ds.donor_type_id = dt.donor_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id IN ('CAN_01', 'USA_01')
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY
        g.country_code,
        p.reporting_year,
        dt.donor_type_code
),

-- 2. Calculate donor-type totals and rates
donor_metrics AS (
    SELECT
        t.*,
        p.population,

        SUM(t.total_transplants) OVER (
            PARTITION BY t.country_code, t.reporting_year
        ) AS annual_transplant_total,

        1000000.0 * t.total_transplants
            / NULLIF(p.population, 0)
            AS transplants_per_million

    FROM donor_transplants t
    JOIN vw_comparative_transplant_trends p
        ON t.country_code = p.country_code
        AND t.reporting_year = p.reporting_year
),

-- 3. Establish historical comparisons
donor_comparison AS (
    SELECT
        *,
        LAG(total_transplants) OVER (
            PARTITION BY country_code, donor_type
            ORDER BY reporting_year
        ) AS previous_year_transplants,

        FIRST_VALUE(total_transplants) OVER (
            PARTITION BY country_code, donor_type
            ORDER BY reporting_year
        ) AS baseline_transplants,

        FIRST_VALUE(transplants_per_million) OVER (
            PARTITION BY country_code, donor_type
            ORDER BY reporting_year
        ) AS baseline_transplant_rate
    FROM donor_metrics
)

-- 4. Present donor-type indicators
SELECT
    country_code,
    reporting_year,
    donor_type,
    total_transplants,
    annual_transplant_total,

    ROUND(
        100.0 * total_transplants
        / NULLIF(annual_transplant_total, 0), 2
    ) AS donor_type_share_pct,

    ROUND(transplants_per_million, 2)
        AS transplants_per_million,

    total_transplants - previous_year_transplants
        AS annual_transplant_change,

    ROUND(
        100.0 * (total_transplants - previous_year_transplants)
        / NULLIF(previous_year_transplants, 0), 2
    ) AS yoy_growth_pct,

    ROUND(
        100.0 * (total_transplants - baseline_transplants)
        / NULLIF(baseline_transplants, 0), 2
    ) AS growth_since_2021_pct,

    ROUND(
        100.0 * (transplants_per_million - baseline_transplant_rate)
        / NULLIF(baseline_transplant_rate, 0), 2
    ) AS rate_growth_since_2021_pct

FROM donor_comparison;


/* =========================================================
   VIEW 03 | DNC versus DCC Transplantation
   Source: SQL-09B03
   ========================================================= */

CREATE OR REPLACE VIEW vw_deceased_donor_pathways AS

-- 1. Aggregate deceased donor transplantation
WITH deceased_transplants AS (
    SELECT
        g.country_code,
        p.reporting_year,
        ds.subtype_code AS donor_subtype,
        SUM(f.transplant_count) AS total_transplants
    FROM fact_transplant f
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_age_group a ON f.age_group_id = a.age_group_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_donor_type dt
        ON ds.donor_type_id = dt.donor_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id IN ('CAN_01', 'USA_01')
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND dt.donor_type_code = 'deceased'
        AND ds.subtype_code IN ('DNC', 'DCC')
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY
        g.country_code,
        p.reporting_year,
        ds.subtype_code
),

-- 2. Calculate subtype totals and rates
subtype_metrics AS (
    SELECT
        t.*,
        p.population,

        SUM(t.total_transplants) OVER (
            PARTITION BY t.country_code, t.reporting_year
        ) AS deceased_transplant_total,

        1000000.0 * t.total_transplants
            / NULLIF(p.population, 0)
            AS transplants_per_million

    FROM deceased_transplants t
    JOIN vw_comparative_transplant_trends p
        ON t.country_code = p.country_code
        AND t.reporting_year = p.reporting_year
),

-- 3. Establish historical comparisons
subtype_comparison AS (
    SELECT
        *,
        LAG(total_transplants) OVER (
            PARTITION BY country_code, donor_subtype
            ORDER BY reporting_year
        ) AS previous_year_transplants,

        FIRST_VALUE(total_transplants) OVER (
            PARTITION BY country_code, donor_subtype
            ORDER BY reporting_year
        ) AS baseline_transplants,

        FIRST_VALUE(transplants_per_million) OVER (
            PARTITION BY country_code, donor_subtype
            ORDER BY reporting_year
        ) AS baseline_transplant_rate
    FROM subtype_metrics
)

-- 4. Present deceased donor pathway indicators
SELECT
    country_code,
    reporting_year,
    donor_subtype,
    total_transplants,
    deceased_transplant_total,

    ROUND(
        100.0 * total_transplants
        / NULLIF(deceased_transplant_total, 0), 2
    ) AS deceased_subtype_share_pct,

    ROUND(transplants_per_million, 2)
        AS transplants_per_million,

    total_transplants - previous_year_transplants
        AS annual_transplant_change,

    ROUND(
        100.0 * (total_transplants - previous_year_transplants)
        / NULLIF(previous_year_transplants, 0), 2
    ) AS yoy_growth_pct,

    ROUND(
        100.0 * (total_transplants - baseline_transplants)
        / NULLIF(baseline_transplants, 0), 2
    ) AS growth_since_2021_pct,

    ROUND(
        100.0 * (transplants_per_million - baseline_transplant_rate)
        / NULLIF(baseline_transplant_rate, 0), 2
    ) AS rate_growth_since_2021_pct

FROM subtype_comparison;


/* =========================================================
   VIEW 04 | Canadian Deceased Donor Trends
   Source: SQL-09B04
   Scope: All-organ deceased donors.
   ========================================================= */

CREATE OR REPLACE VIEW vw_canadian_deceased_donors AS

-- 1. Aggregate deceased donors by subtype
WITH annual_donors AS (
    SELECT
        p.reporting_year,
        ds.subtype_code AS donor_subtype,
        SUM(f.donor_count) AS total_donors
    FROM fact_deceased_donor f
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id = 'CAN_08'
        AND g.geography_level = 'national'
        AND ds.subtype_code IN ('DNC', 'DCC')
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY p.reporting_year, ds.subtype_code
),

-- 2. Calculate annual donor totals and rates
donor_metrics AS (
    SELECT
        d.*,
        p.population,

        SUM(d.total_donors) OVER (
            PARTITION BY d.reporting_year
        ) AS annual_deceased_donors,

        1000000.0 * d.total_donors
            / NULLIF(p.population, 0)
            AS donors_per_million

    FROM annual_donors d
    JOIN vw_comparative_transplant_trends p
        ON d.reporting_year = p.reporting_year
        AND p.country_code = 'CAN'
),

-- 3. Establish historical comparisons
donor_comparison AS (
    SELECT
        *,
        LAG(total_donors) OVER (
            PARTITION BY donor_subtype
            ORDER BY reporting_year
        ) AS previous_year_donors,

        FIRST_VALUE(total_donors) OVER (
            PARTITION BY donor_subtype
            ORDER BY reporting_year
        ) AS baseline_donors,

        FIRST_VALUE(donors_per_million) OVER (
            PARTITION BY donor_subtype
            ORDER BY reporting_year
        ) AS baseline_donor_rate
    FROM donor_metrics
)

-- 4. Present donor availability indicators
SELECT
    reporting_year,
    donor_subtype,
    total_donors,
    annual_deceased_donors,

    ROUND(
        100.0 * total_donors
        / NULLIF(annual_deceased_donors, 0), 2
    ) AS donor_subtype_share_pct,

    ROUND(donors_per_million, 2)
        AS donors_per_million,

    total_donors - previous_year_donors
        AS annual_donor_change,

    ROUND(
        100.0 * (total_donors - previous_year_donors)
        / NULLIF(previous_year_donors, 0), 2
    ) AS yoy_growth_pct,

    ROUND(
        100.0 * (total_donors - baseline_donors)
        / NULLIF(baseline_donors, 0), 2
    ) AS growth_since_2021_pct,

    ROUND(
        100.0 * (donors_per_million - baseline_donor_rate)
        / NULLIF(baseline_donor_rate, 0), 2
    ) AS rate_growth_since_2021_pct

FROM donor_comparison;


/* =========================================================
   VIEW 05 | Canadian MAID Contribution
   Source: SQL-09B05
   Scope: All-organ donation and transplantation.
   ========================================================= */

CREATE OR REPLACE VIEW vw_canadian_maid_contribution AS

-- 1. Aggregate MAID-associated activity
WITH annual_maid AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN m.metric_code = 'maid_donors'
            THEN f.reported_count
        END) AS maid_donors,

        SUM(CASE
            WHEN m.metric_code = 'maid_transplants'
            THEN f.reported_count
        END) AS maid_transplants

    FROM fact_maid_activity f
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_metric m ON f.metric_id = m.metric_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id = 'CAN_10'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY p.reporting_year
),

-- 2. Retrieve deceased donor totals
annual_deceased AS (
    SELECT
        reporting_year,

        SUM(CASE
            WHEN donor_subtype = 'DCC'
            THEN total_donors
        END) AS dcc_donors,

        SUM(CASE
            WHEN donor_subtype = 'DNC'
            THEN total_donors
        END) AS dnc_donors,

        SUM(total_donors) AS total_deceased_donors

    FROM vw_canadian_deceased_donors
    GROUP BY reporting_year
),

-- 3. Combine donation indicators
annual_metrics AS (
    SELECT
        m.reporting_year,
        m.maid_donors,
        m.maid_transplants,
        d.dcc_donors,
        d.dnc_donors,
        d.total_deceased_donors,

        CAST(d.dcc_donors AS SIGNED)
        - CAST(m.maid_donors AS SIGNED)
            AS non_maid_dcc_donors

    FROM annual_maid m
    JOIN annual_deceased d
        ON m.reporting_year = d.reporting_year
),

-- 4. Establish baseline comparisons
annual_comparison AS (
    SELECT
        *,
        FIRST_VALUE(maid_donors) OVER (
            ORDER BY reporting_year
        ) AS baseline_maid_donors,

        FIRST_VALUE(non_maid_dcc_donors) OVER (
            ORDER BY reporting_year
        ) AS baseline_non_maid_dcc_donors
    FROM annual_metrics
)

-- 5. Present MAID contribution indicators
SELECT
    reporting_year,
    maid_donors,
    maid_transplants,
    dcc_donors,
    dnc_donors,
    total_deceased_donors,
    non_maid_dcc_donors,

    ROUND(
        100.0 * maid_donors
        / NULLIF(dcc_donors, 0), 2
    ) AS maid_share_of_dcc_pct,

    ROUND(
        100.0 * maid_donors
        / NULLIF(total_deceased_donors, 0), 2
    ) AS maid_share_of_deceased_pct,

    ROUND(
        100.0 * (maid_donors - baseline_maid_donors)
        / NULLIF(baseline_maid_donors, 0), 2
    ) AS maid_donor_growth_since_2021_pct,

    ROUND(
        100.0 * (non_maid_dcc_donors
            - baseline_non_maid_dcc_donors)
        / NULLIF(baseline_non_maid_dcc_donors, 0), 2
    ) AS non_maid_dcc_growth_since_2021_pct

FROM annual_comparison;


/* =========================================================
   VIEW 06 | Organ Retrieval and Utilization
   Source: SQL-09B06
   Note: Local retrieval difference is not a discard count.
   ========================================================= */

CREATE OR REPLACE VIEW vw_organ_retrieval_utilization AS

-- 1. Aggregate organ disposition counts
WITH annual_disposition AS (
    SELECT
        p.reporting_year,

        SUM(CASE
            WHEN d.disposition_code = 'locally_retrieved'
            THEN f.organ_count
        END) AS locally_retrieved,

        SUM(CASE
            WHEN d.disposition_code =
                'transplanted_from_locally_retrieved'
            THEN f.organ_count
        END) AS transplanted_from_local_retrieval,

        SUM(CASE
            WHEN d.disposition_code =
                'imported_other_provinces'
            THEN f.organ_count
        END) AS interprovincial_imports,

        SUM(CASE
            WHEN d.disposition_code = 'imported_united_states'
            THEN f.organ_count
        END) AS us_imports,

        SUM(CASE
            WHEN d.disposition_code =
                'exported_other_provinces'
            THEN f.organ_count
        END) AS interprovincial_exports,

        SUM(CASE
            WHEN d.disposition_code = 'exported_united_states'
            THEN f.organ_count
        END) AS us_exports

    FROM fact_organ_disposition f
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_disposition d
        ON f.disposition_id = d.disposition_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id = 'CAN_07'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY p.reporting_year
),

-- 2. Calculate local transplantation indicators
annual_metrics AS (
    SELECT
        *,
        CAST(locally_retrieved AS SIGNED)
        - CAST(transplanted_from_local_retrieval AS SIGNED)
            AS local_retrieval_difference,

        100.0 * transplanted_from_local_retrieval
            / NULLIF(locally_retrieved, 0)
            AS local_transplantation_pct,

        100.0 * interprovincial_exports
            / NULLIF(locally_retrieved, 0)
            AS interprovincial_export_pct

    FROM annual_disposition
),

-- 3. Establish baseline comparisons
annual_comparison AS (
    SELECT
        *,
        FIRST_VALUE(locally_retrieved) OVER (
            ORDER BY reporting_year
        ) AS baseline_retrieved,

        FIRST_VALUE(transplanted_from_local_retrieval) OVER (
            ORDER BY reporting_year
        ) AS baseline_local_transplants
    FROM annual_metrics
)

-- 4. Present retrieval and organ sharing indicators
SELECT
    reporting_year,
    locally_retrieved,
    transplanted_from_local_retrieval,
    local_retrieval_difference,

    ROUND(local_transplantation_pct, 2)
        AS local_transplantation_pct,

    interprovincial_imports,
    interprovincial_exports,
    us_imports,
    us_exports,

    ROUND(interprovincial_export_pct, 2)
        AS interprovincial_export_pct,

    ROUND(
        100.0 * (locally_retrieved - baseline_retrieved)
        / NULLIF(baseline_retrieved, 0), 2
    ) AS retrieval_growth_since_2021_pct,

    ROUND(
        100.0 * (transplanted_from_local_retrieval
            - baseline_local_transplants)
        / NULLIF(baseline_local_transplants, 0), 2
    ) AS local_transplant_growth_since_2021_pct

FROM annual_comparison;


/* =========================================================
   VIEW 07 | Geographic Transplant Performance
   Source: SQL-09B07
   ========================================================= */

CREATE OR REPLACE VIEW vw_geographic_transplant_performance AS

-- 1. Aggregate regional transplantation activity
WITH geographic_transplants AS (
    SELECT
        g.country_code,
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year,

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
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_age_group a ON f.age_group_id = a.age_group_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_donor_type dt
        ON ds.donor_type_id = dt.donor_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id IN ('CAN_01', 'USA_01')
        AND g.geography_level IN ('province', 'state', 'district')
        AND a.age_granularity = 'broad'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY
        g.country_code,
        g.geography_id,
        g.geography_name,
        g.geography_level,
        p.reporting_year
),

-- 2. Retrieve regional population estimates
geographic_population AS (
    SELECT
        g.geography_id,
        p.reporting_year,
        SUM(f.population_count) AS population
    FROM fact_population f
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id IN ('CAN_12', 'USA_06')
        AND g.geography_level IN ('province', 'state', 'district')
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY g.geography_id, p.reporting_year
),

-- 3. Calculate regional transplantation indicators
geographic_metrics AS (
    SELECT
        t.*,
        p.population,

        ROUND(
            1000000.0 * t.total_transplants
            / NULLIF(p.population, 0), 2
        ) AS transplants_per_million,

        ROUND(
            1000000.0 * t.living_transplants
            / NULLIF(p.population, 0), 2
        ) AS living_transplants_per_million,

        ROUND(
            1000000.0 * t.deceased_transplants
            / NULLIF(p.population, 0), 2
        ) AS deceased_transplants_per_million,

        ROUND(
            100.0 * t.living_transplants
            / NULLIF(t.total_transplants, 0), 2
        ) AS living_share_pct,

        ROUND(
            100.0 * t.dcc_transplants
            / NULLIF(t.deceased_transplants, 0), 2
        ) AS dcc_share_of_deceased_pct

    FROM geographic_transplants t
    LEFT JOIN geographic_population p
        ON t.geography_id = p.geography_id
        AND t.reporting_year = p.reporting_year
)

-- 4. Rank regional transplantation activity
SELECT
    country_code,
    reporting_year,
    geography_name,
    geography_level,
    population,
    total_transplants,
    living_transplants,
    deceased_transplants,
    dnc_transplants,
    dcc_transplants,
    transplants_per_million,
    living_transplants_per_million,
    deceased_transplants_per_million,
    living_share_pct,
    dcc_share_of_deceased_pct,

    DENSE_RANK() OVER (
        PARTITION BY country_code, reporting_year
        ORDER BY total_transplants DESC
    ) AS absolute_transplant_rank,

    CASE
        WHEN transplants_per_million IS NOT NULL
        THEN DENSE_RANK() OVER (
            PARTITION BY country_code, reporting_year
            ORDER BY transplants_per_million DESC
        )
    END AS transplant_rate_rank

FROM geographic_metrics;


/* =========================================================
   VIEW 08 | Age Group Transplantation
   Source: SQL-09B08
   ========================================================= */

CREATE OR REPLACE VIEW vw_age_group_transplantation AS

-- 1. Aggregate transplantation by recipient age
WITH age_transplants AS (
    SELECT
        g.country_code,
        p.reporting_year,
        a.age_group_code AS age_group,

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
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_age_group a ON f.age_group_id = a.age_group_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_donor_type dt
        ON ds.donor_type_id = dt.donor_type_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id IN ('CAN_01', 'USA_01')
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND a.age_group_code IN ('adult', 'pediatric')
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY
        g.country_code,
        p.reporting_year,
        a.age_group_code
),

-- 2. Establish annual and historical comparisons
age_comparison AS (
    SELECT
        *,
        SUM(total_transplants) OVER (
            PARTITION BY country_code, reporting_year
        ) AS annual_transplant_total,

        LAG(total_transplants) OVER (
            PARTITION BY country_code, age_group
            ORDER BY reporting_year
        ) AS previous_year_transplants,

        FIRST_VALUE(total_transplants) OVER (
            PARTITION BY country_code, age_group
            ORDER BY reporting_year
        ) AS baseline_transplants

    FROM age_transplants
)

-- 3. Present age-specific transplantation indicators
SELECT
    country_code,
    reporting_year,
    age_group,
    total_transplants,
    annual_transplant_total,
    living_transplants,
    deceased_transplants,
    dnc_transplants,
    dcc_transplants,

    ROUND(
        100.0 * total_transplants
        / NULLIF(annual_transplant_total, 0), 2
    ) AS age_group_share_pct,

    ROUND(
        100.0 * living_transplants
        / NULLIF(total_transplants, 0), 2
    ) AS living_share_pct,

    ROUND(
        100.0 * dcc_transplants
        / NULLIF(deceased_transplants, 0), 2
    ) AS dcc_share_of_deceased_pct,

    total_transplants - previous_year_transplants
        AS annual_transplant_change,

    ROUND(
        100.0 * (total_transplants - previous_year_transplants)
        / NULLIF(previous_year_transplants, 0), 2
    ) AS yoy_growth_pct,

    ROUND(
        100.0 * (total_transplants - baseline_transplants)
        / NULLIF(baseline_transplants, 0), 2
    ) AS growth_since_2021_pct

FROM age_comparison;


/* =========================================================
   VIEW 09 | Combined-Organ Transplantation
   Source: SQL-09B09
   ========================================================= */

CREATE OR REPLACE VIEW vw_combined_organ_transplantation AS

-- 1. Aggregate combined-organ transplantation
WITH combined_transplants AS (
    SELECT
        p.reporting_year,
        o.organ_type_code,
        o.organ_type_name,

        SUM(f.transplant_count) AS total_transplants,

        SUM(CASE
            WHEN ds.subtype_code = 'DNC'
            THEN f.transplant_count ELSE 0
        END) AS dnc_transplants,

        SUM(CASE
            WHEN ds.subtype_code = 'DCC'
            THEN f.transplant_count ELSE 0
        END) AS dcc_transplants

    FROM fact_transplant f
    JOIN dim_source s ON f.source_id = s.source_id
    JOIN dim_period p ON f.period_id = p.period_id
    JOIN dim_geography g ON f.geography_id = g.geography_id
    JOIN dim_organ_type o ON f.organ_type_id = o.organ_type_id
    JOIN dim_donor_subtype ds
        ON f.donor_subtype_id = ds.donor_subtype_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id
    WHERE s.dataset_id = 'CAN_02'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'
    GROUP BY
        p.reporting_year,
        o.organ_type_code,
        o.organ_type_name
),

-- 2. Establish annual and historical comparisons
combined_metrics AS (
    SELECT
        c.*,
        k.total_transplants AS kidney_only_transplants,

        SUM(c.total_transplants) OVER (
            PARTITION BY c.reporting_year
        ) AS annual_combined_total,

        LAG(c.total_transplants) OVER (
            PARTITION BY c.organ_type_code
            ORDER BY c.reporting_year
        ) AS previous_year_transplants,

        FIRST_VALUE(c.total_transplants) OVER (
            PARTITION BY c.organ_type_code
            ORDER BY c.reporting_year
        ) AS baseline_transplants

    FROM combined_transplants c
    JOIN vw_comparative_transplant_trends k
        ON c.reporting_year = k.reporting_year
        AND k.country_code = 'CAN'
)

-- 3. Present combined-organ indicators
SELECT
    reporting_year,
    organ_type_code,
    organ_type_name,
    total_transplants,
    dnc_transplants,
    dcc_transplants,
    annual_combined_total,
    kidney_only_transplants,

    ROUND(
        100.0 * total_transplants
        / NULLIF(annual_combined_total, 0), 2
    ) AS combined_organ_share_pct,

    ROUND(
        100.0 * annual_combined_total
        / NULLIF(kidney_only_transplants, 0), 2
    ) AS combined_to_kidney_only_pct,

    ROUND(
        100.0 * dcc_transplants
        / NULLIF(total_transplants, 0), 2
    ) AS dcc_share_pct,

    total_transplants - previous_year_transplants
        AS annual_transplant_change,

    ROUND(
        100.0 * (total_transplants - baseline_transplants)
        / NULLIF(baseline_transplants, 0), 2
    ) AS growth_since_2021_pct

FROM combined_metrics;


/* =========================================================
   VIEW 10 | Transplantation Gap Decomposition
   Source: SQL-09B10
   Note: Benchmark volumes are illustrative, not forecasts.
   ========================================================= */

CREATE OR REPLACE VIEW vw_transplantation_gap_decomposition AS

-- 1. Retrieve living donor transplant counts
WITH living_counts AS (
    SELECT
        country_code,
        reporting_year,
        total_transplants AS living_transplants
    FROM vw_comparative_donor_types
    WHERE donor_type = 'living'
),

-- 2. Retrieve deceased donor pathway counts
deceased_counts AS (
    SELECT
        country_code,
        reporting_year,

        SUM(CASE
            WHEN donor_subtype = 'DNC'
            THEN total_transplants ELSE 0
        END) AS dnc_transplants,

        SUM(CASE
            WHEN donor_subtype = 'DCC'
            THEN total_transplants ELSE 0
        END) AS dcc_transplants

    FROM vw_deceased_donor_pathways
    GROUP BY country_code, reporting_year
),

-- 3. Calculate unrounded transplantation rates
annual_rates AS (
    SELECT
        t.country_code,
        t.reporting_year,
        t.population,
        t.total_transplants,

        1000000.0 * t.total_transplants
            / NULLIF(t.population, 0) AS total_rate,

        1000000.0 * l.living_transplants
            / NULLIF(t.population, 0) AS living_rate,

        1000000.0 * d.dnc_transplants
            / NULLIF(t.population, 0) AS dnc_rate,

        1000000.0 * d.dcc_transplants
            / NULLIF(t.population, 0) AS dcc_rate

    FROM vw_comparative_transplant_trends t
    JOIN living_counts l
        ON t.country_code = l.country_code
        AND t.reporting_year = l.reporting_year
    JOIN deceased_counts d
        ON t.country_code = d.country_code
        AND t.reporting_year = d.reporting_year
),

-- 4. Calculate international rate gaps
annual_gap AS (
    SELECT
        c.reporting_year,
        c.population AS canadian_population,
        c.total_transplants AS canadian_transplants,
        c.total_rate AS canadian_rate,
        u.total_rate AS us_rate,

        u.total_rate - c.total_rate AS total_rate_gap,
        u.living_rate - c.living_rate AS living_rate_gap,
        u.dnc_rate - c.dnc_rate AS dnc_rate_gap,
        u.dcc_rate - c.dcc_rate AS dcc_rate_gap

    FROM annual_rates c
    JOIN annual_rates u
        ON c.reporting_year = u.reporting_year
    WHERE c.country_code = 'CAN'
        AND u.country_code = 'USA'
)

-- 5. Present pathway contributions and benchmark volumes
SELECT
    reporting_year,
    ROUND(canadian_rate, 2) AS canadian_rate,
    ROUND(us_rate, 2) AS us_rate,
    ROUND(total_rate_gap, 2) AS total_rate_gap,

    ROUND(living_rate_gap, 2) AS living_rate_gap,
    ROUND(dnc_rate_gap, 2) AS dnc_rate_gap,
    ROUND(dcc_rate_gap, 2) AS dcc_rate_gap,

    ROUND(
        100.0 * living_rate_gap
        / NULLIF(total_rate_gap, 0), 2
    ) AS living_gap_contribution_pct,

    ROUND(
        100.0 * dnc_rate_gap
        / NULLIF(total_rate_gap, 0), 2
    ) AS dnc_gap_contribution_pct,

    ROUND(
        100.0 * dcc_rate_gap
        / NULLIF(total_rate_gap, 0), 2
    ) AS dcc_gap_contribution_pct,

    ROUND(
        living_rate_gap * canadian_population
        / 1000000.0, 2
    ) AS benchmark_additional_living,

    ROUND(
        dnc_rate_gap * canadian_population
        / 1000000.0, 2
    ) AS benchmark_additional_dnc,

    ROUND(
        dcc_rate_gap * canadian_population
        / 1000000.0, 2
    ) AS benchmark_additional_dcc,

    ROUND(
        us_rate * canadian_population
        / 1000000.0, 2
    ) AS benchmark_canadian_transplants,

    ROUND(
        total_rate_gap * canadian_population
        / 1000000.0, 2
    ) AS benchmark_additional_transplants,

    ROUND(
        total_rate_gap
        - living_rate_gap
        - dnc_rate_gap
        - dcc_rate_gap, 6
    ) AS gap_reconciliation_difference

FROM annual_gap;


/* =========================================================
   VALIDATION 01 | Database View Inventory
   Expected: 19 total views.
   ========================================================= */

SHOW FULL TABLES
WHERE Table_type = 'VIEW';


/* =========================================================
   VALIDATION 02 | Analytical View Row Counts
   ========================================================= */

WITH view_counts AS (

    SELECT
        'vw_comparative_transplant_trends' AS view_name,
        COUNT(*) AS actual_rows,
        10 AS expected_rows
    FROM vw_comparative_transplant_trends

    UNION ALL

    SELECT 'vw_comparative_donor_types', COUNT(*), 20
    FROM vw_comparative_donor_types

    UNION ALL

    SELECT 'vw_deceased_donor_pathways', COUNT(*), 20
    FROM vw_deceased_donor_pathways

    UNION ALL

    SELECT 'vw_canadian_deceased_donors', COUNT(*), 10
    FROM vw_canadian_deceased_donors

    UNION ALL

    SELECT 'vw_canadian_maid_contribution', COUNT(*), 5
    FROM vw_canadian_maid_contribution

    UNION ALL

    SELECT 'vw_organ_retrieval_utilization', COUNT(*), 5
    FROM vw_organ_retrieval_utilization

    UNION ALL

    SELECT 'vw_geographic_transplant_performance', COUNT(*), 270
    FROM vw_geographic_transplant_performance

    UNION ALL

    SELECT 'vw_age_group_transplantation', COUNT(*), 20
    FROM vw_age_group_transplantation

    UNION ALL

    SELECT
        'vw_combined_organ_transplantation',
        COUNT(*),
        20
    FROM vw_combined_organ_transplantation

    UNION ALL

    SELECT 'vw_transplantation_gap_decomposition', COUNT(*), 5
    FROM vw_transplantation_gap_decomposition
)

SELECT
    *,
    CASE
        WHEN expected_rows IS NULL THEN 'REVIEW'
        WHEN actual_rows = expected_rows THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM view_counts;


/* =========================================================
   VALIDATION 03 | National Transplant Reconciliation
   Reconcile total, donor type, subtype and age views.
   ========================================================= */

WITH donor_totals AS (
    SELECT
        country_code,
        reporting_year,

        SUM(CASE
            WHEN donor_type = 'living'
            THEN total_transplants ELSE 0
        END) AS living_transplants,

        SUM(CASE
            WHEN donor_type = 'deceased'
            THEN total_transplants ELSE 0
        END) AS deceased_transplants

    FROM vw_comparative_donor_types
    GROUP BY country_code, reporting_year
),

subtype_totals AS (
    SELECT
        country_code,
        reporting_year,
        SUM(total_transplants) AS deceased_subtype_total
    FROM vw_deceased_donor_pathways
    GROUP BY country_code, reporting_year
),

age_totals AS (
    SELECT
        country_code,
        reporting_year,
        SUM(total_transplants) AS age_total
    FROM vw_age_group_transplantation
    GROUP BY country_code, reporting_year
)

SELECT
    t.country_code,
    t.reporting_year,
    t.total_transplants AS national_total,
    d.living_transplants,
    d.deceased_transplants,

    d.living_transplants + d.deceased_transplants
        AS donor_type_total,

    s.deceased_subtype_total,
    a.age_total,

    CASE
        WHEN t.total_transplants =
            d.living_transplants + d.deceased_transplants
        AND d.deceased_transplants = s.deceased_subtype_total
        AND t.total_transplants = a.age_total
        THEN 'PASS'
        ELSE 'FAIL'
    END AS reconciliation_status

FROM vw_comparative_transplant_trends t
LEFT JOIN donor_totals d
    ON t.country_code = d.country_code
    AND t.reporting_year = d.reporting_year
LEFT JOIN subtype_totals s
    ON t.country_code = s.country_code
    AND t.reporting_year = s.reporting_year
LEFT JOIN age_totals a
    ON t.country_code = a.country_code
    AND t.reporting_year = a.reporting_year

ORDER BY t.country_code, t.reporting_year;


/* =========================================================
   VALIDATION 04 | Five-Year Control Totals
   ========================================================= */

WITH control_totals AS (

    SELECT
        'Canadian kidney transplants' AS indicator,
        SUM(total_transplants) AS actual_value,
        9103 AS expected_value
    FROM vw_comparative_transplant_trends
    WHERE country_code = 'CAN'

    UNION ALL

    SELECT
        'US kidney transplants',
        SUM(total_transplants),
        132836
    FROM vw_comparative_transplant_trends
    WHERE country_code = 'USA'

    UNION ALL

    SELECT
        'Canadian deceased donors',
        SUM(total_donors),
        4291
    FROM vw_canadian_deceased_donors

    UNION ALL

    SELECT
        'Canadian combined-organ transplants',
        SUM(total_transplants),
        293
    FROM vw_combined_organ_transplantation

    UNION ALL

    SELECT
        'Canadian living donor transplants',
        SUM(total_transplants),
        2492
    FROM vw_comparative_donor_types
    WHERE country_code = 'CAN'
        AND donor_type = 'living'

    UNION ALL

    SELECT
        'US living donor transplants',
        SUM(total_transplants),
        31066
    FROM vw_comparative_donor_types
    WHERE country_code = 'USA'
        AND donor_type = 'living'

    UNION ALL

    SELECT
        'Locally retrieved kidneys',
        SUM(locally_retrieved),
        7162
    FROM vw_organ_retrieval_utilization

    UNION ALL

    SELECT
        'Transplants from local retrieval',
        SUM(transplanted_from_local_retrieval),
        6282
    FROM vw_organ_retrieval_utilization
)

SELECT
    *,
    CASE
        WHEN actual_value = expected_value THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM control_totals;


/* =========================================================
   VALIDATION 05 | Geographic Coverage and Reconciliation
   Note: US national and included regional coverage differ.
   ========================================================= */

WITH geographic_totals AS (
    SELECT
        country_code,
        reporting_year,
        COUNT(*) AS geographic_rows,
        SUM(total_transplants) AS geographic_total,

        SUM(CASE
            WHEN total_transplants <>
                living_transplants + deceased_transplants
            THEN 1 ELSE 0
        END) AS donor_type_mismatches,

        SUM(CASE
            WHEN deceased_transplants <>
                dnc_transplants + dcc_transplants
            THEN 1 ELSE 0
        END) AS subtype_mismatches,

        SUM(CASE
            WHEN population IS NULL OR population <= 0
            THEN 1 ELSE 0
        END) AS invalid_population_rows

    FROM vw_geographic_transplant_performance
    GROUP BY country_code, reporting_year
),

expected_coverage AS (
    SELECT 2021 AS reporting_year, 66 AS us_difference
    UNION ALL SELECT 2022, 53
    UNION ALL SELECT 2023, 70
    UNION ALL SELECT 2024, 93
    UNION ALL SELECT 2025, 48
)

SELECT
    t.country_code,
    t.reporting_year,
    g.geographic_rows,
    t.total_transplants AS national_total,
    g.geographic_total,

    t.total_transplants - g.geographic_total
        AS coverage_difference,

    CASE
        WHEN t.country_code = 'CAN' THEN 0
        ELSE e.us_difference
    END AS expected_difference,

    g.donor_type_mismatches,
    g.subtype_mismatches,
    g.invalid_population_rows,

    CASE
        WHEN g.donor_type_mismatches = 0
        AND g.subtype_mismatches = 0
        AND g.invalid_population_rows = 0
        AND (
            (
                t.country_code = 'CAN'
                AND g.geographic_rows = 7
                AND t.total_transplants = g.geographic_total
            )
            OR
            (
                t.country_code = 'USA'
                AND g.geographic_rows = 47
                AND t.total_transplants - g.geographic_total
                    = e.us_difference
            )
        )
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_comparative_transplant_trends t
LEFT JOIN geographic_totals g
    ON t.country_code = g.country_code
    AND t.reporting_year = g.reporting_year
LEFT JOIN expected_coverage e
    ON t.reporting_year = e.reporting_year

ORDER BY t.country_code, t.reporting_year;


/* =========================================================
   VALIDATION 06 | MAID and Organ Retrieval Integrity
   ========================================================= */

SELECT
    m.reporting_year,
    m.maid_donors,
    m.dcc_donors,
    m.non_maid_dcc_donors,
    m.dnc_donors,
    m.total_deceased_donors,
    r.locally_retrieved,
    r.transplanted_from_local_retrieval,
    r.local_retrieval_difference,

    CASE
        WHEN m.maid_donors BETWEEN 0 AND m.dcc_donors
        AND m.non_maid_dcc_donors + m.maid_donors = m.dcc_donors
        AND m.dcc_donors + m.dnc_donors = m.total_deceased_donors
        AND r.locally_retrieved =
            r.transplanted_from_local_retrieval
            + r.local_retrieval_difference
        AND r.local_retrieval_difference >= 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_canadian_maid_contribution m
LEFT JOIN vw_organ_retrieval_utilization r
    ON m.reporting_year = r.reporting_year

ORDER BY m.reporting_year;


/* =========================================================
   VALIDATION 07 | Combined-Organ Transplantation
   ========================================================= */

WITH combined_totals AS (
    SELECT
        reporting_year,
        SUM(total_transplants) AS calculated_combined_total,
        MAX(annual_combined_total) AS reported_combined_total,
        SUM(dnc_transplants) AS dnc_total,
        SUM(dcc_transplants) AS dcc_total,
        MAX(kidney_only_transplants) AS kidney_only_total
    FROM vw_combined_organ_transplantation
    GROUP BY reporting_year
),

expected_totals AS (
    SELECT 2021 AS reporting_year, 54 AS expected_combined_total
    UNION ALL SELECT 2022, 54
    UNION ALL SELECT 2023, 65
    UNION ALL SELECT 2024, 68
    UNION ALL SELECT 2025, 52
)

SELECT
    e.reporting_year,
    c.calculated_combined_total,
    c.reported_combined_total,
    e.expected_combined_total,
    c.dnc_total,
    c.dcc_total,
    c.kidney_only_total,

    CASE
        WHEN c.calculated_combined_total = c.reported_combined_total
        AND c.calculated_combined_total = e.expected_combined_total
        AND c.calculated_combined_total = c.dnc_total + c.dcc_total
        AND c.kidney_only_total = t.total_transplants
        THEN 'PASS'
        ELSE 'FAIL'
    END AS reconciliation_status

FROM expected_totals e
LEFT JOIN combined_totals c
    ON e.reporting_year = c.reporting_year
LEFT JOIN vw_comparative_transplant_trends t
    ON e.reporting_year = t.reporting_year
    AND t.country_code = 'CAN'

ORDER BY e.reporting_year;


/* =========================================================
   VALIDATION 08 | International Rate Gap Reconciliation
   ========================================================= */

SELECT
    reporting_year,
    canadian_rate,
    us_rate,
    total_rate_gap,
    living_rate_gap,
    dnc_rate_gap,
    dcc_rate_gap,

    ROUND(
        living_gap_contribution_pct
        + dnc_gap_contribution_pct
        + dcc_gap_contribution_pct, 2
    ) AS total_contribution_pct,

    benchmark_additional_transplants,
    gap_reconciliation_difference,

    CASE
        WHEN ABS(gap_reconciliation_difference) <= 0.000001
        AND ABS(
            living_gap_contribution_pct
            + dnc_gap_contribution_pct
            + dcc_gap_contribution_pct
            - 100
        ) <= 0.02
        AND ABS(
            benchmark_additional_living
            + benchmark_additional_dnc
            + benchmark_additional_dcc
            - benchmark_additional_transplants
        ) <= 0.02
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_transplantation_gap_decomposition

ORDER BY reporting_year;


/* =========================================================
   VALIDATION 09 | Final Database View Count
   ========================================================= */

SELECT
    COUNT(*) AS total_database_views,
    19 AS expected_database_views,

    CASE
        WHEN COUNT(*) = 19 THEN 'PASS'
        ELSE 'REVIEW'
    END AS validation_status

FROM information_schema.views
WHERE table_schema = 'kidney_transplant_analytics';


/* =========================================================
   END OF SQL-09F02
   ========================================================= */
