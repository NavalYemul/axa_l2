CREATE OR REFRESH MATERIALIZED VIEW
dev.naval_gold.gold_policy_portfolio
AS

SELECT
    p.policy_id,
    p.policy_number,

    p.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.customer_segment,
    c.city AS customer_city,

    p.product_id,
    pr.product_name,
    pr.insurance_type,
    pr.coverage_category,

    p.agent_id,
    a.agent_name,
    a.branch_name,
    a.region AS agent_region,

    p.policy_start_date,
    p.policy_end_date,

    CAST(p.annual_premium AS DECIMAL(14,2)) AS annual_premium,
    CAST(p.coverage_amount AS DECIMAL(14,2)) AS coverage_amount,

    p.payment_frequency,
    p.policy_status,

    CASE
        WHEN p.policy_status = 'ACTIVE'
        THEN 'Active Portfolio'
        WHEN p.policy_status = 'LAPSED'
        THEN 'Lapsed Portfolio'
        ELSE 'Pending Portfolio'
    END AS portfolio_category

FROM dev.naval_silver.policies_scd1 p

LEFT JOIN dev.naval_silver.customer_scd1 c
    ON p.customer_id = c.customer_id

LEFT JOIN dev.naval_silver.products pr
    ON p.product_id = pr.product_id

LEFT JOIN dev.naval_silver.agents a
    ON p.agent_id = a.agent_id;



CREATE OR REFRESH MATERIALIZED VIEW
dev.naval_gold.gold_claims_analytics
AS

SELECT
    cl.claim_id,
    cl.claim_type,
    cl.claim_status,

    cl.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.customer_segment,

    cl.policy_id,
    p.policy_number,

    p.product_id,
    pr.product_name,
    pr.insurance_type,

    cl.incident_date,
    cl.reported_date,
    cl.settlement_date,

    CAST(cl.claim_amount AS DECIMAL(14,2)) AS claim_amount,
    CAST(cl.approved_amount AS DECIMAL(14,2)) AS approved_amount,

    CAST(
        cl.claim_amount - COALESCE(cl.approved_amount, 0)
        AS DECIMAL(14,2)
    ) AS rejected_or_unapproved_amount,

    cl.claim_city,
    cl.fraud_flag,

    CASE
        WHEN cl.claim_status = 'SETTLED'
            THEN 'Closed'
        WHEN cl.claim_status IN ('SUBMITTED', 'UNDER_REVIEW')
            THEN 'In Progress'
        ELSE 'Other'
    END AS claim_category

FROM dev.naval_silver.claims cl

LEFT JOIN dev.naval_silver.customer_scd1 c
    ON cl.customer_id = c.customer_id

LEFT JOIN dev.naval_silver.policies_scd1 p
    ON cl.policy_id = p.policy_id

LEFT JOIN dev.naval_silver.products pr
    ON p.product_id = pr.product_id;

CREATE OR REFRESH MATERIALIZED VIEW
dev.naval_gold.gold_customer_360
AS

WITH policy_summary AS
(
    SELECT
        customer_id,

        COUNT(*) AS total_policies,

        SUM(
            CASE WHEN policy_status = 'ACTIVE'
                 THEN 1 ELSE 0 END
        ) AS active_policies,

        SUM(
            CAST(annual_premium AS DECIMAL(14,2))
        ) AS total_annual_premium,

        SUM(
            CAST(coverage_amount AS DECIMAL(14,2))
        ) AS total_coverage_amount

    FROM dev.naval_silver.policies_scd1
    GROUP BY customer_id
),

claim_summary AS
(
    SELECT
        customer_id,

        COUNT(*) AS total_claims,

        SUM(claim_amount) AS total_claim_amount,

        SUM(approved_amount) AS total_approved_amount,

        SUM(
            CASE WHEN claim_status = 'SETTLED'
                 THEN 1 ELSE 0 END
        ) AS settled_claims,

        SUM(
            CASE WHEN lower(cast(fraud_flag AS STRING)) = 'true'
                 THEN 1 ELSE 0 END
        ) AS fraud_flagged_claims

    FROM dev.naval_silver.claims
    GROUP BY customer_id
),

payment_summary AS
(
    SELECT
        customer_id,

        COUNT(*) AS total_payments,

        SUM(
            CASE WHEN payment_status = 'SUCCESS'
                 THEN payment_amount ELSE 0 END
        ) AS successful_payment_amount

    FROM dev.naval_silver.payments
    GROUP BY customer_id
)

SELECT
    c.customer_id,

    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,

    c.date_of_birth,
    c.gender,
    c.email,
    c.phone,
    c.city,
    c.state,
    c.customer_segment,
    c.customer_status,

    COALESCE(p.total_policies, 0) AS total_policies,
    COALESCE(p.active_policies, 0) AS active_policies,
    COALESCE(p.total_annual_premium, 0) AS total_annual_premium,
    COALESCE(p.total_coverage_amount, 0) AS total_coverage_amount,

    COALESCE(cl.total_claims, 0) AS total_claims,
    COALESCE(cl.total_claim_amount, 0) AS total_claim_amount,
    COALESCE(cl.total_approved_amount, 0) AS total_approved_amount,
    COALESCE(cl.settled_claims, 0) AS settled_claims,
    COALESCE(cl.fraud_flagged_claims, 0) AS fraud_flagged_claims,

    COALESCE(pm.total_payments, 0) AS total_payments,
    COALESCE(pm.successful_payment_amount, 0)
        AS successful_payment_amount

