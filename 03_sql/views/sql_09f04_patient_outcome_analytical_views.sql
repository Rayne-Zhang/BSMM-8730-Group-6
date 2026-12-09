/* SQL-09F04 | Patient Outcomes and Accessibility
   Period: 2021-2025 (duration: 2021-2024).
   Sources: CAN_05, CAN_09, CAN_12, USA_03, USA_04, USA_06.
   Dependencies: F02 comparative transplant trends (validation only).
   Views preserve NULLs; population-adjusted counts are not patient risks. */
USE kidney_transplant_analytics;

-- D03 | Provincial waitlist outcomes (also supplies D01 and D02)
CREATE OR REPLACE VIEW vw_provincial_waitlist_outcomes AS
WITH outcomes AS (
 SELECT p.reporting_year,g.geography_id,g.geography_name,g.geography_level,
 SUM(CASE WHEN o.outcome_code='can_death' THEN f.outcome_count END) AS waitlist_deaths,
 SUM(CASE WHEN o.outcome_code='can_withdrawal' THEN f.outcome_count END) AS waitlist_withdrawals
 FROM fact_waitlist_outcome f JOIN dim_source s USING(source_id)
 JOIN dim_period p USING(period_id) JOIN dim_geography g USING(geography_id)
 JOIN dim_outcome o USING(outcome_id) JOIN dim_value_status v USING(value_status_id)
 WHERE s.dataset_id='CAN_05' AND p.reporting_year BETWEEN 2021 AND 2025
 AND g.country_code='CAN' AND g.geography_level IN ('national','province')
 AND o.outcome_code IN ('can_death','can_withdrawal') AND v.status_code='reported'
 GROUP BY p.reporting_year,g.geography_id,g.geography_name,g.geography_level
), population AS (
 SELECT p.reporting_year,g.geography_id,SUM(f.population_count) AS population
 FROM fact_population f JOIN dim_source s USING(source_id) JOIN dim_period p USING(period_id)
 JOIN dim_geography g USING(geography_id) JOIN dim_value_status v USING(value_status_id)
 WHERE s.dataset_id='CAN_12' AND p.reporting_year BETWEEN 2021 AND 2025 AND g.country_code='CAN' AND v.status_code='reported'
 GROUP BY p.reporting_year,g.geography_id
), metrics AS (
 SELECT o.reporting_year,o.geography_name,o.geography_level,p.population,o.waitlist_deaths,o.waitlist_withdrawals,
 o.waitlist_deaths+o.waitlist_withdrawals AS combined_reported_outcomes,
 1000000.0*o.waitlist_deaths/NULLIF(p.population,0) AS deaths_per_million,
 1000000.0*o.waitlist_withdrawals/NULLIF(p.population,0) AS withdrawals_per_million,
 1000000.0*(o.waitlist_deaths+o.waitlist_withdrawals)/NULLIF(p.population,0) AS combined_outcomes_per_million
 FROM outcomes o LEFT JOIN population p ON o.reporting_year=p.reporting_year AND o.geography_id=p.geography_id
), benchmark AS (SELECT * FROM metrics WHERE geography_level='national'), trends AS (
 SELECT metrics.*,
 MAX(CASE WHEN reporting_year=2021 THEN waitlist_deaths END) OVER(PARTITION BY geography_name,geography_level) AS baseline_deaths,
 MAX(CASE WHEN reporting_year=2021 THEN waitlist_withdrawals END) OVER(PARTITION BY geography_name,geography_level) AS baseline_withdrawals
 FROM metrics
)
SELECT m.reporting_year,m.geography_name,m.geography_level,m.population,m.waitlist_deaths,m.waitlist_withdrawals,m.combined_reported_outcomes,
 ROUND(m.deaths_per_million,2) AS deaths_per_million,ROUND(m.withdrawals_per_million,2) AS withdrawals_per_million,
 ROUND(m.combined_outcomes_per_million,2) AS combined_outcomes_per_million,
 ROUND(100.0*m.waitlist_withdrawals/NULLIF(m.combined_reported_outcomes,0),2) AS withdrawal_share_pct,
 ROUND(100.0*m.waitlist_deaths/NULLIF(b.waitlist_deaths,0),2) AS national_death_share_pct,
 ROUND(100.0*m.waitlist_withdrawals/NULLIF(b.waitlist_withdrawals,0),2) AS national_withdrawal_share_pct,
 ROUND(100.0*m.deaths_per_million/NULLIF(b.deaths_per_million,0),2) AS death_burden_index,
 ROUND(100.0*m.withdrawals_per_million/NULLIF(b.withdrawals_per_million,0),2) AS withdrawal_burden_index,
 ROUND(100.0*m.combined_outcomes_per_million/NULLIF(b.combined_outcomes_per_million,0),2) AS combined_outcome_burden_index,
 ROUND(100.0*(m.waitlist_deaths-m.baseline_deaths)/NULLIF(m.baseline_deaths,0),2) AS death_growth_since_2021_pct,
 ROUND(100.0*(m.waitlist_withdrawals-m.baseline_withdrawals)/NULLIF(m.baseline_withdrawals,0),2) AS withdrawal_growth_since_2021_pct,
 CASE WHEN m.geography_level='province' AND m.deaths_per_million IS NOT NULL THEN DENSE_RANK() OVER(PARTITION BY m.reporting_year,m.geography_level ORDER BY m.deaths_per_million DESC) END AS death_burden_rank,
 CASE WHEN m.geography_level='province' AND m.combined_outcomes_per_million IS NOT NULL THEN DENSE_RANK() OVER(PARTITION BY m.reporting_year,m.geography_level ORDER BY m.combined_outcomes_per_million DESC) END AS combined_outcome_burden_rank
