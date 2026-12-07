CREATE OR REFRESH MATERIALIZED VIEW dev.naval_silver.claims_staged AS

WITH typed AS
(
    SELECT
        claim_id,
        policy_id,
        customer_id,
        claim_type,

        try_cast(incident_date AS DATE) AS incident_date,
        try_cast(reported_date AS DATE) AS reported_date,
        try_cast(settlement_date AS DATE) AS settlement_date,

        try_cast(claim_amount AS DECIMAL(14,2)) AS claim_amount,
        try_cast(approved_amount AS DECIMAL(14,2)) AS approved_amount,

        upper(trim(claim_status)) AS claim_status,
        claim_city,

        lower(trim(cast(fraud_flag AS STRING))) AS fraud_flag_raw,
        try_cast(fraud_flag AS BOOLEAN) AS fraud_flag,

        try_cast(created_at AS TIMESTAMP) AS created_at,

        ingestion_date,
        file_source,
        last_modified

    FROM dev.naval_bronze.claims
),

deduplicated AS
(
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY claim_id
            ORDER BY created_at DESC NULLS LAST
        ) AS row_num
    FROM typed
),

validated AS
(
    SELECT
        d.*,

        CASE
            WHEN d.claim_id IS NULL
                THEN 'Missing claim ID'

            WHEN d.policy_id IS NULL
                THEN 'Missing policy ID'

            WHEN d.customer_id IS NULL
                THEN 'Missing customer ID'

            WHEN d.incident_date IS NULL
                THEN 'Invalid incident date'

            WHEN d.reported_date IS NULL
                THEN 'Invalid reported date'

            WHEN d.claim_amount IS NULL OR d.claim_amount <= 0
                THEN 'Invalid claim amount'

            WHEN d.approved_amount IS NULL OR d.approved_amount < 0
                THEN 'Invalid approved amount'

            WHEN d.approved_amount > d.claim_amount
                THEN 'Approved amount exceeds claim amount'

            WHEN d.claim_status NOT IN (
                'SUBMITTED', 'UNDER_REVIEW',
                'APPROVED', 'REJECTED', 'SETTLED'
            )
                THEN 'Invalid claim status'

            WHEN d.fraud_flag_raw NOT IN ('true', 'false')
                THEN 'Invalid fraud flag'

            WHEN d.settlement_date IS NOT NULL
                 AND d.reported_date IS NOT NULL
                 AND d.settlement_date < d.reported_date
                THEN 'Settlement before reported date'

            WHEN d.incident_date > d.reported_date
                THEN 'Incident date after reported date'

            WHEN d.row_num > 1
                THEN 'Duplicate claim ID'

            WHEN p.policy_id IS NULL
                THEN 'Policy reference not found'

            WHEN c.customer_id IS NULL
                THEN 'Customer reference not found'

            ELSE NULL
        END AS quarantine_reason

    FROM deduplicated d

    LEFT JOIN dev.naval_silver.policies_scd1 p
        ON d.policy_id = p.policy_id

    LEFT JOIN dev.naval_silver.customer_scd1 c
        ON d.customer_id = c.customer_id
)

SELECT * FROM validated;

CREATE OR REFRESH MATERIALIZED VIEW dev.naval_silver.claims AS
SELECT
    claim_id,
    policy_id,
    customer_id,
    claim_type,
    incident_date,
    reported_date,
    settlement_date,
    claim_amount,
    approved_amount,
    claim_status,
    claim_city,
    fraud_flag,
    created_at,
    ingestion_date,
    file_source,
    last_modified

FROM dev.naval_silver.claims_staged
WHERE quarantine_reason IS NULL;

CREATE OR REFRESH MATERIALIZED VIEW dev.naval_silver.claims_quarantine AS
SELECT *
FROM dev.naval_silver.claims_staged
WHERE quarantine_reason IS NOT NULL;
