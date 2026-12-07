CREATE OR REFRESH STREAMING TABLE dev.naval_silver.payments
(
    CONSTRAINT valid_payment_id
        EXPECT (payment_id IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_claim_id
        EXPECT (claim_id IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_customer_id
        EXPECT (customer_id IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_payment_date
        EXPECT (TRY_CAST(payment_date AS DATE) IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT positive_payment_amount
        EXPECT (
            TRY_CAST(payment_amount AS DECIMAL(14,2)) > 0
        )
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_payment_method
        EXPECT (
            payment_method IN (
                'UPI', 'CARD', 'CHEQUE', 'BANK_TRANSFER'
            )
        )
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_payment_status
        EXPECT (
            payment_status IN (
                'SUCCESS', 'FAILED', 'INITIATED', 'REVERSED'
            )
        )
        ON VIOLATION DROP ROW
)
AS
SELECT
    payment_id,
    claim_id,
    policy_id,
    customer_id,
    TRY_CAST(payment_date AS DATE) AS payment_date,
    TRY_CAST(payment_amount AS DECIMAL(14,2)) AS payment_amount,
    UPPER(TRIM(payment_method)) AS payment_method,
    UPPER(TRIM(payment_status)) AS payment_status,
    ingestion_date,
    file_source,
    last_modified
FROM STREAM(dev.naval_bronze.payments);





CREATE OR REFRESH STREAMING TABLE dev.naval_silver.products
(
    CONSTRAINT valid_product_id
        EXPECT (product_id IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_product_name
        EXPECT (product_name IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_insurance_type
        EXPECT (
            insurance_type IN (
                'HEALTH', 'LIFE', 'MOTOR', 'PROPERTY', 'TRAVEL'
            )
        )
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_coverage_category
        EXPECT (coverage_category IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_product_term
        EXPECT (
            TRY_CAST(default_term_months AS INT) > 0
        )
        ON VIOLATION DROP ROW
)
AS
SELECT
    *,
    TRY_CAST(default_term_months AS INT) AS default_term_months_clean
FROM STREAM(dev.naval_bronze.products);



CREATE OR REFRESH STREAMING TABLE dev.naval_silver.agents
(
    CONSTRAINT valid_agent_id
        EXPECT (agent_id IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_agent_name
        EXPECT (agent_name IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_branch
        EXPECT (branch_name IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_city
        EXPECT (city IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_hire_date
        EXPECT (TRY_CAST(hire_date AS DATE) IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_agent_status
        EXPECT (
            agent_status IN ('ACTIVE', 'INACTIVE')
        )
        ON VIOLATION DROP ROW
)
AS
SELECT
    *,
    TRY_CAST(hire_date AS DATE) AS hire_date_clean
FROM STREAM(dev.naval_bronze.agents);