FROM trends m JOIN benchmark b ON m.reporting_year=b.reporting_year;

-- D01 | Canadian mortality
CREATE OR REPLACE VIEW vw_canadian_waitlist_mortality_trends AS
WITH metrics AS (SELECT reporting_year,population,waitlist_deaths,1000000.0*waitlist_deaths/NULLIF(population,0) AS rate FROM vw_provincial_waitlist_outcomes WHERE geography_level='national'),
trends AS (SELECT metrics.*,LAG(waitlist_deaths) OVER(ORDER BY reporting_year) AS prev,FIRST_VALUE(waitlist_deaths) OVER(ORDER BY reporting_year) AS base,FIRST_VALUE(rate) OVER(ORDER BY reporting_year) AS base_rate FROM metrics)
SELECT reporting_year,population,waitlist_deaths,ROUND(rate,2) AS deaths_per_million_population,
waitlist_deaths-prev AS annual_death_count_change,ROUND(100.0*(waitlist_deaths-prev)/NULLIF(prev,0),2) AS annual_change_pct,
ROUND(100.0*(waitlist_deaths-base)/NULLIF(base,0),2) AS death_count_growth_since_2021_pct,
ROUND(100.0*(rate-base_rate)/NULLIF(base_rate,0),2) AS population_adjusted_growth_since_2021_pct,
SUM(waitlist_deaths) OVER(ORDER BY reporting_year) AS cumulative_waitlist_deaths FROM trends;

-- D02 | Canadian withdrawals
CREATE OR REPLACE VIEW vw_canadian_waitlist_withdrawal_trends AS
WITH metrics AS (SELECT reporting_year,population,waitlist_deaths,waitlist_withdrawals,combined_reported_outcomes,1000000.0*waitlist_withdrawals/NULLIF(population,0) AS rate,1000000.0*combined_reported_outcomes/NULLIF(population,0) AS combined_rate FROM vw_provincial_waitlist_outcomes WHERE geography_level='national'),
trends AS (SELECT metrics.*,LAG(waitlist_withdrawals) OVER(ORDER BY reporting_year) AS prev,FIRST_VALUE(waitlist_withdrawals) OVER(ORDER BY reporting_year) AS base,FIRST_VALUE(combined_reported_outcomes) OVER(ORDER BY reporting_year) AS base_combined,FIRST_VALUE(rate) OVER(ORDER BY reporting_year) AS base_rate FROM metrics)
SELECT reporting_year,population,waitlist_deaths,waitlist_withdrawals,combined_reported_outcomes,ROUND(rate,2) AS withdrawals_per_million,ROUND(combined_rate,2) AS combined_outcomes_per_million,
ROUND(100.0*waitlist_deaths/NULLIF(combined_reported_outcomes,0),2) AS death_share_pct,
ROUND(100.0*waitlist_withdrawals/NULLIF(combined_reported_outcomes,0),2) AS withdrawal_share_pct,
ROUND(1.0*waitlist_withdrawals/NULLIF(waitlist_deaths,0),2) AS withdrawal_to_death_ratio,
ROUND(100.0*(waitlist_withdrawals-prev)/NULLIF(prev,0),2) AS annual_withdrawal_change_pct,
ROUND(100.0*(waitlist_withdrawals-base)/NULLIF(base,0),2) AS withdrawal_growth_since_2021_pct,
ROUND(100.0*(combined_reported_outcomes-base_combined)/NULLIF(base_combined,0),2) AS combined_outcome_growth_since_2021_pct,
ROUND(100.0*(rate-base_rate)/NULLIF(base_rate,0),2) AS population_adjusted_withdrawal_growth_pct,
SUM(waitlist_withdrawals) OVER(ORDER BY reporting_year) AS cumulative_withdrawals FROM trends;

