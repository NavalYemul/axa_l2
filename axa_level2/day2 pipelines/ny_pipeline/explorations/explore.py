# Databricks notebook source
# MAGIC %sql
# MAGIC
# MAGIC #pipeline data estates 
# MAGIC #1. streaming table
# MAGIC #2. Materialised View
# MAGIC #3. views 

# COMMAND ----------

# MAGIC %sql
# MAGIC create schema if not exists dev.naval_bronze;
# MAGIC create schema if not exists dev.naval_silver;
# MAGIC create schema if not exists dev.naval_gold;

# COMMAND ----------

# MAGIC %sql
# MAGIC select *,current_timestamp() as ingestion_date, _metadata.file_name as file_source, _metadata.file_modification_time as last_modified from read_files("/Volumes/dev/default/raw/source/customers/customers_seed_01.json")

# COMMAND ----------

# MAGIC %sql
# MAGIC select * from dev.naval_bronze.customers

# COMMAND ----------

# MAGIC %sql
# MAGIC create or replace function dev.default.is_valid_email(email string)
# MAGIC returns boolean
# MAGIC return 
# MAGIC         email IS NOT NULL
# MAGIC         AND email RLIKE '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'