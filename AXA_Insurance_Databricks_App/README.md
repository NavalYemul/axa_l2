# AXA Insurance Analytics — Databricks App

A Streamlit-based interactive dashboard that reads these existing Unity Catalog Metric Views:

- `dev.naval_analytics.mv_policy_performance`
- `dev.naval_analytics.mv_claims_performance`
- `dev.naval_analytics.mv_payment_performance`
- `dev.naval_analytics.mv_customer_360`

## Dashboards

1. Executive Overview
2. Policy Performance
3. Claims Analytics
4. Payment Analytics
5. Customer 360

All business KPIs are queried using the metric-view measures with `MEASURE(...)`. The app does not rejoin fact tables or independently redefine KPI calculations.

## Deploy

1. Confirm all four metric views exist and run successfully in Databricks SQL.
2. Open **Databricks Apps** in your workspace and choose **Create app** → **Custom app**.
3. Upload/extract this project into a workspace folder and select that folder as the app source (or upload the project files as prompted by your workspace UI).
4. In the app's **Resources** settings, add a **SQL warehouse** resource:
   - Resource key: `sql-warehouse`
   - Permission: **Can use**
   - Select the SQL warehouse to run queries.
5. Deploy the app.

`app.yaml` reads the warehouse ID from the resource key `sql-warehouse`. Do not add a personal access token or hardcode the warehouse ID.

## Permissions

The app runs as its Databricks App service principal. Grant it:

- `CAN USE` on the selected SQL warehouse.
- `USE CATALOG` on catalog `dev`.
- `USE SCHEMA` on schema `dev.naval_analytics`.
- `SELECT` on all four metric views.
- Any additional underlying-object permissions required by your Unity Catalog metric-view access model.

Example grants (replace the placeholder with the app service principal name; run as an authorized administrator):

```sql
GRANT USE CATALOG ON CATALOG dev TO `<APP_SERVICE_PRINCIPAL>`;
GRANT USE SCHEMA ON SCHEMA dev.naval_analytics TO `<APP_SERVICE_PRINCIPAL>`;
GRANT SELECT ON VIEW dev.naval_analytics.mv_policy_performance TO `<APP_SERVICE_PRINCIPAL>`;
GRANT SELECT ON VIEW dev.naval_analytics.mv_claims_performance TO `<APP_SERVICE_PRINCIPAL>`;
GRANT SELECT ON VIEW dev.naval_analytics.mv_payment_performance TO `<APP_SERVICE_PRINCIPAL>`;
GRANT SELECT ON VIEW dev.naval_analytics.mv_customer_360 TO `<APP_SERVICE_PRINCIPAL>`;
```

## Local development (optional)

```bash
python -m venv .venv
source .venv/bin/activate  # Windows: .venv\\Scripts\\activate
pip install -r requirements.txt
```

Set `DATABRICKS_HOST` and `DATABRICKS_WAREHOUSE_ID`, then authenticate with a supported Databricks SDK local profile/environment credential and run `streamlit run app.py`.

## Notes

- This is a custom interactive dashboard hosted as a Databricks App. It is not a Lakeview/AI-BI dashboard object embedded inside the app.
- Payment success/failure KPIs are not included because the actual `payment_status` values have not yet been confirmed.
- Claims fraud count assumes `fraud_flag` is BOOLEAN, matching the metric-view definition.
- Data is cached for five minutes; use **Refresh data** to clear the cache.
