/*
This script populates the bronze layer tables in the DataWareHouse database 
by performing BULK INSERT operations from CSV files.

The CSV files are assumed to be mounted in the Docker container at /mnt/datasets/source_crm/ and /mnt/datasets/source_erp/

Each BULK INSERT uses:
- FIRSTROW = 2 (skips header row)
- TABLOCK for better performance
- FIELDTERMINATOR = ',' and ROWTERMINATOR = '\n'

WARNING: Ensure the CSV files are mounted and accessible at the specified paths in the SQL Server container.
*/

USE DataWareHouse;
GO

CREATE OR ALTER PROCEDURE bronze.load_bronze AS
BEGIN
    DECLARE @start_time DATETIME, @end_time DATETIME, @start_bronze DATETIME, @end_bronze DATETIME;
    SET @start_bronze = GETDATE();
    BEGIN TRY
        PRINT '############################################';
        PRINT 'Loading Bronze Layer';
        PRINT '############################################';

        PRINT '==========================================';
        PRINT 'Loading CRM';
        PRINT '==========================================';
        -- CRM Tables
        
        SET @start_time = GETDATE();
        PRINT '>> Truncating table: bronze.crm_cust_info';
        TRUNCATE TABLE bronze.crm_cust_info
        PRINT '>> Loading data into table: bronze.crm_cust_info';
        BULK INSERT bronze.crm_cust_info
        FROM '/mnt/datasets/source_crm/cust_info.csv'
        WITH (
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '\n',
            FIRSTROW = 2,
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        SET @start_time = GETDATE();
        PRINT '>> Truncating table: bronze.crm_prd_info';
        TRUNCATE TABLE bronze.crm_prd_info
        PRINT '>> Loading data into table: bronze.crm_prd_info';
        BULK INSERT bronze.crm_prd_info
        FROM '/mnt/datasets/source_crm/prd_info.csv'
        WITH (
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '\n',
            FIRSTROW = 2,
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        SET @start_time = GETDATE();
        PRINT '>> Truncating table: bronze.crm_sales_details';
        TRUNCATE TABLE bronze.crm_sales_details
        PRINT '>> Loading data into table: bronze.crm_sales_details';
        BULK INSERT bronze.crm_sales_details
        FROM '/mnt/datasets/source_crm/sales_details.csv'
        WITH (
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '\n',
            FIRSTROW = 2,
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        PRINT '==========================================';
        PRINT 'Loading ERP';
        PRINT '==========================================';
        -- ERP Tables

        SET @start_time = GETDATE();
        PRINT '>> Truncating table: bronze.erp_cust_az12';
        TRUNCATE TABLE bronze.erp_cust_az12
        PRINT '>> Loading data into table: bronze.erp_cust_az12';
        BULK INSERT bronze.erp_cust_az12
        FROM '/mnt/datasets/source_erp/CUST_AZ12.csv'
        WITH (
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '\n',
            FIRSTROW = 2,
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        SET @start_time = GETDATE();
        PRINT '>> Truncating table: bronze.erp_loc_a101';
        TRUNCATE TABLE bronze.erp_loc_a101
        PRINT '>> Loading data into table: bronze.erp_loc_a101';
        BULK INSERT bronze.erp_loc_a101
        FROM '/mnt/datasets/source_erp/LOC_A101.csv'
        WITH (
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '\n',
            FIRSTROW = 2,
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        SET @start_time = GETDATE();
        PRINT '>> Truncating table: bronze.erp_px_cat_g1v2';
        TRUNCATE TABLE bronze.erp_px_cat_g1v2;
        PRINT '>> Loading data into table: bronze.erp_px_cat_g1v2';
        BULK INSERT bronze.erp_px_cat_g1v2
        FROM '/mnt/datasets/source_erp/PX_CAT_G1V2.csv'
        WITH (
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '\n',
            FIRSTROW = 2,
            TABLOCK
        );
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';
        SET @end_bronze = GETDATE();

        PRINT '############################################';
        PRINT 'Bronze Layer Loading Completed Successfully in ' + CAST(DATEDIFF(second, @start_bronze, @end_bronze) AS NVARCHAR) + ' seconds';
        PRINT '############################################';
    END TRY

    BEGIN CATCH
        PRINT  '==========================================';
        PRINT 'ERROR OCCURRED DURING BRONZE LAYER LOADING: '
        PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Number: ' + CAST(ERROR_NUMBER() AS NVARCHAR);
        PRINT 'Error State: ' + CAST(ERROR_STATE() AS NVARCHAR);
        PRINT 'Error Line: ' + CAST(ERROR_LINE() AS NVARCHAR);
        PRINT  '==========================================';
    END CATCH
END;
GO

EXECUTE bronze.load_bronze;
GO 