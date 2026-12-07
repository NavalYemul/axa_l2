
from pyspark import pipelines as dp
from pyspark.sql.functions import current_timestamp, col


SOURCE = "/Volumes/dev/default/raw/source/"


def load_json(folder: str):
    return (
        spark.readStream
        .format("cloudFiles")
        .option("cloudFiles.format", "json")
        .option(
            "cloudFiles.schemaLocation",
            f"/Volumes/dev/default/schema_tracking/{folder}"
        )
        .option("cloudFiles.schemaEvolutionMode", "addNewColumns")
        .load(f"{SOURCE}{folder}/")
        .withColumn("ingestion_date", current_timestamp())
        .withColumn("file_source", col("_metadata.file_name"))
        .withColumn(
            "last_modified",
            col("_metadata.file_modification_time")
        )
    )


def load_csv(folder: str):
    return (
        spark.readStream
        .format("cloudFiles")
        .option("cloudFiles.format", "csv")
        .option("cloudFiles.header", "true")
        .option("cloudFiles.inferColumnTypes", "true")
        .option(
            "cloudFiles.schemaLocation",
            f"/Volumes/dev/default/schema_tracking/{folder}"
        )
        .option("cloudFiles.schemaEvolutionMode", "addNewColumns")
        .load(f"{SOURCE}{folder}/")
        .withColumn("ingestion_date", current_timestamp())
        .withColumn("file_source", col("_metadata.file_name"))
        .withColumn(
            "last_modified",
            col("_metadata.file_modification_time")
        )
    )


# Customers - CDC JSON

@dp.table(name="dev.naval_py_bronze.customers")
def bronze_customers():
    return load_json("customers")


# Policies - CDC JSON

@dp.table(name="dev.naval_py_bronze.policies")
def bronze_policies():
    return load_json("policies")


# Claims - CSV

@dp.table(name="dev.naval_py_bronze.claims")
def bronze_claims():
    return load_csv("claims")


# Payments - CSV

@dp.table(name="dev.naval_py_bronze.payments")
def bronze_payments():
    return load_csv("payments")


# Agents - CSV

@dp.table(name="dev.naval_py_bronze.agents")
def bronze_agents():
    return load_csv("agents")


# Products - CSV

@dp.table(name="dev.naval_py_bronze.products")
def bronze_products():
    return load_csv("products")
