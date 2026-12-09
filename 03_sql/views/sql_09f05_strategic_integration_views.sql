/* SQL-09F05 | Strategic Integration and Opportunity Assessment
   Period: 2021-2025 | E03: 2024
   E05: curated evidence register. */
USE kidney_transplant_analytics;


CREATE OR REPLACE VIEW vw_national_transplantation_demand_pressures AS
WITH c AS (
 SELECT p.reporting_year,SUM(f.waitlist_count) total_waitlist,
 SUM(CASE WHEN w.status_code='active' THEN f.waitlist_count ELSE 0 END) active_waitlist,
 SUM(CASE WHEN w.status_code='on_hold' THEN f.waitlist_count ELSE 0 END) on_hold_waitlist
 FROM fact_waitlist_snapshot f JOIN dim_source s USING(source_id) JOIN dim_period p USING(period_id)
 JOIN dim_geography g USING(geography_id) JOIN dim_organ_type o USING(organ_type_id)
 JOIN dim_age_group a USING(age_group_id) JOIN dim_waitlist_status w USING(status_id)
 JOIN dim_value_status v USING(value_status_id)
 WHERE s.dataset_id='CAN_03' AND p.reporting_year BETWEEN 2021 AND 2025 AND g.country_code='CAN'
 AND g.geography_level='national' AND o.organ_type_code IN ('kidney_single','kidney_en_bloc')
 AND a.age_granularity='broad' AND w.status_code IN ('active','on_hold') AND v.status_code='reported'
 GROUP BY p.reporting_year
), m AS (
 SELECT b.reporting_year,b.country_code,b.population,c.total_waitlist AS canadian_total_waitlist,
 c.active_waitlist AS canadian_active_waitlist,c.on_hold_waitlist AS canadian_on_hold_waitlist,
 u.total_registrations AS us_annual_registrations,
 CASE WHEN b.country_code='CAN' THEN c.active_waitlist ELSE u.total_registrations END AS demand_indicator_count,
 CASE WHEN b.country_code='CAN' THEN 'Active waitlist snapshot' ELSE 'Annual registration additions' END AS demand_indicator_definition,
 b.total_transplants
 FROM vw_comparative_transplant_trends b LEFT JOIN c ON b.reporting_year=c.reporting_year AND b.country_code='CAN'
 LEFT JOIN vw_us_waitlist_registration_trends u ON b.reporting_year=u.reporting_year AND b.country_code='USA'
), r AS (SELECT m.*,1000000.0*demand_indicator_count/NULLIF(population,0) demand_per_million,
 1000000.0*total_transplants/NULLIF(population,0) transplants_per_million FROM m),
 i AS (SELECT r.*,
 100.0*population/NULLIF(FIRST_VALUE(population) OVER w,0) population_index,
 100.0*demand_indicator_count/NULLIF(FIRST_VALUE(demand_indicator_count) OVER w,0) demand_index,
 100.0*total_transplants/NULLIF(FIRST_VALUE(total_transplants) OVER w,0) transplant_index,
 100.0*demand_per_million/NULLIF(FIRST_VALUE(demand_per_million) OVER w,0) adjusted_demand_index,
 100.0*transplants_per_million/NULLIF(FIRST_VALUE(transplants_per_million) OVER w,0) adjusted_transplant_index
 FROM r WINDOW w AS (PARTITION BY country_code ORDER BY reporting_year))
 SELECT reporting_year,country_code,population,canadian_total_waitlist,canadian_active_waitlist,canadian_on_hold_waitlist,
 us_annual_registrations,demand_indicator_count,demand_indicator_definition,total_transplants,
 ROUND(demand_per_million,2) demand_per_million,ROUND(transplants_per_million,2) transplants_per_million,
 ROUND(population_index,2) population_index,ROUND(demand_index,2) demand_index,ROUND(transplant_index,2) transplant_index,
 ROUND(demand_index-transplant_index,2) demand_supply_growth_gap_pp,
 ROUND(adjusted_demand_index,2) population_adjusted_demand_index,ROUND(adjusted_transplant_index,2) population_adjusted_transplant_index,
 ROUND(adjusted_demand_index-adjusted_transplant_index,2) adjusted_demand_supply_gap_pp,
 CASE WHEN reporting_year=2021 THEN 'Baseline' WHEN demand_index>transplant_index THEN 'Demand growth exceeds supply growth'
 WHEN demand_index<transplant_index THEN 'Supply growth exceeds demand growth' WHEN demand_index=transplant_index THEN 'Equal relative growth' ELSE 'Insufficient data' END relative_growth_profile FROM i;


