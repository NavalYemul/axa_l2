-- Run before deployment to verify all four metric views.
SELECT MEASURE(total_policy_count), MEASURE(active_policy_count), MEASURE(total_annual_premium)
FROM dev.naval_analytics.mv_policy_performance;

SELECT MEASURE(total_claim_count), MEASURE(total_claim_amount), MEASURE(total_approved_amount),
       MEASURE(claim_approval_ratio), MEASURE(fraud_claim_count)
FROM dev.naval_analytics.mv_claims_performance;

SELECT MEASURE(total_payment_count), MEASURE(total_payment_amount)
FROM dev.naval_analytics.mv_payment_performance;

SELECT MEASURE(total_customer_count), MEASURE(total_policy_count), MEASURE(total_annual_premium),
       MEASURE(total_claim_count), MEASURE(total_payment_amount)
FROM dev.naval_analytics.mv_customer_360;
