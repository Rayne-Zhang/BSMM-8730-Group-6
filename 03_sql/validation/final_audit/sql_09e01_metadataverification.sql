
/* SQL-09E01 | Metadata Verification
   Purpose: Confirm demand dataset and dimension codes.
*/

USE kidney_transplant_analytics;

-- 1. Canadian waitlist snapshot classifications
SELECT DISTINCT
    s.dataset_id,
    o.organ_type_code,
    a.age_granularity,
    w.status_code

FROM fact_waitlist_snapshot f
JOIN dim_source s USING (source_id)
JOIN dim_geography g USING (geography_id)
JOIN dim_organ_type o USING (organ_type_id)
JOIN dim_age_group a USING (age_group_id)
JOIN dim_waitlist_status w USING (status_id)

WHERE g.country_code = 'CAN'
    AND g.geography_level = 'national'

ORDER BY 1, 2, 3, 4;

-- 2. US waitlist addition classifications
SELECT DISTINCT
    s.dataset_id,
    o.organ_type_code,
    a.age_granularity

FROM fact_waitlist_addition f
JOIN dim_source s USING (source_id)
JOIN dim_geography g USING (geography_id)
JOIN dim_organ_type o USING (organ_type_id)
JOIN dim_age_group a USING (age_group_id)

WHERE g.country_code = 'USA'
    AND g.geography_level = 'national'

ORDER BY 1, 2, 3;
