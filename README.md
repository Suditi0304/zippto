# Zippto Night Owl — Data Analyst Build

## Business problem
Zippto launched midnight-to-4 AM grocery delivery in four cities and waived delivery fees for a randomly assigned half of users. The CFO is concerned that night operations burn cash; Growth believes they build customer habit.

This project analyses cleaned order, customer, store, rider and experiment data to evaluate night demand, customer behaviour, delivery performance, refunds and contribution economics.

## Key findings
- 316,981 cleaned delivered orders across the full 16-week dataset.
- Night orders account for 16.89% of delivered orders since launch.
- Night AOV: ₹475.08; day AOV: ₹575.30.
- Night on-time delivery: 80.31%; day: 66.58%.
- Night contribution margin: -₹24.36/order; day: +₹94.88/order.
- Night repeat rate: 85.72%.
- Night refund rate: 2.72%; day: 1.81%.
- Free-delivery group had +14.85% higher night orders per assigned user than control (descriptive lift; significance testing still required).

## Repository structure
- `sql/00_cleaning_setup.sql`: common data-cleaning setup.
- `sql/q1.sql` ... `sql/q12.sql`: one query per business question.
- `sql/all_queries.sql`: combined SQL.
- `dashboard/`: Streamlit dashboard source.
- `report/`: answer workbook and CFO report.

## Data loading
Import source CSVs into PostgreSQL tables named:
`raw_orders`, `stores`, `cost_rider_by_hour`, and `experiment_assignment`.
The setup script assumes the source columns documented in the dataset README and creates a session-scoped `cleaned_orders` table. Run it first in the same Query Tool session, then run the individual question queries.

Also import `customers.csv` and `riders.csv` if you want to extend the analysis.

## Methodology
- Interpret timestamps ending in `Z` as UTC and convert them to Asia/Kolkata.
- Treat timestamps without `Z` as already in IST.
- Deduplicate by `order_id`, preferring the app row where duplicate app/legacy POS records exist.
- Exclude test orders.
- Use delivered orders for order-based metrics.
- Link refund rows to parent orders by removing the `-R` suffix; attribute refunds to the parent order's city and time period.
- Night means local IST hours 00:00–03:59.
- Since launch means parent order timestamp on or after 2026-09-28 00:00 IST.
- Allocate night-store fixed costs across all night-enabled store-nights, including store-nights with zero orders.

## Important limitations
The free-delivery result is a descriptive difference in orders per assigned user. Do not claim causality or statistical significance without a formal test (for example, a two-proportion or count-model test with appropriate assumptions). The report uses the provided business definitions and cost sheet.

## Run the dashboard locally
```bash
pip install -r dashboard/requirements.txt
streamlit run dashboard/app.py
```

## Publish
Push this repository to a new **public** GitHub repository. Then deploy `dashboard/app.py` using Streamlit Community Cloud, selecting this repository and the `main` branch. The dashboard must be opened in an incognito browser to verify public access before submission.

## Final Deliverables

### 1. Live Dashboard
https://zippto-fhwbuxppprfpkdkjyaz75h.streamlit.app

### 2. Final CFO Report
[View Zippto Night Owl CFO Report](https://drive.google.com/file/d/1mYw7eSz18WYP4UDyHUmCN5HeNrdOzeCE/view?usp=sharing)

### 3. GitHub Repository
https://github.com/Suditi0304/zippto