-- D04 | US removal composition
CREATE OR REPLACE VIEW vw_us_waitlist_removal_composition AS
WITH outcomes AS (
 SELECT p.reporting_year,o.outcome_code,o.outcome_name,SUM(f.outcome_count) AS removal_count
 FROM fact_waitlist_outcome f JOIN dim_source s USING(source_id) JOIN dim_period p USING(period_id)
 JOIN dim_geography g USING(geography_id) JOIN dim_age_group a USING(age_group_id) JOIN dim_outcome o USING(outcome_id) JOIN dim_value_status v USING(value_status_id)
 WHERE s.dataset_id='USA_03' AND p.reporting_year BETWEEN 2021 AND 2025 AND g.country_code='USA' AND g.geography_level='national' AND a.age_granularity='broad' AND v.status_code='reported'
 GROUP BY p.reporting_year,o.outcome_code,o.outcome_name
), totals AS (SELECT outcomes.*,SUM(removal_count) OVER(PARTITION BY reporting_year) AS total_removals FROM outcomes),
metrics AS (SELECT totals.*,100.0*removal_count/NULLIF(total_removals,0) AS share_pct FROM totals),
trends AS (SELECT metrics.*,MAX(CASE WHEN reporting_year=2021 THEN removal_count END) OVER(PARTITION BY outcome_code) AS base_count,MAX(CASE WHEN reporting_year=2021 THEN share_pct END) OVER(PARTITION BY outcome_code) AS base_share FROM metrics)
SELECT reporting_year,outcome_code,outcome_name,removal_count,total_removals,ROUND(share_pct,2) AS removal_share_pct,
ROUND(100.0*(removal_count-base_count)/NULLIF(base_count,0),2) AS removal_growth_since_2021_pct,
ROUND(share_pct-base_share,2) AS share_change_since_2021_pp,DENSE_RANK() OVER(PARTITION BY reporting_year ORDER BY removal_count DESC) AS annual_removal_reason_rank FROM trends;

-- D05 | US clinical removals
CREATE OR REPLACE VIEW vw_us_mortality_clinical_deterioration AS
WITH outcomes AS (SELECT reporting_year,SUM(removal_count) AS total_removals,SUM(CASE WHEN outcome_code='usa_died' THEN removal_count END) AS waitlist_deaths,SUM(CASE WHEN outcome_code='usa_too_sick_to_transplant' THEN removal_count END) AS too_sick_removals FROM vw_us_waitlist_removal_composition GROUP BY reporting_year),
population AS (SELECT p.reporting_year,SUM(f.population_count) AS population FROM fact_population f JOIN dim_source s USING(source_id) JOIN dim_period p USING(period_id) JOIN dim_geography g USING(geography_id) JOIN dim_value_status v USING(value_status_id) WHERE s.dataset_id='USA_06' AND p.reporting_year BETWEEN 2021 AND 2025 AND g.country_code='USA' AND g.geography_level='national' AND v.status_code='reported' GROUP BY p.reporting_year),
metrics AS (SELECT o.*,p.population,waitlist_deaths+too_sick_removals AS combined_clinical_removals,1000000.0*waitlist_deaths/NULLIF(p.population,0) AS deaths_rate,1000000.0*too_sick_removals/NULLIF(p.population,0) AS sick_rate,1000000.0*(waitlist_deaths+too_sick_removals)/NULLIF(p.population,0) AS combined_rate FROM outcomes o LEFT JOIN population p USING(reporting_year)),
trends AS (SELECT metrics.*,FIRST_VALUE(waitlist_deaths) OVER(ORDER BY reporting_year) AS bd,FIRST_VALUE(too_sick_removals) OVER(ORDER BY reporting_year) AS bs,FIRST_VALUE(combined_clinical_removals) OVER(ORDER BY reporting_year) AS bc,FIRST_VALUE(combined_rate) OVER(ORDER BY reporting_year) AS br FROM metrics)
SELECT reporting_year,population,total_removals,waitlist_deaths,too_sick_removals,combined_clinical_removals,ROUND(deaths_rate,2) AS deaths_per_million,ROUND(sick_rate,2) AS too_sick_per_million,ROUND(combined_rate,2) AS combined_clinical_per_million,
ROUND(100.0*waitlist_deaths/NULLIF(total_removals,0),2) AS death_share_of_removals_pct,ROUND(100.0*too_sick_removals/NULLIF(total_removals,0),2) AS too_sick_share_of_removals_pct,ROUND(100.0*combined_clinical_removals/NULLIF(total_removals,0),2) AS combined_clinical_share_pct,
ROUND(1.0*too_sick_removals/NULLIF(waitlist_deaths,0),2) AS too_sick_to_death_ratio,ROUND(100.0*too_sick_removals/NULLIF(combined_clinical_removals,0),2) AS too_sick_share_of_clinical_removals_pct,
ROUND(100.0*(waitlist_deaths-bd)/NULLIF(bd,0),2) AS death_growth_since_2021_pct,ROUND(100.0*(too_sick_removals-bs)/NULLIF(bs,0),2) AS too_sick_growth_since_2021_pct,ROUND(100.0*(combined_clinical_removals-bc)/NULLIF(bc,0),2) AS combined_growth_since_2021_pct,ROUND(100.0*(combined_rate-br)/NULLIF(br,0),2) AS population_adjusted_combined_growth_pct,SUM(combined_clinical_removals) OVER(ORDER BY reporting_year) AS cumulative_clinical_removals FROM trends;