FROM dev.naval_silver.customer_scd1 c

LEFT JOIN policy_summary p
    ON c.customer_id = p.customer_id

LEFT JOIN claim_summary cl
    ON c.customer_id = cl.customer_id

LEFT JOIN payment_summary pm
    ON c.customer_id = pm.customer_id;



CREATE OR REFRESH MATERIALIZED VIEW
dev.naval_gold.gold_agent_performance
AS

WITH policy_metrics AS
(
    SELECT
        agent_id,

        COUNT(DISTINCT policy_id) AS total_policies,

        COUNT(DISTINCT customer_id) AS total_customers,

        SUM(
            CAST(annual_premium AS DECIMAL(14,2))
        ) AS total_premium_generated,

        SUM(
            CAST(coverage_amount AS DECIMAL(14,2))
        ) AS total_coverage_amount

    FROM dev.naval_silver.policies_scd1
    GROUP BY agent_id
),

claim_metrics AS
(
    SELECT
        p.agent_id,

        COUNT(DISTINCT cl.claim_id) AS total_claims,

        SUM(cl.claim_amount) AS total_claim_amount,

        SUM(cl.approved_amount) AS total_approved_amount

    FROM dev.naval_silver.claims cl

    INNER JOIN dev.naval_silver.policies_scd1 p
        ON cl.policy_id = p.policy_id

    GROUP BY p.agent_id
)

SELECT
    a.agent_id,
    a.agent_name,
    a.branch_name,
    a.city,
    a.state,
    a.region,
    a.hire_date,
    a.agent_status,

    COALESCE(pm.total_policies, 0) AS total_policies,
    COALESCE(pm.total_customers, 0) AS total_customers,

    COALESCE(pm.total_premium_generated, 0)
        AS total_premium_generated,

    COALESCE(pm.total_coverage_amount, 0)
        AS total_coverage_amount,

    COALESCE(cm.total_claims, 0) AS total_claims,

    COALESCE(cm.total_claim_amount, 0)
        AS total_claim_amount,

    COALESCE(cm.total_approved_amount, 0)
        AS total_approved_amount,

    CASE
        WHEN COALESCE(pm.total_policies, 0) > 0
        THEN ROUND(
            pm.total_premium_generated / pm.total_policies, 2
        )
        ELSE 0
    END AS average_premium_per_policy

FROM dev.naval_silver.agents a

LEFT JOIN policy_metrics pm
    ON a.agent_id = pm.agent_id

LEFT JOIN claim_metrics cm
    ON a.agent_id = cm.agent_id;



CREATE OR REFRESH MATERIALIZED VIEW
dev.naval_gold.gold_business_kpis
AS

WITH customer_metrics AS
(
    SELECT
        COUNT(*) AS total_customers,

        SUM(
            CASE WHEN customer_status = 'ACTIVE'
                 THEN 1 ELSE 0 END
        ) AS active_customers

    FROM dev.naval_silver.customer_scd1
),

policy_metrics AS
(
    SELECT
        COUNT(*) AS total_policies,

        SUM(
            CASE WHEN policy_status = 'ACTIVE'
                 THEN 1 ELSE 0 END
        ) AS active_policies,

        SUM(annual_premium) AS total_annual_premium,

        SUM(coverage_amount) AS total_coverage_amount

    FROM dev.naval_silver.policies_scd1
),

claim_metrics AS
(
    SELECT
        COUNT(*) AS total_claims,

        SUM(claim_amount) AS total_claim_amount,

        SUM(approved_amount) AS total_approved_amount,

        SUM(
            CASE WHEN claim_status = 'SETTLED'
                 THEN 1 ELSE 0 END
        ) AS settled_claims,

        SUM(
            CASE WHEN claim_status IN ('SUBMITTED', 'UNDER_REVIEW')
                 THEN 1 ELSE 0 END
        ) AS pending_claims,

        SUM(
            CASE WHEN lower(cast(fraud_flag AS STRING)) = 'true'
                 THEN 1 ELSE 0 END
        ) AS fraud_flagged_claims

    FROM dev.naval_silver.claims
),

payment_metrics AS
(
    SELECT
        COUNT(*) AS total_payments,

        SUM(
            CASE WHEN payment_status = 'SUCCESS'
                 THEN payment_amount ELSE 0 END
        ) AS successful_payments,

        SUM(
            CASE WHEN payment_status = 'FAILED'
                 THEN payment_amount ELSE 0 END
        ) AS failed_payments

    FROM dev.naval_silver.payments
)

SELECT
    CURRENT_TIMESTAMP() AS report_generated_at,

    c.total_customers,
    c.active_customers,

    p.total_policies,
    p.active_policies,
    p.total_annual_premium,
    p.total_coverage_amount,

    cl.total_claims,
    cl.total_claim_amount,
    cl.total_approved_amount,
    cl.settled_claims,
    cl.pending_claims,
    cl.fraud_flagged_claims,

    pm.total_payments,
    pm.successful_payments,
    pm.failed_payments,

    ROUND(
        100.0 * cl.total_claim_amount
        / NULLIF(p.total_annual_premium, 0),
        2
    ) AS claims_to_premium_percentage

FROM customer_metrics c

CROSS JOIN policy_metrics p

CROSS JOIN claim_metrics cl

CROSS JOIN payment_metrics pm;