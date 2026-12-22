USE master;
GO

IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'health_lab')
BEGIN
    ALTER DATABASE health_lab SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE health_lab;
END
GO

CREATE DATABASE health_lab;
GO

USE health_lab;
GO

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'diag_user')
    CREATE LOGIN diag_user WITH PASSWORD = 'Diag$ecure1!';
GO

CREATE USER diag_user FOR LOGIN diag_user;
GO

CREATE SCHEMA lab;
GO

CREATE TABLE lab.orders_ok (
    order_id   INT           NOT NULL,
    order_date DATE          NOT NULL,
    amount     DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_orders_ok PRIMARY KEY (order_id)
);

CREATE TABLE lab.orders_no_pk (
    order_id   INT           NOT NULL,
    order_date DATE          NOT NULL,
    amount     DECIMAL(10,2) NOT NULL
);

CREATE TABLE lab.orders_unique_only (
    order_id   INT           NOT NULL,
    order_date DATE          NOT NULL,
    amount     DECIMAL(10,2) NOT NULL
);
CREATE UNIQUE INDEX UX_orders_unique_only_id
    ON lab.orders_unique_only (order_id);
GO

IF OBJECT_ID('lab.orders_temporal', 'U') IS NOT NULL
BEGIN
    ALTER TABLE lab.orders_temporal SET (SYSTEM_VERSIONING = OFF);
    DROP TABLE lab.orders_temporal;
END
IF OBJECT_ID('lab.orders_temporal_history', 'U') IS NOT NULL
    DROP TABLE lab.orders_temporal_history;
GO

CREATE TABLE lab.orders_temporal (
    order_id   INT           NOT NULL,
    valid_from DATETIME2(7)  GENERATED ALWAYS AS ROW START NOT NULL,
    valid_to   DATETIME2(7)  GENERATED ALWAYS AS ROW END   NOT NULL,
    CONSTRAINT PK_orders_temporal PRIMARY KEY (order_id),
    PERIOD FOR SYSTEM_TIME (valid_from, valid_to)
) WITH (SYSTEM_VERSIONING = ON (HISTORY_TABLE = lab.orders_temporal_history));
GO

SELECT
    t.name                                          AS table_name,
    ISNULL(i.type_desc, 'NO INDEX')                 AS index_type,
    ISNULL(CAST(i.is_primary_key AS VARCHAR), '-')  AS is_pk,
    ISNULL(CAST(i.is_unique AS VARCHAR), '-')       AS is_unique
FROM sys.tables t
LEFT JOIN sys.indexes i
       ON i.object_id = t.object_id AND i.index_id > 0
WHERE SCHEMA_NAME(t.schema_id) = 'lab'
ORDER BY t.name, i.index_id;
GO
