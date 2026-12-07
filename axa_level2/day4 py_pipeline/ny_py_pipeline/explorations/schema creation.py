# Databricks notebook source
# MAGIC %sql
# MAGIC CREATE SCHEMA IF NOT EXISTS dev.naval_py_bronze;
# MAGIC CREATE SCHEMA IF NOT EXISTS dev.naval_py_silver;
# MAGIC CREATE SCHEMA IF NOT EXISTS dev.naval_py_gold;

# COMMAND ----------

# MAGIC %sql
# MAGIC create volume if not exists dev.naval_py_bronze.schema_tracking