-- D06 | Comparative mortality
CREATE OR REPLACE VIEW vw_comparative_waitlist_mortality AS
WITH deaths AS (SELECT reporting_year,'CAN' AS country_code,population,waitlist_deaths AS reported_deaths FROM vw_canadian_waitlist_mortality_trends UNION ALL SELECT reporting_year,'USA',population,waitlist_deaths FROM vw_us_mortality_clinical_deterioration),
metrics AS (SELECT deaths.*,1000000.0*reported_deaths/NULLIF(population,0) AS rate FROM deaths),
trends AS (SELECT metrics.*,LAG(reported_deaths) OVER(PARTITION BY country_code ORDER BY reporting_year) AS prev,FIRST_VALUE(reported_deaths) OVER(PARTITION BY country_code ORDER BY reporting_year) AS base,FIRST_VALUE(rate) OVER(PARTITION BY country_code ORDER BY reporting_year) AS base_rate FROM metrics)
SELECT reporting_year,country_code,population,reported_deaths,CASE WHEN country_code='CAN' THEN 'Reported waitlist deaths' ELSE 'Death-related registration removals' END AS reporting_basis,ROUND(rate,2) AS reported_deaths_per_million,
ROUND(100.0*(reported_deaths-prev)/NULLIF(prev,0),2) AS annual_change_pct,ROUND(100.0*(reported_deaths-base)/NULLIF(base,0),2) AS death_count_growth_since_2021_pct,ROUND(100.0*(rate-base_rate)/NULLIF(base_rate,0),2) AS population_adjusted_growth_pct,ROUND(100.0*reported_deaths/NULLIF(base,0),2) AS death_count_index,ROUND(100.0*rate/NULLIF(base_rate,0),2) AS population_adjusted_death_index FROM trends;

-- D08 | Geographic durations (suppression retained)
CREATE OR REPLACE VIEW vw_provincial_waiting_time_disparities AS
WITH durations AS (
 SELECT p.reporting_year,g.geography_name,g.geography_level,
 CASE WHEN g.geography_level='national' THEN 'Excludes Quebec' WHEN SUM(CASE WHEN v.status_code='suppressed' THEN 1 ELSE 0 END)>0 THEN 'Partial data coverage' ELSE 'Complete data coverage' END AS data_coverage,
 MAX(CASE WHEN d.donor_type_code='deceased' AND v.status_code='reported' THEN f.median_duration_days END) AS deceased_donor_median_days,
 MAX(CASE WHEN d.donor_type_code='living' AND v.status_code='reported' THEN f.median_duration_days END) AS living_donor_median_days,
 MAX(CASE WHEN d.donor_type_code='deceased' THEN v.status_code END) AS deceased_duration_status,
 MAX(CASE WHEN d.donor_type_code='living' THEN v.status_code END) AS living_duration_status
 FROM fact_wait_duration f JOIN dim_source s USING(source_id) JOIN dim_period p USING(period_id) JOIN dim_geography g USING(geography_id) JOIN dim_donor_type d USING(donor_type_id) JOIN dim_value_status v USING(value_status_id)
 WHERE s.dataset_id='CAN_09' AND p.reporting_year BETWEEN 2021 AND 2024 AND g.country_code='CAN' AND g.geography_level IN ('national','province')
 GROUP BY p.reporting_year,g.geography_name,g.geography_level
), benchmark AS (SELECT reporting_year,deceased_donor_median_days AS nd,living_donor_median_days AS nl FROM durations WHERE geography_level='national'),
trends AS (SELECT durations.*,MAX(CASE WHEN reporting_year=2021 THEN deceased_donor_median_days END) OVER(PARTITION BY geography_name,geography_level) AS bd,MAX(CASE WHEN reporting_year=2021 THEN living_donor_median_days END) OVER(PARTITION BY geography_name,geography_level) AS bl FROM durations)
SELECT t.reporting_year,t.geography_name,t.geography_level,t.data_coverage,t.deceased_donor_median_days,t.living_donor_median_days,t.deceased_duration_status,t.living_duration_status,
ROUND(t.deceased_donor_median_days/365.25,2) AS deceased_donor_median_years,ROUND(t.living_donor_median_days/365.25,2) AS living_donor_median_years,
t.deceased_donor_median_days-t.living_donor_median_days AS median_duration_gap_days,
ROUND(100.0*(t.deceased_donor_median_days-t.living_donor_median_days)/NULLIF(t.deceased_donor_median_days,0),2) AS living_donor_shorter_duration_pct,
ROUND(100.0*t.deceased_donor_median_days/NULLIF(b.nd,0),2) AS deceased_duration_index,ROUND(100.0*t.living_donor_median_days/NULLIF(b.nl,0),2) AS living_duration_index,
t.deceased_donor_median_days-b.nd AS deceased_days_above_national,t.living_donor_median_days-b.nl AS living_days_above_national,
ROUND(100.0*(t.deceased_donor_median_days-t.bd)/NULLIF(t.bd,0),2) AS deceased_growth_since_2021_pct,ROUND(100.0*(t.living_donor_median_days-t.bl)/NULLIF(t.bl,0),2) AS living_growth_since_2021_pct,
CASE WHEN t.geography_level='province' AND t.deceased_donor_median_days IS NOT NULL THEN DENSE_RANK() OVER(PARTITION BY t.reporting_year,t.geography_level ORDER BY t.deceased_donor_median_days DESC) END AS deceased_duration_rank,
CASE WHEN t.geography_level='province' AND t.living_donor_median_days IS NOT NULL THEN DENSE_RANK() OVER(PARTITION BY t.reporting_year,t.geography_level ORDER BY t.living_donor_median_days DESC) END AS living_duration_rank
FROM trends t JOIN benchmark b USING(reporting_year);

