
create streaming table naval_silver.customer_cdc 
(
CONSTRAINT valid_customer_id EXPECT (customer_id is not null) on violation drop row,
CONSTRAINT valid_operation EXPECT (operation IN ('INSERT', 'UPDATE','DELETE')),
CONSTRAINT valid_email
    EXPECT (
        email IS NOT NULL
        AND email RLIKE '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'
    )
    ON VIOLATION DROP ROW


)as select * except (_rescued_data, ingestion_date, file_source) from stream (naval_bronze.customers);




CREATE OR REFRESH STREAMING TABLE naval_silver.customer_scd1;

CREATE FLOW apply_cdc_scd1 AS AUTO CDC INTO
  naval_silver.customer_scd1
FROM
  stream(naval_silver.customer_cdc)
KEYS
  (customer_id)
APPLY AS DELETE WHEN
  operation = "DELETE"
SEQUENCE BY
  event_sequence
COLUMNS * EXCEPT
  (operation, event_sequence)
STORED AS
  SCD TYPE 1;


CREATE OR REFRESH STREAMING TABLE naval_silver.customer_scd2;

CREATE FLOW apply_cdc_scd2 AS AUTO CDC INTO
  naval_silver.customer_scd2
FROM
  stream(naval_silver.customer_cdc)
KEYS
  (customer_id)
APPLY AS DELETE WHEN
  operation = "DELETE"
SEQUENCE BY
  event_sequence
COLUMNS * EXCEPT
  (operation, event_sequence)
STORED AS
  SCD TYPE 2;