CREATE OR REPLACE VIEW vw_donor_supply_opportunities AS
WITH counts AS (
 SELECT country_code,reporting_year,'Living donor' donor_pathway,total_transplants transplants FROM vw_comparative_donor_types WHERE LOWER(donor_type)='living'
 UNION ALL SELECT country_code,reporting_year,donor_subtype,total_transplants FROM vw_deceased_donor_pathways
), rates AS (SELECT c.*,b.population,1000000.0*c.transplants/NULLIF(b.population,0) rate FROM counts c JOIN vw_comparative_transplant_trends b USING(country_code,reporting_year)),
 t AS (SELECT rates.*,FIRST_VALUE(transplants) OVER w base_count,FIRST_VALUE(rate) OVER w base_rate FROM rates WINDOW w AS (PARTITION BY country_code,donor_pathway ORDER BY reporting_year)),
 x AS (SELECT c.reporting_year,c.donor_pathway,c.population canadian_population,c.transplants canadian_transplants,u.transplants us_transplants,c.rate canadian_rate,u.rate us_rate,u.rate-c.rate rate_gap,
 100.0*(c.transplants-c.base_count)/NULLIF(c.base_count,0) canadian_count_growth_pct,
 100.0*(u.transplants-u.base_count)/NULLIF(u.base_count,0) us_count_growth_pct,
 100.0*(c.rate-c.base_rate)/NULLIF(c.base_rate,0) canadian_rate_growth_pct,
 100.0*(u.rate-u.base_rate)/NULLIF(u.base_rate,0) us_rate_growth_pct
 FROM t c JOIN t u ON c.reporting_year=u.reporting_year AND c.donor_pathway=u.donor_pathway WHERE c.country_code='CAN' AND u.country_code='USA'),
 y AS (SELECT x.*,SUM(rate_gap) OVER(PARTITION BY reporting_year) total_gap,FIRST_VALUE(rate_gap) OVER(PARTITION BY donor_pathway ORDER BY reporting_year) base_gap FROM x)
 SELECT reporting_year,donor_pathway,canadian_population,canadian_transplants,us_transplants,
 ROUND(canadian_rate,2) canadian_transplants_per_million,ROUND(us_rate,2) us_transplants_per_million,ROUND(rate_gap,2) transplantation_rate_gap,
 ROUND(100.0*canadian_rate/NULLIF(us_rate,0),2) canadian_rate_as_pct_of_us,
 ROUND(canadian_count_growth_pct,2) canadian_count_growth_pct,ROUND(us_count_growth_pct,2) us_count_growth_pct,
 ROUND(canadian_rate_growth_pct,2) canadian_rate_growth_pct,ROUND(us_rate_growth_pct,2) us_rate_growth_pct,
 ROUND(rate_gap-base_gap,2) rate_gap_change_since_2021,ROUND(100.0*rate_gap/NULLIF(total_gap,0),2) contribution_to_total_gap_pct,
 ROUND(us_rate*canadian_population/1000000.0,2) benchmark_canadian_transplants,ROUND(rate_gap*canadian_population/1000000.0,2) benchmark_additional_transplants,
 DENSE_RANK() OVER(PARTITION BY reporting_year ORDER BY rate_gap DESC) benchmark_gap_rank FROM y;


CREATE OR REPLACE VIEW vw_integrated_provincial_performance AS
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
            WHEN o.outcome_code = 'can_withdrawal'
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

FROM benchmarks;