-- D07 | National durations (original source coverage label)
CREATE OR REPLACE VIEW vw_canadian_dialysis_to_transplant_duration AS
WITH durations AS (
 SELECT p.reporting_year,g.geography_name,f.data_coverage,
 MAX(CASE WHEN d.donor_type_code='deceased' THEN f.median_duration_days END) AS deceased_donor_median_days,
 MAX(CASE WHEN d.donor_type_code='living' THEN f.median_duration_days END) AS living_donor_median_days
 FROM fact_wait_duration f JOIN dim_source s USING(source_id) JOIN dim_period p USING(period_id) JOIN dim_geography g USING(geography_id) JOIN dim_donor_type d USING(donor_type_id) JOIN dim_value_status v USING(value_status_id)
 WHERE s.dataset_id='CAN_09' AND p.reporting_year BETWEEN 2021 AND 2024 AND g.country_code='CAN' AND g.geography_level='national' AND v.status_code='reported'
 GROUP BY p.reporting_year,g.geography_name,f.data_coverage
), trends AS (SELECT durations.*,LAG(deceased_donor_median_days) OVER(ORDER BY reporting_year) AS pd,LAG(living_donor_median_days) OVER(ORDER BY reporting_year) AS pl,FIRST_VALUE(deceased_donor_median_days) OVER(ORDER BY reporting_year) AS bd,FIRST_VALUE(living_donor_median_days) OVER(ORDER BY reporting_year) AS bl FROM durations)
SELECT reporting_year,geography_name,data_coverage,deceased_donor_median_days,living_donor_median_days,
ROUND(deceased_donor_median_days/365.25,2) AS deceased_donor_median_years,ROUND(living_donor_median_days/365.25,2) AS living_donor_median_years,
deceased_donor_median_days-living_donor_median_days AS median_duration_gap_days,ROUND((deceased_donor_median_days-living_donor_median_days)/365.25,2) AS median_duration_gap_years,
ROUND(1.0*deceased_donor_median_days/NULLIF(living_donor_median_days,0),2) AS deceased_to_living_duration_ratio,
ROUND(100.0*(deceased_donor_median_days-living_donor_median_days)/NULLIF(deceased_donor_median_days,0),2) AS living_donor_shorter_duration_pct,
ROUND(100.0*(deceased_donor_median_days-pd)/NULLIF(pd,0),2) AS deceased_duration_annual_change_pct,ROUND(100.0*(living_donor_median_days-pl)/NULLIF(pl,0),2) AS living_duration_annual_change_pct,
ROUND(100.0*(deceased_donor_median_days-bd)/NULLIF(bd,0),2) AS deceased_duration_growth_since_2021_pct,ROUND(100.0*(living_donor_median_days-bl)/NULLIF(bl,0),2) AS living_duration_growth_since_2021_pct FROM trends;

-- D09 | Status at transplantation
CREATE OR REPLACE VIEW vw_us_waitlist_status_at_transplantation AS
WITH status_counts AS (
 SELECT p.reporting_year,w.status_code,w.status_name,SUM(f.transplant_count) AS transplant_count
 FROM fact_status_at_transplant f JOIN dim_source s USING(source_id) JOIN dim_period p USING(period_id) JOIN dim_geography g USING(geography_id) JOIN dim_age_group a USING(age_group_id) JOIN dim_waitlist_status w USING(status_id) JOIN dim_value_status v USING(value_status_id)
 WHERE s.dataset_id='USA_04' AND p.reporting_year BETWEEN 2021 AND 2025 AND g.country_code='USA' AND g.geography_level='national' AND a.age_granularity IN ('broad','not_reported') AND v.status_code='reported'
 GROUP BY p.reporting_year,w.status_code,w.status_name
), totals AS (SELECT status_counts.*,SUM(transplant_count) OVER(PARTITION BY reporting_year) AS total_transplants FROM status_counts),
metrics AS (SELECT totals.*,100.0*transplant_count/NULLIF(total_transplants,0) AS share_pct FROM totals),
trends AS (SELECT metrics.*,LAG(transplant_count) OVER(PARTITION BY status_code ORDER BY reporting_year) AS prev,MAX(CASE WHEN reporting_year=2021 THEN transplant_count END) OVER(PARTITION BY status_code) AS base_count,MAX(CASE WHEN reporting_year=2021 THEN share_pct END) OVER(PARTITION BY status_code) AS base_share FROM metrics)
SELECT reporting_year,status_code,status_name,transplant_count,total_transplants,ROUND(share_pct,2) AS status_share_pct,transplant_count-prev AS annual_count_change,
ROUND(100.0*(transplant_count-prev)/NULLIF(prev,0),2) AS annual_growth_pct,ROUND(100.0*(transplant_count-base_count)/NULLIF(base_count,0),2) AS growth_since_2021_pct,ROUND(share_pct-base_share,2) AS share_change_since_2021_pp,SUM(transplant_count) OVER(PARTITION BY status_code ORDER BY reporting_year) AS cumulative_transplants_by_status FROM trends;

