
/* =========================================================
   SQL-09F01C | Remaining Waitlist Analytical Views
   Purpose: Create reusable analytical views for Power BI.
   Period: 2021-2025; supplementary December 2026 snapshot.
   Sources: CAN_03, CAN_04, USA_02, USA_03, USA_05, USA_06
   Based on: SQL-09A05 through SQL-09A09
   ========================================================= */

USE kidney_transplant_analytics;


/* =========================================================
   VIEW 05 | Combined-Organ Kidney Waitlist Demand
   Original Query: SQL-09A05
   Note: Combined-organ waitlist status is not reported.
   ========================================================= */

CREATE OR REPLACE VIEW vw_combined_organ_waitlist AS

-- 1. Aggregate waitlist counts by organ and status
WITH organ_waitlist AS (
    SELECT
        p.reporting_year,
        s.dataset_id,
        o.organ_type_name AS organ_type,

        SUM(f.waitlist_count) AS total_patients,

        CASE
            WHEN s.dataset_id = 'CAN_04' THEN NULL
            ELSE SUM(CASE
                WHEN ws.status_code = 'active'
                THEN f.waitlist_count ELSE 0
            END)
        END AS active_patients,

        CASE
            WHEN s.dataset_id = 'CAN_04' THEN NULL
            ELSE SUM(CASE
                WHEN ws.status_code = 'on_hold'
                THEN f.waitlist_count ELSE 0
            END)
        END AS on_hold_patients

    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_organ_type o
        ON f.organ_type_id = o.organ_type_id
    JOIN dim_waitlist_status ws
        ON f.status_id = ws.status_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id IN ('CAN_03', 'CAN_04')
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY
        p.reporting_year,
        s.dataset_id,
        o.organ_type_name
),

-- 2. Establish annual combined-organ totals
organ_comparison AS (
    SELECT
        *,

        SUM(CASE
            WHEN dataset_id = 'CAN_04'
            THEN total_patients ELSE 0
        END) OVER (
            PARTITION BY reporting_year
        ) AS combined_organ_total,

        SUM(CASE
            WHEN dataset_id = 'CAN_03'
            THEN total_patients ELSE 0
        END) OVER (
            PARTITION BY reporting_year
        ) AS kidney_only_total,

        LAG(total_patients) OVER (
            PARTITION BY dataset_id, organ_type
            ORDER BY reporting_year
        ) AS previous_year_patients

    FROM organ_waitlist
)

-- 3. Calculate combined-organ demand indicators
SELECT
    reporting_year,
    organ_type,
    total_patients,
    active_patients,
    on_hold_patients,

    ROUND(
        100.0 * active_patients
        / NULLIF(total_patients, 0), 2
    ) AS active_share_pct,

    ROUND(
        100.0 * total_patients
        / NULLIF(combined_organ_total, 0), 2
    ) AS combined_waitlist_share_pct,

    total_patients - previous_year_patients
        AS annual_patient_change,

    ROUND(
        100.0 * (total_patients - previous_year_patients)
        / NULLIF(previous_year_patients, 0), 2
    ) AS yoy_growth_pct,

    combined_organ_total,
    kidney_only_total,

    ROUND(
        100.0 * combined_organ_total
        / NULLIF(kidney_only_total, 0), 2
    ) AS combined_to_kidney_only_ratio_pct

FROM organ_comparison
WHERE dataset_id = 'CAN_04';


/* =========================================================
   VIEW 06 | US Waitlist Registration Trends
   Original Query: SQL-09A06
   ========================================================= */

CREATE OR REPLACE VIEW vw_us_waitlist_registration_trends AS