CREATE OR REPLACE VIEW vw_accessibility_patient_outcome_relationships AS
WITH m AS (
 SELECT e.reporting_year,e.population,e.canadian_total_waitlist total_waitlist,e.canadian_active_waitlist active_waitlist,e.total_transplants,
 l.total_transplants living_transplants,d.total_transplants deceased_transplants,o.waitlist_deaths reported_deaths,o.waitlist_withdrawals reported_withdrawals,
 o.combined_reported_outcomes,t.deceased_donor_median_days deceased_median_days,t.living_donor_median_days living_median_days,t.median_duration_gap_days duration_gap_days
 FROM vw_national_transplantation_demand_pressures e
 JOIN vw_comparative_donor_types l ON e.reporting_year=l.reporting_year AND l.country_code='CAN' AND LOWER(l.donor_type)='living'
 JOIN vw_comparative_donor_types d ON e.reporting_year=d.reporting_year AND d.country_code='CAN' AND LOWER(d.donor_type)='deceased'
 JOIN vw_canadian_waitlist_withdrawal_trends o ON e.reporting_year=o.reporting_year
 LEFT JOIN vw_canadian_dialysis_to_transplant_duration t ON e.reporting_year=t.reporting_year WHERE e.country_code='CAN'
), r AS (SELECT m.*,
 1000000.0*active_waitlist/NULLIF(population,0) active_waitlist_per_million,
 1000000.0*total_transplants/NULLIF(population,0) transplants_per_million,
 1000000.0*living_transplants/NULLIF(population,0) living_transplants_per_million,
 1000000.0*deceased_transplants/NULLIF(population,0) deceased_transplants_per_million,
 1000000.0*reported_deaths/NULLIF(population,0) deaths_per_million,
 1000000.0*reported_withdrawals/NULLIF(population,0) withdrawals_per_million FROM m)
 SELECT reporting_year,population,total_waitlist,active_waitlist,total_transplants,living_transplants,deceased_transplants,reported_deaths,reported_withdrawals,combined_reported_outcomes,
 ROUND(active_waitlist_per_million,2) active_waitlist_per_million,ROUND(transplants_per_million,2) transplants_per_million,
 ROUND(living_transplants_per_million,2) living_transplants_per_million,ROUND(deceased_transplants_per_million,2) deceased_transplants_per_million,
 ROUND(deaths_per_million,2) deaths_per_million,ROUND(withdrawals_per_million,2) withdrawals_per_million,deceased_median_days,living_median_days,duration_gap_days,
 ROUND(100.0*active_waitlist_per_million/NULLIF(FIRST_VALUE(active_waitlist_per_million) OVER w,0),2) demand_index,
ROUND(100.0*transplants_per_million/NULLIF(FIRST_VALUE(transplants_per_million) OVER w,0),2) supply_index,
ROUND(100.0*living_transplants_per_million/NULLIF(FIRST_VALUE(living_transplants_per_million) OVER w,0),2) living_supply_index,
ROUND(100.0*deceased_transplants_per_million/NULLIF(FIRST_VALUE(deceased_transplants_per_million) OVER w,0),2) deceased_supply_index,
ROUND(100.0*deaths_per_million/NULLIF(FIRST_VALUE(deaths_per_million) OVER w,0),2) reported_death_index,
ROUND(100.0*withdrawals_per_million/NULLIF(FIRST_VALUE(withdrawals_per_million) OVER w,0),2) reported_withdrawal_index,
ROUND(100.0*deceased_median_days/NULLIF(FIRST_VALUE(deceased_median_days) OVER w,0),2) deceased_duration_index,
ROUND(100.0*living_median_days/NULLIF(FIRST_VALUE(living_median_days) OVER w,0),2) living_duration_index,
ROUND(100.0*duration_gap_days/NULLIF(FIRST_VALUE(duration_gap_days) OVER w,0),2) duration_gap_index, CASE WHEN deceased_median_days IS NULL AND living_median_days IS NULL THEN 'Duration data unavailable' ELSE 'Duration excludes Quebec' END duration_coverage FROM r WINDOW w AS (ORDER BY reporting_year);