-- D10 | Integrated outcomes; explicit withdrawal code inherited from D03
CREATE OR REPLACE VIEW vw_integrated_patient_outcome_indicators AS
WITH population AS (
 SELECT p.reporting_year,g.country_code,SUM(f.population_count) AS population
 FROM fact_population f JOIN dim_source s USING(source_id) JOIN dim_period p USING(period_id) JOIN dim_geography g USING(geography_id) JOIN dim_value_status v USING(value_status_id)
 WHERE p.reporting_year BETWEEN 2021 AND 2025 AND g.geography_level='national' AND v.status_code='reported' AND ((g.country_code='CAN' AND s.dataset_id='CAN_12') OR (g.country_code='USA' AND s.dataset_id='USA_06')) GROUP BY p.reporting_year,g.country_code
), us_status AS (SELECT reporting_year,SUM(transplant_count) AS total_transplants,SUM(CASE WHEN status_code='temporarily_inactive' THEN transplant_count ELSE 0 END) AS inactive_count FROM vw_us_waitlist_status_at_transplantation GROUP BY reporting_year)
SELECT p.reporting_year,p.country_code,p.population,d.reported_deaths,d.reported_deaths_per_million,d.population_adjusted_death_index,
c.waitlist_withdrawals AS canadian_withdrawals,c.withdrawals_per_million AS canadian_withdrawals_per_million,
u.too_sick_removals AS us_too_sick_removals,u.too_sick_per_million AS us_too_sick_per_million,u.total_removals AS us_total_removals,u.combined_clinical_removals AS us_combined_clinical_removals,u.combined_clinical_share_pct AS us_clinical_removal_share_pct,
w.deceased_donor_median_days AS canadian_deceased_median_days,w.living_donor_median_days AS canadian_living_median_days,w.median_duration_gap_days AS canadian_duration_gap_days,
t.total_transplants AS us_status_total_transplants,t.inactive_count AS us_inactive_classified_transplants,ROUND(100.0*t.inactive_count/NULLIF(t.total_transplants,0),2) AS us_inactive_transplant_share_pct,
CASE WHEN p.country_code='CAN' THEN 'Reported waitlist deaths' ELSE 'Death-related registration removals' END AS death_reporting_basis,
CASE WHEN p.country_code='CAN' AND w.deceased_donor_median_days IS NOT NULL THEN 'Excludes Quebec' WHEN p.country_code='CAN' THEN 'Duration data unavailable' ELSE 'Not applicable' END AS duration_data_coverage
FROM population p LEFT JOIN vw_comparative_waitlist_mortality d ON p.reporting_year=d.reporting_year AND p.country_code=d.country_code
LEFT JOIN vw_canadian_waitlist_withdrawal_trends c ON p.reporting_year=c.reporting_year AND p.country_code='CAN'
LEFT JOIN vw_us_mortality_clinical_deterioration u ON p.reporting_year=u.reporting_year AND p.country_code='USA'
LEFT JOIN vw_canadian_dialysis_to_transplant_duration w ON p.reporting_year=w.reporting_year AND p.country_code='CAN'
LEFT JOIN us_status t ON p.reporting_year=t.reporting_year AND p.country_code='USA';

/* Validation: 13 result grids. */
-- 1. Inventory
SHOW FULL TABLES WHERE Table_type='VIEW';

