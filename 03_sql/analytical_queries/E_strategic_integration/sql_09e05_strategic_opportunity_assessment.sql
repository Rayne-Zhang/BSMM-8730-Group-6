
/* =========================================================
   SQL-09E05 | Strategic Opportunity Assessment
   Purpose: Consolidate validated strategic evidence.
   Period: 2021-2025
   Sources: Validated SQL-09 analytical queries.
   Scope: Canadian transplantation improvement opportunities.
   Note: Curated evidence register, not dynamic aggregation.
   ========================================================= */

USE kidney_transplant_analytics;

-- 1. Consolidate validated evidence
WITH evidence AS (

    SELECT
        'P01' AS pillar_id,
        'DCC transplantation' AS strategic_pillar,
        'Contribution to international rate gap' AS indicator,
        '2025' AS reporting_period,
        43.70 AS indicator_value,
        'Percent' AS measurement_unit,
        'E02' AS source_query

    UNION ALL SELECT
        'P01', 'DCC transplantation',
        'Illustrative additional transplants at US rate',
        '2025', 651.67, 'Transplants', 'E02'

    UNION ALL SELECT
        'P01', 'DCC transplantation',
        'Canadian rate relative to US rate',
        '2025', 45.18, 'Percent', 'E02'

    UNION ALL SELECT
        'P01', 'DCC transplantation',
        'Increase in international rate gap',
        '2021-2025', 8.15,
        'Transplants per million', 'E02'

    UNION ALL SELECT
        'P02', 'Living donation',
        'Population-adjusted activity growth',
        '2021-2025', -8.01, 'Percent', 'E04'

    UNION ALL SELECT
        'P02', 'Living donation',
        'Deceased versus living median duration gap',
        '2024', 802.00, 'Days', 'D07'

    UNION ALL SELECT
        'P02', 'Living donation',
        'Illustrative additional transplants at US rate',
        '2025', 291.80, 'Transplants', 'E02'

    UNION ALL SELECT
        'P02', 'Living donation',
        'Pediatric living donor transplantation growth',
        '2021-2025', -64.71, 'Percent', 'B08'

    UNION ALL SELECT
        'P03', 'Geographic disparities',
        'Nova Scotia versus Saskatchewan activity ratio',
        '2025', 4.48, 'Ratio', 'B07'

    UNION ALL SELECT
        'P03', 'Geographic disparities',
        'Saskatchewan transplantation activity index',
        '2024', 49.75, 'Index', 'E03'

    UNION ALL SELECT
        'P03', 'Geographic disparities',
        'Nova Scotia transplantation activity index',
        '2024', 288.73, 'Index', 'E03'

    UNION ALL SELECT
        'P03', 'Geographic disparities',
        'Manitoba reported death burden index',
        '2024', 587.63, 'Index', 'E03'

    UNION ALL SELECT
        'P04', 'Healthcare capacity alignment',
        'Manitoba active waitlist per nephrologist index',
        '2024', 165.22, 'Index', 'C07'

    UNION ALL SELECT
        'P04', 'Healthcare capacity alignment',
        'Ontario active waitlist per program index',
        '2024', 131.67, 'Index', 'C07'

    UNION ALL SELECT
        'P04', 'Healthcare capacity alignment',
        'Canadian nephrology workforce density growth',
        '2021-2024', 2.02, 'Percent', 'C01'

    UNION ALL SELECT
        'P04', 'Healthcare capacity alignment',
        'Population-adjusted demand-supply growth gap',
        '2021-2025', 12.08,
        'Percentage points', 'E01'

    UNION ALL SELECT
        'P05', 'Patient outcome monitoring',
        'Population-adjusted reported death growth',
        '2021-2025', -34.04, 'Percent', 'E04'

    UNION ALL SELECT
        'P05', 'Patient outcome monitoring',
        'Population-adjusted withdrawal growth',
        '2021-2025', 12.04, 'Percent', 'E04'

    UNION ALL SELECT
        'P05', 'Patient outcome monitoring',
        'Reported withdrawal count growth',
        '2021-2025', 22.03, 'Percent', 'D02'

    UNION ALL SELECT
        'P05', 'Patient outcome monitoring',
        'US clinical deterioration removal growth',
        '2021-2025', 19.37, 'Percent', 'D05'
),

-- 2. Associate evidence with strategic opportunities
recommendations AS (

    SELECT
        'P01' AS pillar_id,
        'Investigate DCC pathway expansion and utilization'
            AS proposed_opportunity,
        'International benchmark is not a capacity forecast'
            AS interpretation_limitation

    UNION ALL SELECT
        'P02',
        'Strengthen living donor education, evaluation and support',
        'Observed durations do not establish causal effects'

    UNION ALL SELECT
        'P03',
        'Investigate regional disparities and domestic benchmarks',
        'Regional referrals and population differences may affect rates'

    UNION ALL SELECT
        'P04',
        'Assess workforce and program alignment with demand',
        'Activity ratios do not measure actual capacity or efficiency'

    UNION ALL SELECT
        'P05',
        'Improve withdrawal classification and outcome monitoring',
        'Reported outcomes are not individual patient risk measures'
)

-- 3. Present strategic evidence register
SELECT
    e.pillar_id,
    e.strategic_pillar,
    e.indicator,
    e.reporting_period,
    e.indicator_value,
    e.measurement_unit,
    e.source_query,
    r.proposed_opportunity,
    r.interpretation_limitation

FROM evidence e

JOIN recommendations r
    USING (pillar_id)

ORDER BY
    e.pillar_id,
    e.source_query,
    e.indicator;