CREATE OR REPLACE VIEW vw_strategic_opportunity_assessment AS
WITH evidence AS (
SELECT 'P01' AS pillar_id, 'DCC transplantation' AS strategic_pillar, 'Contribution to international rate gap' AS indicator, '2025' AS reporting_period, 43.70 AS indicator_value, 'Percent' AS measurement_unit, 'E02' AS source_query
UNION ALL
SELECT 'P01', 'DCC transplantation', 'Illustrative additional transplants at US rate', '2025', 651.67, 'Transplants', 'E02'
UNION ALL
SELECT 'P01', 'DCC transplantation', 'Canadian rate relative to US rate', '2025', 45.18, 'Percent', 'E02'
UNION ALL
SELECT 'P01', 'DCC transplantation', 'Increase in international rate gap', '2021-2025', 8.15, 'Transplants per million', 'E02'
UNION ALL
SELECT 'P02', 'Living donation', 'Population-adjusted activity growth', '2021-2025', -8.01, 'Percent', 'E04'
UNION ALL
SELECT 'P02', 'Living donation', 'Deceased versus living median duration gap', '2024', 802.00, 'Days', 'D07'
UNION ALL
SELECT 'P02', 'Living donation', 'Illustrative additional transplants at US rate', '2025', 291.80, 'Transplants', 'E02'
UNION ALL
SELECT 'P02', 'Living donation', 'Pediatric living donor transplantation growth', '2021-2025', -64.71, 'Percent', 'B08'
UNION ALL
SELECT 'P03', 'Geographic disparities', 'Nova Scotia versus Saskatchewan activity ratio', '2025', 4.48, 'Ratio', 'B07'
UNION ALL
SELECT 'P03', 'Geographic disparities', 'Saskatchewan transplantation activity index', '2024', 49.75, 'Index', 'E03'
UNION ALL
SELECT 'P03', 'Geographic disparities', 'Nova Scotia transplantation activity index', '2024', 288.73, 'Index', 'E03'
UNION ALL
SELECT 'P03', 'Geographic disparities', 'Manitoba reported death burden index', '2024', 587.63, 'Index', 'E03'
UNION ALL
SELECT 'P04', 'Healthcare capacity alignment', 'Manitoba active waitlist per nephrologist index', '2024', 165.22, 'Index', 'C07'
UNION ALL
SELECT 'P04', 'Healthcare capacity alignment', 'Ontario active waitlist per program index', '2024', 131.67, 'Index', 'C07'
UNION ALL
SELECT 'P04', 'Healthcare capacity alignment', 'Canadian nephrology workforce density growth', '2021-2024', 2.02, 'Percent', 'C01'
UNION ALL
SELECT 'P04', 'Healthcare capacity alignment', 'Population-adjusted demand-supply growth gap', '2021-2025', 12.08, 'Percentage points', 'E01'
UNION ALL
SELECT 'P05', 'Patient outcome monitoring', 'Population-adjusted reported death growth', '2021-2025', -34.04, 'Percent', 'E04'
UNION ALL
SELECT 'P05', 'Patient outcome monitoring', 'Population-adjusted withdrawal growth', '2021-2025', 12.04, 'Percent', 'E04'
UNION ALL
SELECT 'P05', 'Patient outcome monitoring', 'Reported withdrawal count growth', '2021-2025', 22.03, 'Percent', 'D02'
UNION ALL
SELECT 'P05', 'Patient outcome monitoring', 'US too-sick-to-transplant removal growth', '2021-2025', 19.37, 'Percent', 'D05'
), recommendations AS (
SELECT 'P01' AS pillar_id, 'Investigate DCC pathway expansion and utilization' AS proposed_opportunity, 'International benchmark is not a capacity forecast' AS interpretation_limitation
UNION ALL
SELECT 'P02', 'Strengthen living donor education, evaluation and support', 'Observed durations do not establish causal effects'
UNION ALL
SELECT 'P03', 'Investigate regional disparities and domestic benchmarks', 'Regional referrals and population differences may affect rates'
UNION ALL
SELECT 'P04', 'Assess workforce and program alignment with demand', 'Activity ratios do not measure actual capacity or efficiency'
UNION ALL
SELECT 'P05', 'Improve withdrawal classification and outcome monitoring', 'Reported outcomes are not individual patient risk measures'
) SELECT e.*,r.proposed_opportunity,r.interpretation_limitation FROM evidence e JOIN recommendations r USING(pillar_id);


-- Validation 01 | Inventory
SHOW FULL TABLES WHERE Table_type = 'VIEW';

-- Validation 02 | Row counts
SELECT 'vw_national_transplantation_demand_pressures' AS view_name, 10 AS expected_rows, COUNT(*) AS actual_rows, IF(COUNT(*)=10,'PASS','FAIL') AS validation_status FROM vw_national_transplantation_demand_pressures
UNION ALL
SELECT 'vw_donor_supply_opportunities' AS view_name, 15 AS expected_rows, COUNT(*) AS actual_rows, IF(COUNT(*)=15,'PASS','FAIL') AS validation_status FROM vw_donor_supply_opportunities
UNION ALL
SELECT 'vw_integrated_provincial_performance' AS view_name, 8 AS expected_rows, COUNT(*) AS actual_rows, IF(COUNT(*)=8,'PASS','FAIL') AS validation_status FROM vw_integrated_provincial_performance
UNION ALL
SELECT 'vw_accessibility_patient_outcome_relationships' AS view_name, 5 AS expected_rows, COUNT(*) AS actual_rows, IF(COUNT(*)=5,'PASS','FAIL') AS validation_status FROM vw_accessibility_patient_outcome_relationships
UNION ALL
SELECT 'vw_strategic_opportunity_assessment' AS view_name, 20 AS expected_rows, COUNT(*) AS actual_rows, IF(COUNT(*)=20,'PASS','FAIL') AS validation_status FROM vw_strategic_opportunity_assessment;

-- Validation 03 | Demand and supply annual reconciliation
SELECT e.reporting_year,e.country_code,e.demand_indicator_count,e.total_transplants,e.adjusted_demand_supply_gap_pp,
 IF(e.total_transplants=b.total_transplants AND e.demand_indicator_count=CASE WHEN e.country_code='CAN' THEN e.canadian_active_waitlist ELSE u.total_registrations END AND (e.reporting_year<>2021 OR (e.demand_index=100 AND e.transplant_index=100)), 'PASS','FAIL') validation_status
