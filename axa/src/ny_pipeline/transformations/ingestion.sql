CREATE OR REFRESH STREAMING TABLE
IDENTIFIER(:target_catalog || '.naval_bronze.customers')
AS
SELECT
    *,
    current_timestamp() AS ingestion_date,
    _metadata.file_name AS file_source,
    _metadata.file_modification_time AS last_modified
FROM STREAM read_files(
    :source_path || 'customers/',
    format => 'json'
);

CREATE OR REFRESH STREAMING TABLE
IDENTIFIER(:target_catalog || '.naval_bronze.claims')
AS
SELECT
    *,
    current_timestamp() AS ingestion_date,
    _metadata.file_name AS file_source,
    _metadata.file_modification_time AS last_modified
FROM STREAM read_files(
    :source_path || 'claims/',
    format => 'csv'
);

CREATE OR REFRESH STREAMING TABLE
IDENTIFIER(:target_catalog || '.naval_bronze.agents')
AS
SELECT
    *,
    current_timestamp() AS ingestion_date,
    _metadata.file_name AS file_source,
    _metadata.file_modification_time AS last_modified
FROM STREAM read_files(
    :source_path || 'agents/',
    format => 'csv'
);

CREATE OR REFRESH STREAMING TABLE
IDENTIFIER(:target_catalog || '.naval_bronze.payments')
AS
SELECT
    *,
    current_timestamp() AS ingestion_date,
    _metadata.file_name AS file_source,
    _metadata.file_modification_time AS last_modified
FROM STREAM read_files(
    :source_path || 'payments/',
    format => 'csv'
);

CREATE OR REFRESH STREAMING TABLE
IDENTIFIER(:target_catalog || '.naval_bronze.products')
AS
SELECT
    *,
    current_timestamp() AS ingestion_date,
    _metadata.file_name AS file_source,
    _metadata.file_modification_time AS last_modified
FROM STREAM read_files(
    :source_path || 'products/',
    format => 'csv'
);

CREATE OR REFRESH STREAMING TABLE
IDENTIFIER(:target_catalog || '.naval_bronze.policies')
AS
SELECT
    *,
    current_timestamp() AS ingestion_date,
    _metadata.file_name AS file_source,
    _metadata.file_modification_time AS last_modified
FROM STREAM read_files(
    :source_path || 'policies/',
    format => 'json'
);