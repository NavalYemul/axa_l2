CREATE OR REFRESH STREAMING TABLE dev.naval_silver.policies_cdc_events
(
    CONSTRAINT valid_policy_id
        EXPECT (policy_id IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_policy_operation
        EXPECT (operation IN ('INSERT', 'UPDATE', 'DELETE'))
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_policy_sequence
        EXPECT (event_sequence IS NOT NULL AND event_sequence > 0)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_policy_timestamp
        EXPECT (event_ts IS NOT NULL)
        ON VIOLATION DROP ROW,

    CONSTRAINT valid_policy_details
        EXPECT (
            operation = 'DELETE'
            OR (
                customer_id IS NOT NULL
                AND product_id IS NOT NULL
                AND policy_number IS NOT NULL
                AND try_cast(annual_premium AS DECIMAL(12,2)) > 0
                AND try_cast(coverage_amount AS DECIMAL(14,2)) > 0
                AND policy_status IN (
                    'ACTIVE', 'INACTIVE', 'LAPSED', 'CANCELLED'
                )
            )
        )
        ON VIOLATION DROP ROW
)
AS
SELECT *
FROM STREAM(dev.naval_bronze.policies);


CREATE OR REFRESH STREAMING TABLE dev.naval_silver.policies_scd1;

CREATE FLOW policies_scd1_flow AS AUTO CDC INTO
    dev.naval_silver.policies_scd1
FROM STREAM(dev.naval_silver.policies_cdc_events)
KEYS (policy_id)
APPLY AS DELETE WHEN operation = 'DELETE'
SEQUENCE BY event_sequence
COLUMNS * EXCEPT (
    operation,
    event_sequence,
    event_ts,
    source_system,
    ingestion_date,
    file_source,
    last_modified
)
STORED AS SCD TYPE 1;



CREATE OR REFRESH STREAMING TABLE dev.naval_silver.policies_scd2;

CREATE FLOW policies_scd2_flow AS AUTO CDC INTO
    dev.naval_silver.policies_scd2
FROM STREAM(dev.naval_silver.policies_cdc_events)
KEYS (policy_id)
APPLY AS DELETE WHEN operation = 'DELETE'
SEQUENCE BY event_sequence
COLUMNS * EXCEPT (
    operation,
    event_sequence,
    event_ts,
    source_system,
    ingestion_date,
    file_source,
    last_modified
)
STORED AS SCD TYPE 2;