FROM vw_national_transplantation_demand_pressures e JOIN vw_comparative_transplant_trends b USING(reporting_year,country_code)
LEFT JOIN vw_us_waitlist_registration_trends u USING(reporting_year) ORDER BY e.reporting_year,e.country_code;
-- Validation 04 | Donor pathway reconciliation
SELECT e.reporting_year,COUNT(*) pathways,SUM(e.canadian_transplants) canadian_transplants,SUM(e.us_transplants) us_transplants,SUM(e.contribution_to_total_gap_pct) gap_share,
 IF(COUNT(*)=3 AND SUM(e.canadian_transplants)=MAX(c.total_transplants) AND SUM(e.us_transplants)=MAX(u.total_transplants) AND ABS(SUM(e.contribution_to_total_gap_pct)-100)<=0.02,'PASS','FAIL') validation_status
FROM vw_donor_supply_opportunities e JOIN vw_comparative_transplant_trends c ON e.reporting_year=c.reporting_year AND c.country_code='CAN' JOIN vw_comparative_transplant_trends u ON e.reporting_year=u.reporting_year AND u.country_code='USA' GROUP BY e.reporting_year;
-- Validation 05 | Provincial reconciliation against capacity and outcome views
SELECT e.geography_name,e.total_transplants,e.active_waitlist,e.reported_deaths,e.reported_withdrawals,
 IF(e.total_transplants=c.total_transplants AND e.active_waitlist=c.active_waitlist AND e.reported_deaths=d.waitlist_deaths AND e.reported_withdrawals=d.waitlist_withdrawals,'PASS','FAIL') validation_status
FROM vw_integrated_provincial_performance e LEFT JOIN vw_integrated_provincial_capacity_indicators c USING(reporting_year,geography_name,geography_level) LEFT JOIN vw_provincial_waitlist_outcomes d USING(reporting_year,geography_name,geography_level);
-- Validation 06 | Accessibility and duration coverage
SELECT e.reporting_year,e.total_transplants,e.living_transplants,e.deceased_transplants,e.reported_deaths,e.reported_withdrawals,e.duration_gap_days,
 IF(e.total_transplants=e.living_transplants+e.deceased_transplants AND e.reported_deaths=d.reported_deaths AND e.reported_withdrawals=d.canadian_withdrawals AND (e.duration_gap_days <=> d.canadian_duration_gap_days) AND (e.reporting_year<>2025 OR (e.deceased_median_days IS NULL AND e.living_median_days IS NULL)), 'PASS','FAIL') validation_status
FROM vw_accessibility_patient_outcome_relationships e JOIN vw_integrated_patient_outcome_indicators d ON e.reporting_year=d.reporting_year AND d.country_code='CAN';
-- Validation 07 | Strategic evidence completeness
SELECT pillar_id,COUNT(*) evidence_rows,COUNT(DISTINCT indicator) distinct_indicators,IF(COUNT(*)=4 AND COUNT(DISTINCT indicator)=4 AND COUNT(indicator_value)=4,'PASS','FAIL') validation_status FROM vw_strategic_opportunity_assessment GROUP BY pillar_id;
-- Validation 08 | Key strategic controls
SELECT '2025 Canada adjusted demand-supply gap' indicator,12.08 expected_value,adjusted_demand_supply_gap_pp actual_value,IF(adjusted_demand_supply_gap_pp=12.08,'PASS','FAIL') validation_status FROM vw_national_transplantation_demand_pressures WHERE reporting_year=2025 AND country_code='CAN'
UNION ALL SELECT '2025 DCC gap contribution',43.70,contribution_to_total_gap_pct,IF(contribution_to_total_gap_pct=43.70,'PASS','FAIL') FROM vw_donor_supply_opportunities WHERE reporting_year=2025 AND donor_pathway='DCC'
UNION ALL SELECT '2024 Manitoba death burden index',587.63,reported_death_burden_index,IF(reported_death_burden_index=587.63,'PASS','FAIL') FROM vw_integrated_provincial_performance WHERE geography_name='Manitoba'
UNION ALL SELECT '2025 living supply index',91.99,living_supply_index,IF(living_supply_index=91.99,'PASS','FAIL') FROM vw_accessibility_patient_outcome_relationships WHERE reporting_year=2025;
-- Validation 09 | Final inventory
SELECT 42 expected_views,COUNT(*) actual_views,IF(COUNT(*)=42,'PASS','FAIL') validation_status FROM information_schema.views WHERE table_schema='kidney_transplant_analytics';
