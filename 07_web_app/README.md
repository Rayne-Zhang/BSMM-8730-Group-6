# Beyond the Wait — Web Dashboard

A browser-based edition of the final Power BI solution, built so graders can explore the results **without installing Power BI Desktop, MySQL or any other software**.

**Live app:** https://rayne-zhang.github.io/BSMM-8730-Group-6/

## What it shows

| Page | Content | Main SQL views |
|---|---|---|
| Executive Overview | Canada vs US transplant rates, international gap, benchmark opportunity, key findings | `vw_comparative_transplant_trends`, `vw_transplantation_gap_decomposition`, `vw_national_transplantation_demand_pressures` |
| Donor Supply | Living, DNC and DCC pathways; Canadian deceased donors; benchmark by pathway | `vw_donor_supply_opportunities`, `vw_canadian_deceased_donors` |
| Geography & Capacity | Provincial transplant rates, dialysis-to-transplant duration, workforce and program indicators | `vw_geographic_transplant_performance`, `vw_provincial_waiting_time_disparities`, `vw_integrated_provincial_capacity_indicators` |
| Patient Outcomes | Waitlist deaths, withdrawals, mortality per million, duration trends | `vw_canadian_waitlist_withdrawal_trends`, `vw_comparative_waitlist_mortality`, `vw_provincial_waitlist_outcomes` |
| Strategic Opportunities | Five strategic pillars with indicators and limitations | `vw_strategic_opportunity_assessment` |
| SQL View Explorer | Browse and download (CSV) the output of all 42 analytical views | all views |

## How the data gets here

```
02_database/backup/Beyond_the_Wait_Final_DB_20261206.sql
        │  restore into MySQL 8
        ▼
kidney_transplant_analytics (42 analytical SQL views)
        │  python 07_web_app/scripts/export_views.py
        ▼
07_web_app/data/views.json + views.js  ──►  index.html (static, Chart.js)
```

Every number on the page is read from the exported view outputs; nothing is hard-coded or recalculated outside SQL (except simple sums and the Nova Scotia/Saskatchewan ratio shown in the findings).

## Run locally

Open `index.html` directly in any modern browser. No server is required: the data loads from `data/views.js` and Chart.js is bundled in `assets/`.

To refresh the data after changing the database:

```bash
mysql -u root -p < 02_database/backup/Beyond_the_Wait_Final_DB_20261206.sql
pip install pymysql
python 07_web_app/scripts/export_views.py --user root --password <password>
```

## Deployment

The site is published with GitHub Pages from the `gh-pages` branch, which holds a copy of this folder.

Findings are descriptive. Benchmark estimates are not forecasts, and observed relationships do not establish causation.