-- 2. Expected row counts
WITH validation AS (
SELECT 'vw_canadian_waitlist_mortality_trends' AS view_name,5 AS expected_rows,COUNT(*) AS actual_rows FROM vw_canadian_waitlist_mortality_trends
UNION ALL
SELECT 'vw_canadian_waitlist_withdrawal_trends' AS view_name,5 AS expected_rows,COUNT(*) AS actual_rows FROM vw_canadian_waitlist_withdrawal_trends
UNION ALL
SELECT 'vw_provincial_waitlist_outcomes' AS view_name,40 AS expected_rows,COUNT(*) AS actual_rows FROM vw_provincial_waitlist_outcomes
UNION ALL
SELECT 'vw_us_waitlist_removal_composition' AS view_name,70 AS expected_rows,COUNT(*) AS actual_rows FROM vw_us_waitlist_removal_composition
UNION ALL
SELECT 'vw_us_mortality_clinical_deterioration' AS view_name,5 AS expected_rows,COUNT(*) AS actual_rows FROM vw_us_mortality_clinical_deterioration
UNION ALL
SELECT 'vw_comparative_waitlist_mortality' AS view_name,10 AS expected_rows,COUNT(*) AS actual_rows FROM vw_comparative_waitlist_mortality
UNION ALL
SELECT 'vw_canadian_dialysis_to_transplant_duration' AS view_name,4 AS expected_rows,COUNT(*) AS actual_rows FROM vw_canadian_dialysis_to_transplant_duration
UNION ALL
SELECT 'vw_provincial_waiting_time_disparities' AS view_name,28 AS expected_rows,COUNT(*) AS actual_rows FROM vw_provincial_waiting_time_disparities
UNION ALL
SELECT 'vw_us_waitlist_status_at_transplantation' AS view_name,15 AS expected_rows,COUNT(*) AS actual_rows FROM vw_us_waitlist_status_at_transplantation
UNION ALL
SELECT 'vw_integrated_patient_outcome_indicators' AS view_name,10 AS expected_rows,COUNT(*) AS actual_rows FROM vw_integrated_patient_outcome_indicators
) SELECT *,CASE WHEN expected_rows=actual_rows THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM validation;
-- 3. Canadian annual controls (previously verified counts)
WITH expected AS (SELECT 2021 AS reporting_year,103 AS deaths,177 AS withdrawals UNION ALL SELECT 2022,113,218 UNION ALL SELECT 2023,87,232 UNION ALL SELECT 2024,80,255 UNION ALL SELECT 2025,74,216)
SELECT e.*,d.waitlist_deaths,w.waitlist_withdrawals,i.reported_deaths,i.canadian_withdrawals,CASE WHEN e.deaths=d.waitlist_deaths AND e.withdrawals=w.waitlist_withdrawals AND e.deaths=i.reported_deaths AND e.withdrawals=i.canadian_withdrawals AND w.combined_reported_outcomes=e.deaths+e.withdrawals THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM expected e LEFT JOIN vw_canadian_waitlist_mortality_trends d USING(reporting_year) LEFT JOIN vw_canadian_waitlist_withdrawal_trends w USING(reporting_year) LEFT JOIN vw_integrated_patient_outcome_indicators i ON e.reporting_year=i.reporting_year AND i.country_code='CAN' ORDER BY e.reporting_year;
-- 4. Cumulative controls
WITH validation AS (
SELECT 'Canadian deaths' AS indicator,457 AS expected_total,SUM(waitlist_deaths) AS actual_total FROM vw_canadian_waitlist_mortality_trends
UNION ALL SELECT 'Canadian withdrawals',1098,SUM(waitlist_withdrawals) FROM vw_canadian_waitlist_withdrawal_trends
UNION ALL SELECT 'US removals',232218,SUM(removal_count) FROM vw_us_waitlist_removal_composition
UNION ALL SELECT 'US deaths',21441,SUM(waitlist_deaths) FROM vw_us_mortality_clinical_deterioration
UNION ALL SELECT 'US too sick',23018,SUM(too_sick_removals) FROM vw_us_mortality_clinical_deterioration
UNION ALL SELECT 'US clinical removals',44459,SUM(combined_clinical_removals) FROM vw_us_mortality_clinical_deterioration
UNION ALL SELECT 'US status transplants',132836,SUM(transplant_count) FROM vw_us_waitlist_status_at_transplantation)
SELECT *,CASE WHEN expected_total=actual_total THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM validation;
-- 5. Provincial reconciliation
WITH provincial AS (SELECT reporting_year,COUNT(*) AS province_count,SUM(waitlist_deaths) AS provincial_deaths,SUM(waitlist_withdrawals) AS provincial_withdrawals FROM vw_provincial_waitlist_outcomes WHERE geography_level='province' GROUP BY reporting_year)
SELECT n.reporting_year,p.province_count,n.waitlist_deaths,p.provincial_deaths,n.waitlist_withdrawals,p.provincial_withdrawals,CASE WHEN p.province_count=7 AND n.waitlist_deaths=p.provincial_deaths AND n.waitlist_withdrawals=p.provincial_withdrawals THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM vw_provincial_waitlist_outcomes n LEFT JOIN provincial p USING(reporting_year) WHERE n.geography_level='national' ORDER BY n.reporting_year;
-- 6. US annual controls
WITH expected AS (SELECT 2021 AS reporting_year,43490 AS removals,5362 AS deaths,4037 AS too_sick UNION ALL SELECT 2022,45252,4720,4497 UNION ALL SELECT 2023,47485,4041,4812 UNION ALL SELECT 2024,48037,3824,4853 UNION ALL SELECT 2025,47954,3494,4819)
SELECT e.*,c.total_removals,c.waitlist_deaths,c.too_sick_removals,c.combined_clinical_removals,CASE WHEN e.removals=c.total_removals AND e.deaths=c.waitlist_deaths AND e.too_sick=c.too_sick_removals AND c.combined_clinical_removals=e.deaths+e.too_sick THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM expected e LEFT JOIN vw_us_mortality_clinical_deterioration c USING(reporting_year) ORDER BY e.reporting_year;
-- 7. Comparative mortality and integrated coverage
SELECT d.reporting_year,d.country_code,d.reported_deaths,i.reported_deaths AS integrated_deaths,d.reported_deaths_per_million,i.reported_deaths_per_million AS integrated_rate,d.population_adjusted_death_index,i.population_adjusted_death_index AS integrated_index,CASE WHEN d.reported_deaths=i.reported_deaths AND d.reported_deaths_per_million=i.reported_deaths_per_million AND d.population_adjusted_death_index=i.population_adjusted_death_index AND d.population=i.population THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM vw_comparative_waitlist_mortality d LEFT JOIN vw_integrated_patient_outcome_indicators i USING(reporting_year,country_code) ORDER BY d.reporting_year,d.country_code;
-- 8. Duration reconciliation and historical controls
WITH expected AS (SELECT 2021 AS reporting_year,1217 AS deceased_days,636 AS living_days UNION ALL SELECT 2022,1254,566 UNION ALL SELECT 2023,1245,520 UNION ALL SELECT 2024,1351,549)
SELECT e.*,d.deceased_donor_median_days,d.living_donor_median_days,i.canadian_duration_gap_days,CASE WHEN e.deceased_days=d.deceased_donor_median_days AND e.living_days=d.living_donor_median_days AND e.deceased_days=p.deceased_donor_median_days AND e.living_days=p.living_donor_median_days AND e.deceased_days=i.canadian_deceased_median_days AND e.living_days=i.canadian_living_median_days AND i.canadian_duration_gap_days=e.deceased_days-e.living_days AND i.duration_data_coverage='Excludes Quebec' THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM expected e LEFT JOIN vw_canadian_dialysis_to_transplant_duration d USING(reporting_year) LEFT JOIN vw_provincial_waiting_time_disparities p ON e.reporting_year=p.reporting_year AND p.geography_level='national' LEFT JOIN vw_integrated_patient_outcome_indicators i ON e.reporting_year=i.reporting_year AND i.country_code='CAN' ORDER BY e.reporting_year;
-- 9. Suppression audit
WITH audit AS (SELECT COUNT(*) AS total_rows,SUM(living_duration_status='suppressed') AS suppressed_living_rows,SUM(CASE WHEN living_duration_status='suppressed' AND living_donor_median_days IS NOT NULL THEN 1 ELSE 0 END) AS invalid_suppressed_values,SUM(CASE WHEN living_duration_status='suppressed' AND median_duration_gap_days IS NOT NULL THEN 1 ELSE 0 END) AS invalid_duration_gaps FROM vw_provincial_waiting_time_disparities)
SELECT *,CASE WHEN total_rows=28 AND suppressed_living_rows=8 AND invalid_suppressed_values=0 AND invalid_duration_gaps=0 THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM audit;
-- 10. Status counts vs F02 and integrated view
WITH status_totals AS (SELECT reporting_year,SUM(transplant_count) AS status_total,MAX(total_transplants) AS reported_total,SUM(CASE WHEN status_code='temporarily_inactive' THEN transplant_count ELSE 0 END) AS inactive_transplants FROM vw_us_waitlist_status_at_transplantation GROUP BY reporting_year)
SELECT s.*,t.total_transplants AS transplantation_view_total,i.us_inactive_classified_transplants,CASE WHEN s.status_total=s.reported_total AND s.status_total=t.total_transplants AND s.status_total=i.us_status_total_transplants AND s.inactive_transplants=i.us_inactive_classified_transplants THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM status_totals s LEFT JOIN vw_comparative_transplant_trends t ON s.reporting_year=t.reporting_year AND t.country_code='USA' LEFT JOIN vw_integrated_patient_outcome_indicators i ON s.reporting_year=i.reporting_year AND i.country_code='USA' ORDER BY s.reporting_year;
-- 11. Unavailable 2025 duration
SELECT reporting_year,country_code,canadian_deceased_median_days,canadian_living_median_days,canadian_duration_gap_days,duration_data_coverage,CASE WHEN canadian_deceased_median_days IS NULL AND canadian_living_median_days IS NULL AND canadian_duration_gap_days IS NULL AND duration_data_coverage='Duration data unavailable' THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM vw_integrated_patient_outcome_indicators WHERE reporting_year=2025 AND country_code='CAN';
-- 12. Country-specific NULLs
WITH audit AS (SELECT COUNT(*) AS total_rows,SUM(CASE WHEN country_code='CAN' AND (us_too_sick_removals IS NOT NULL OR us_total_removals IS NOT NULL OR us_status_total_transplants IS NOT NULL OR us_inactive_classified_transplants IS NOT NULL OR us_combined_clinical_removals IS NOT NULL OR us_clinical_removal_share_pct IS NOT NULL OR us_too_sick_per_million IS NOT NULL OR us_inactive_transplant_share_pct IS NOT NULL) THEN 1 ELSE 0 END) AS invalid_canadian_rows,SUM(CASE WHEN country_code='USA' AND (canadian_withdrawals IS NOT NULL OR canadian_withdrawals_per_million IS NOT NULL OR canadian_deceased_median_days IS NOT NULL OR canadian_living_median_days IS NOT NULL OR canadian_duration_gap_days IS NOT NULL) THEN 1 ELSE 0 END) AS invalid_us_rows FROM vw_integrated_patient_outcome_indicators)
SELECT *,CASE WHEN total_rows=10 AND invalid_canadian_rows=0 AND invalid_us_rows=0 THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM audit;
-- 13. Final inventory
SELECT 37 AS expected_views,COUNT(*) AS actual_views,CASE WHEN COUNT(*)=37 THEN 'PASS' ELSE 'REVIEW' END AS validation_status FROM information_schema.VIEWS WHERE TABLE_SCHEMA='kidney_transplant_analytics';