-- 1. Aggregate annual registrations without age duplication
WITH annual_registrations AS (
    SELECT
        p.reporting_year,

        SUM(f.registration_count) AS total_registrations,

        SUM(CASE
            WHEN c.classification_code = 'adult'
            THEN f.registration_count ELSE 0
        END) AS adult_registrations,

        SUM(CASE
            WHEN c.classification_code = 'pediatric'
            THEN f.registration_count ELSE 0
        END) AS pediatric_registrations

    FROM fact_waitlist_addition f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_age_classification c
        ON a.age_classification_id = c.age_classification_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_05'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.period_type = 'annual'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 2. Retrieve annual US population estimates
annual_population AS (
    SELECT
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

    WHERE s.dataset_id = 'USA_06'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Establish annual and baseline comparisons
registration_comparison AS (
    SELECT
        r.*,
        p.population,

        LAG(r.total_registrations) OVER (
            ORDER BY r.reporting_year
        ) AS previous_year_registrations,

        FIRST_VALUE(r.total_registrations) OVER (
            ORDER BY r.reporting_year
        ) AS baseline_registrations,

        FIRST_VALUE(p.population) OVER (
            ORDER BY r.reporting_year
        ) AS baseline_population

    FROM annual_registrations r
    JOIN annual_population p
        ON r.reporting_year = p.reporting_year
)

-- 4. Calculate registration growth and demand indicators
SELECT
    reporting_year,
    total_registrations,
    adult_registrations,
    pediatric_registrations,
    population,

    total_registrations - previous_year_registrations
        AS annual_registration_change,

    ROUND(
        100.0 * (total_registrations
        - previous_year_registrations)
        / NULLIF(previous_year_registrations, 0), 2
    ) AS yoy_registration_growth_pct,

    ROUND(
        1000000.0 * total_registrations
        / NULLIF(population, 0), 2
    ) AS new_registrations_per_million,

    ROUND(
        100.0 * pediatric_registrations
        / NULLIF(total_registrations, 0), 2
    ) AS pediatric_registration_share_pct,

    ROUND(
        100.0 * (total_registrations
        - baseline_registrations)
        / NULLIF(baseline_registrations, 0), 2
    ) AS registration_growth_since_2021_pct,

    ROUND(
        100.0 * (population - baseline_population)
        / NULLIF(baseline_population, 0), 2
    ) AS population_growth_since_2021_pct

FROM registration_comparison;


/* =========================================================
   VIEW 07 | US Waitlist Net Flow
   Original Query: SQL-09A07
   Note: Registration flows do not represent waitlist stock.
   ========================================================= */

CREATE OR REPLACE VIEW vw_us_waitlist_net_flow AS

-- 1. Aggregate annual waitlist additions
WITH annual_additions AS (
    SELECT
        p.reporting_year,
        SUM(f.registration_count) AS new_registrations

    FROM fact_waitlist_addition f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_05'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.period_type = 'annual'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 2. Aggregate annual removals across all reasons
annual_removals AS (
    SELECT
        p.reporting_year,
        SUM(f.outcome_count) AS removed_registrations

    FROM fact_waitlist_outcome f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_03'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.period_type = 'annual'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 3. Retrieve annual population estimates
annual_population AS (
    SELECT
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

    WHERE s.dataset_id = 'USA_06'
        AND g.geography_level = 'national'
        AND p.reporting_year BETWEEN 2021 AND 2025
        AND v.status_code = 'reported'

    GROUP BY p.reporting_year
),

-- 4. Calculate annual net registration flow
annual_flow AS (
    SELECT
        a.reporting_year,
        a.new_registrations,
        r.removed_registrations,
        p.population,

        a.new_registrations - r.removed_registrations
            AS net_registration_change

    FROM annual_additions a
    JOIN annual_removals r
        ON a.reporting_year = r.reporting_year
    JOIN annual_population p
        ON a.reporting_year = p.reporting_year
)

-- 5. Calculate flow ratios and cumulative net change
SELECT
    reporting_year,
    new_registrations,
    removed_registrations,
    net_registration_change,

    ROUND(
        100.0 * removed_registrations
        / NULLIF(new_registrations, 0), 2
    ) AS removals_to_additions_pct,

    ROUND(
        100.0 * net_registration_change
        / NULLIF(new_registrations, 0), 2
    ) AS net_flow_share_pct,

    ROUND(
        1000000.0 * net_registration_change
        / NULLIF(population, 0), 2
    ) AS net_registrations_per_million,

    SUM(net_registration_change) OVER (
        ORDER BY reporting_year
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) AS cumulative_net_registration_change,

    CASE
        WHEN net_registration_change > 0
            THEN 'Net inflow'
        WHEN net_registration_change < 0
            THEN 'Net outflow'
        ELSE 'Balanced flow'
    END AS flow_classification

FROM annual_flow;


/* =========================================================
   VIEW 08 | US Waiting-Time Burden
   Original Query: SQL-09A08
   Note: Supplementary December 2, 2026 snapshot.
   ========================================================= */

CREATE OR REPLACE VIEW vw_us_waiting_time_burden AS

-- 1. Aggregate registrations by age, status and wait band
WITH waiting_distribution AS (
    SELECT
        p.reference_date AS snapshot_date,
        c.classification_code AS age_classification,
        ws.status_code AS waitlist_status,
        wb.band_label AS waiting_time_band,
        wb.sort_order,

        SUM(f.waitlist_count) AS registration_count

    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_age_classification c
        ON a.age_classification_id = c.age_classification_id
    JOIN dim_waitlist_status ws
        ON f.status_id = ws.status_id
    JOIN dim_waiting_time_band wb
        ON f.waiting_band_id = wb.waiting_band_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_02'
        AND g.geography_level = 'national'
        AND a.age_granularity = 'broad'
        AND p.period_code = 'SNAPSHOT-2026-12-02'
        AND v.status_code = 'reported'

    GROUP BY
        p.reference_date,
        c.classification_code,
        ws.status_code,
        wb.band_label,
        wb.sort_order
),

-- 2. Establish national, age and status denominators
waiting_comparison AS (
    SELECT
        *,

        SUM(registration_count) OVER ()
            AS national_registrations,

        SUM(registration_count) OVER (
            PARTITION BY age_classification
        ) AS age_group_registrations,

        SUM(registration_count) OVER (
            PARTITION BY age_classification, waitlist_status
        ) AS age_status_registrations

    FROM waiting_distribution
)

-- 3. Calculate waiting-time distribution shares
SELECT
    snapshot_date,
    age_classification,
    waitlist_status,
    waiting_time_band,
    sort_order,
    registration_count,

    ROUND(
        100.0 * registration_count
        / NULLIF(national_registrations, 0), 2
    ) AS national_waitlist_share_pct,

    ROUND(
        100.0 * registration_count
        / NULLIF(age_group_registrations, 0), 2
    ) AS age_group_share_pct,

    ROUND(
        100.0 * registration_count
        / NULLIF(age_status_registrations, 0), 2
    ) AS age_status_share_pct

FROM waiting_comparison;


/* =========================================================
   VIEW 09 | US Geographic Waitlist Burden
   Original Query: SQL-09A09
   Note: Center geography, not patient residence.
   Population benchmark: 2025.
   ========================================================= */

CREATE OR REPLACE VIEW vw_us_geographic_waitlist_burden AS

-- 1. Aggregate geographic waitlist indicators
WITH geographic_waitlist AS (
    SELECT
        p.reference_date AS snapshot_date,
        g.geography_id,
        g.geography_name AS state_name,
        g.geography_level,

        SUM(f.waitlist_count) AS total_registrations,

        SUM(CASE
            WHEN ws.status_code IN (
                'active', 'active_medically_urgent'
            )
            THEN f.waitlist_count ELSE 0
        END) AS active_registrations,

        SUM(CASE
            WHEN ws.status_code = 'temporarily_inactive'
            THEN f.waitlist_count ELSE 0
        END) AS inactive_registrations,

        SUM(CASE
            WHEN wb.sort_order BETWEEN 7 AND 8
            THEN f.waitlist_count ELSE 0
        END) AS waiting_3plus_years,

        SUM(CASE
            WHEN wb.sort_order = 8
            THEN f.waitlist_count ELSE 0
        END) AS waiting_5plus_years

    FROM fact_waitlist_snapshot f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_age_group a
        ON f.age_group_id = a.age_group_id
    JOIN dim_waitlist_status ws
        ON f.status_id = ws.status_id
    JOIN dim_waiting_time_band wb
        ON f.waiting_band_id = wb.waiting_band_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_02'
        AND g.geography_level IN ('state', 'district')
        AND a.age_granularity = 'broad'
        AND p.period_code = 'SNAPSHOT-2026-12-02'
        AND v.status_code = 'reported'

    GROUP BY
        p.reference_date,
        g.geography_id,
        g.geography_name,
        g.geography_level
),

-- 2. Retrieve the latest available population benchmark
geographic_population AS (
    SELECT
        f.geography_id,
        SUM(f.population_count) AS population_2025

    FROM fact_population f
    JOIN dim_source s
        ON f.source_id = s.source_id
    JOIN dim_period p
        ON f.period_id = p.period_id
    JOIN dim_geography g
        ON f.geography_id = g.geography_id
    JOIN dim_value_status v
        ON f.value_status_id = v.value_status_id

    WHERE s.dataset_id = 'USA_06'
        AND g.geography_level IN ('state', 'district')
        AND p.reporting_year = 2025
        AND v.status_code = 'reported'

    GROUP BY f.geography_id
),

-- 3. Calculate geographic demand indicators
geographic_metrics AS (
    SELECT
        w.snapshot_date,
        w.state_name,
        w.geography_level,
        p.population_2025,
        w.total_registrations,
        w.active_registrations,
        w.inactive_registrations,
        w.waiting_3plus_years,
        w.waiting_5plus_years,

        ROUND(
            100.0 * w.active_registrations
            / NULLIF(w.total_registrations, 0), 2
        ) AS active_share_pct,

        ROUND(
            100.0 * w.waiting_3plus_years
            / NULLIF(w.total_registrations, 0), 2
        ) AS waiting_3plus_share_pct,

        ROUND(
            100.0 * w.waiting_5plus_years
            / NULLIF(w.total_registrations, 0), 2
        ) AS waiting_5plus_share_pct,

        ROUND(
            1000000.0 * w.total_registrations
            / NULLIF(p.population_2025, 0), 2
        ) AS registrations_per_million_2025_pop,

        ROUND(
            1000000.0 * w.active_registrations
            / NULLIF(p.population_2025, 0), 2
        ) AS active_per_million_2025_pop

    FROM geographic_waitlist w
    LEFT JOIN geographic_population p
        ON w.geography_id = p.geography_id
)

-- 4. Rank geographic waitlist pressure
SELECT
    *,

    DENSE_RANK() OVER (
        ORDER BY total_registrations DESC
    ) AS absolute_demand_rank,

    CASE
        WHEN active_per_million_2025_pop IS NOT NULL
        THEN DENSE_RANK() OVER (
            ORDER BY active_per_million_2025_pop DESC
        )
    END AS active_burden_rank,

    CASE
        WHEN waiting_5plus_share_pct IS NOT NULL
        THEN DENSE_RANK() OVER (
            ORDER BY waiting_5plus_share_pct DESC
        )
    END AS long_wait_burden_rank

FROM geographic_metrics;


/* =========================================================
   VALIDATION 01 | Confirm analytical view creation
   ========================================================= */

SHOW FULL TABLES
WHERE Table_type = 'VIEW';


/* =========================================================
   VALIDATION 02 | Row count and snapshot total checks
   ========================================================= */

SELECT
    'vw_combined_organ_waitlist' AS view_name,
    COUNT(*) AS actual_value,
    20 AS expected_value,
    'Row count' AS validation_type,
    CASE WHEN COUNT(*) = 20
        THEN 'PASS' ELSE 'FAIL'
    END AS validation_status
FROM vw_combined_organ_waitlist

UNION ALL

SELECT
    'vw_us_waitlist_registration_trends',
    COUNT(*),
    5,
    'Row count',
    CASE WHEN COUNT(*) = 5
        THEN 'PASS' ELSE 'FAIL'
    END
FROM vw_us_waitlist_registration_trends

UNION ALL

SELECT
    'vw_us_waitlist_net_flow',
    COUNT(*),
    5,
    'Row count',
    CASE WHEN COUNT(*) = 5
        THEN 'PASS' ELSE 'FAIL'
    END
FROM vw_us_waitlist_net_flow

UNION ALL

SELECT
    'vw_us_waiting_time_burden',
    SUM(registration_count),
    107070,
    'Registration total',
    CASE WHEN SUM(registration_count) = 107070
        THEN 'PASS' ELSE 'FAIL'
    END
FROM vw_us_waiting_time_burden

UNION ALL

SELECT
    'vw_us_geographic_waitlist_burden',
    COUNT(*),
    46,
    'Row count',
    CASE WHEN COUNT(*) = 46
        THEN 'PASS' ELSE 'FAIL'
    END
FROM vw_us_geographic_waitlist_burden;


/* =========================================================
   VALIDATION 03 | Combined-organ status correction
   Expected: 20 rows, zero populated status indicators.
   ========================================================= */

SELECT
    COUNT(*) AS total_rows,
    COUNT(active_patients) AS populated_active_counts,
    COUNT(on_hold_patients) AS populated_on_hold_counts,
    COUNT(active_share_pct) AS populated_active_shares,

    CASE
        WHEN COUNT(*) = 20
            AND COUNT(active_patients) = 0
            AND COUNT(on_hold_patients) = 0
            AND COUNT(active_share_pct) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_combined_organ_waitlist;


/* =========================================================
   VALIDATION 04 | Combined-organ annual reconciliation
   ========================================================= */

SELECT
    reporting_year,
    SUM(total_patients) AS calculated_combined_total,
    MAX(combined_organ_total) AS reported_combined_total,
    MAX(kidney_only_total) AS kidney_only_total,
    MAX(combined_to_kidney_only_ratio_pct)
        AS combined_to_kidney_only_ratio_pct,

    CASE
        WHEN SUM(total_patients) = MAX(combined_organ_total)
            AND MIN(combined_organ_total) =
                MAX(combined_organ_total)
            AND MIN(kidney_only_total) =
                MAX(kidney_only_total)
        THEN 'PASS'
        ELSE 'FAIL'
    END AS reconciliation_status

FROM vw_combined_organ_waitlist
GROUP BY reporting_year
ORDER BY reporting_year;


/* =========================================================
   VALIDATION 05 | US annual registration reconciliation
   ========================================================= */

SELECT
    r.reporting_year,
    r.total_registrations,
    r.adult_registrations,
    r.pediatric_registrations,
    f.new_registrations,
    f.removed_registrations,
    f.net_registration_change,

    CASE
        WHEN r.total_registrations =
            r.adult_registrations + r.pediatric_registrations
            AND r.total_registrations = f.new_registrations
            AND f.net_registration_change =
                f.new_registrations - f.removed_registrations
        THEN 'PASS'
        ELSE 'FAIL'
    END AS reconciliation_status

FROM vw_us_waitlist_registration_trends r
LEFT JOIN vw_us_waitlist_net_flow f
    ON r.reporting_year = f.reporting_year
ORDER BY r.reporting_year;


/* =========================================================
   VALIDATION 06 | US waiting-time snapshot reconciliation
   ========================================================= */

SELECT
    snapshot_date,

    SUM(registration_count) AS total_registrations,

    SUM(CASE
        WHEN age_classification = 'adult'
        THEN registration_count ELSE 0
    END) AS adult_registrations,

    SUM(CASE
        WHEN age_classification = 'pediatric'
        THEN registration_count ELSE 0
    END) AS pediatric_registrations,

    SUM(CASE
        WHEN sort_order BETWEEN 7 AND 8
        THEN registration_count ELSE 0
    END) AS waiting_3plus_years,

    SUM(CASE
        WHEN sort_order = 8
        THEN registration_count ELSE 0
    END) AS waiting_5plus_years,

    CASE
        WHEN SUM(registration_count) = 107070
            AND SUM(CASE
                WHEN age_classification = 'adult'
                THEN registration_count ELSE 0
            END) = 105771
            AND SUM(CASE
                WHEN age_classification = 'pediatric'
                THEN registration_count ELSE 0
            END) = 1299
            AND SUM(CASE
                WHEN sort_order BETWEEN 7 AND 8
                THEN registration_count ELSE 0
            END) = 25553
            AND SUM(CASE
                WHEN sort_order = 8
                THEN registration_count ELSE 0
            END) = 9597
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_us_waiting_time_burden
GROUP BY snapshot_date;


/* =========================================================
   VALIDATION 07 | Geographic consistency checks
   ========================================================= */

SELECT
    COUNT(*) AS geographic_rows,

    SUM(CASE
        WHEN population_2025 IS NULL
            OR population_2025 <= 0
        THEN 1 ELSE 0
    END) AS missing_or_invalid_population,

    SUM(CASE
        WHEN total_registrations <>
            active_registrations + inactive_registrations
        THEN 1 ELSE 0
    END) AS status_mismatches,

    SUM(CASE
        WHEN waiting_5plus_years > waiting_3plus_years
            OR waiting_3plus_years > total_registrations
        THEN 1 ELSE 0
    END) AS waiting_band_mismatches,

    CASE
        WHEN COUNT(*) = 46
            AND SUM(CASE
                WHEN population_2025 IS NULL
                    OR population_2025 <= 0
                THEN 1 ELSE 0
            END) = 0
            AND SUM(CASE
                WHEN total_registrations <>
                    active_registrations + inactive_registrations
                THEN 1 ELSE 0
            END) = 0
            AND SUM(CASE
                WHEN waiting_5plus_years > waiting_3plus_years
                    OR waiting_3plus_years > total_registrations
                THEN 1 ELSE 0
            END) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM vw_us_geographic_waitlist_burden;


/* =========================================================
   END OF SQL-09F01C
   ========================================================= */
