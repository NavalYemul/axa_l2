create streaming table naval_bronze.customers as   
select *, current_timestamp() as ingestion_date, _metadata.file_name as file_source, _metadata.file_modification_time as last_modified from stream read_files("/Volumes/dev/default/raw/source/customers/");


create streaming table naval_bronze.claims as   
select *, current_timestamp() as ingestion_date, _metadata.file_name as file_source, _metadata.file_modification_time as last_modified from stream read_files("/Volumes/dev/default/raw/source/claims/");


create streaming table naval_bronze.agents as   
select *, current_timestamp() as ingestion_date, _metadata.file_name as file_source, _metadata.file_modification_time as last_modified from stream read_files("/Volumes/dev/default/raw/source/agents/");

create streaming table naval_bronze.payments as   
select *, current_timestamp() as ingestion_date, _metadata.file_name as file_source, _metadata.file_modification_time as last_modified from stream read_files("/Volumes/dev/default/raw/source/payments/");


create streaming table naval_bronze.products as   
select *, current_timestamp() as ingestion_date, _metadata.file_name as file_source, _metadata.file_modification_time as last_modified from stream read_files("/Volumes/dev/default/raw/source/products/");

create streaming table naval_bronze.policies as   
select *, current_timestamp() as ingestion_date, _metadata.file_name as file_source, _metadata.file_modification_time as last_modified from stream read_files("/Volumes/dev/default/raw/source/policies/");