CUSTOMER_RULES = {
    "valid_customer_id": "customer_id IS NOT NULL",
    "valid_email": """
        email IS NOT NULL AND
        email RLIKE
        '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\\\.[A-Za-z]{2,}$'
    """,
    "valid_customer_status":
        "customer_status IN ('ACTIVE', 'INACTIVE', 'PENDING')"
}

CLAIM_RULES = {
    "valid_claim_id": "claim_id IS NOT NULL",
    "positive_claim_amount": "claim_amount > 0",
    "valid_claim_status": """
        claim_status IN (
            'SUBMITTED', 'UNDER_REVIEW',
            'APPROVED', 'REJECTED', 'SETTLED'
        )
    """
}

PAYMENT_RULES = {
    "valid_payment_id": "payment_id IS NOT NULL",
    "positive_payment_amount": "payment_amount > 0",
    "valid_payment_status": """
        payment_status IN (
            'SUCCESS', 'FAILED', 'INITIATED', 'REVERSED'
        )
    """
}




from pyspark import pipelines as dp
from pyspark.sql.functions import col, to_date


@dp.table(name="dev.naval_py_silver.claims")
@dp.expect_all_or_drop(CLAIM_RULES)
def silver_claims():

    df = spark.readStream.table(
        "dev.naval_py_bronze.claims"
    )

    return (
        df
        .withColumn(
            "incident_date",
            to_date(col("incident_date"))
        )
        .withColumn(
            "reported_date",
            to_date(col("reported_date"))
        )
        .withColumn(
            "claim_amount",
            col("claim_amount").cast("decimal(14,2)")
        )
    )



from pyspark import pipelines as dp
from pyspark.sql.functions import col


@dp.table(name="dev.naval_py_silver.customers_cdc_events")
def customers_cdc_events():

    return (
        spark.readStream
        .table("dev.naval_py_bronze.customers")
        .filter(
            col("customer_id").isNotNull()
            & col("operation").isin(
                "INSERT", "UPDATE", "DELETE"
            )
            & col("event_sequence").isNotNull()
        )
    )


dp.create_streaming_table(name="dev.naval_py_silver.customers_scd1")

dp.create_auto_cdc_flow(
    target="dev.naval_py_silver.customers_scd1",
    source="dev.naval_py_silver.customers_cdc_events",
    keys=["customer_id"],
    sequence_by="event_sequence",
    apply_as_deletes="operation = 'DELETE'",
    except_column_list=[
        "operation",
        "event_sequence",
        "event_ts",
        "source_system",
        "ingestion_date",
        "file_source",
        "last_modified"
    ],
    stored_as_scd_type=1
)


dp.create_streaming_table(name="dev.naval_py_silver.customers_scd2")

dp.create_auto_cdc_flow(
    target="dev.naval_py_silver.customers_scd2",
    source="dev.naval_py_silver.customers_cdc_events",
    keys=["customer_id"],
    sequence_by="event_sequence",
    apply_as_deletes="operation = 'DELETE'",
    except_column_list=[
        "operation",
        "event_sequence",
        "event_ts",
        "source_system",
        "ingestion_date",
        "file_source",
        "last_modified"
    ],
    stored_as_scd_type=2
)