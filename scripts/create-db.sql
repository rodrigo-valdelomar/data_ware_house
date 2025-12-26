/*
This script sets up a data warehouse database named 'DataWareHouse' with the following steps:

1. Connects to the SQL Server master database.
2. Checks if a database named 'DataWareHouse' already exists.
3. If it exists, sets it to single-user mode and drops it to avoid conflicts.
4. Creates a new database named 'DataWareHouse'.
5. Switches the context to the new 'DataWareHouse' database.
6. Creates three schemas: 'bronze', 'silver', and 'gold' for data layering.

WARNING: This script will drop the existing DataWareHouse database if it exists, potentially losing data.
*/

USE master;
GO

-- check if de db exists and drop it if so -- 
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'DataWareHouse')
BEGIN
    ALTER DATABASE DataWareHouse SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DataWareHouse;
END;
GO

-- create DataWareHouse database --
CREATE DATABASE DataWareHouse;
GO

-- switch to DataWareHouse --
USE DataWareHouse;
GO

-- create schemas -- 
CREATE SCHEMA bronze;
GO
CREATE SCHEMA silver;
GO
CREATE SCHEMA gold;
GO