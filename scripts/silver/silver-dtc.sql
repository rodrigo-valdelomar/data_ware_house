/*
This script populates the silver layer tables in the DataWareHouse database
by transforming and cleaning data from the bronze layer.

The transformations include:
- Data cleaning and standardization
- Deduplication using ROW_NUMBER
- Handling NULL values and invalid data
- Standardizing categorical values

Each transformation uses TRUNCATE to clear existing data before INSERT.
*/

USE DataWareHouse;
GO

CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN
    DECLARE @start_time DATETIME, @end_time DATETIME, @start_silver DATETIME, @end_silver DATETIME;
    SET @start_silver = GETDATE();
    BEGIN TRY
        PRINT '############################################';
        PRINT 'Loading Silver Layer';
        PRINT '############################################';

        PRINT '==========================================';
        PRINT 'Loading CRM Tables';
        PRINT '==========================================';

        SET @start_time = GETDATE();
        PRINT '>> Truncating table: silver.crm_cust_info';
        TRUNCATE TABLE silver.crm_cust_info;
        PRINT '>> Loading data into table: silver.crm_cust_info';
        INSERT INTO silver.crm_cust_info(
            cst_id,
            cst_key,
            cst_firstname,
            cst_lastname,
            cst_marital_status,
            cst_gndr,
            cst_create_date
        )
        SELECT
        cst_id,
        cst_key,
        TRIM(cst_firstname) AS cst_firstname,
        TRIM(cst_lastname) AS cst_lastname,
        CASE WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
            WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
            ELSE 'n/a'
        END cst_marital_status,

        CASE WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
            WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
            ELSE 'n/a'
        END cst_gndr,
        cst_create_date
        FROM(
        SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
        FROM [DataWareHouse].[bronze].[crm_cust_info]
        WHERE cst_id IS NOT NULL
        )t WHERE flag_last = 1;
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        SET @start_time = GETDATE();
        PRINT '>> Truncating table: silver.crm_prd_info';
        TRUNCATE TABLE silver.crm_prd_info;
        PRINT '>> Loading data into table: silver.crm_prd_info';
        INSERT INTO silver.crm_prd_info(
            prd_id,
            cat_id,
            prd_key,
            prd_nm,
            prd_cost,
            prd_line,
            prd_start_dt,
            prd_end_dt
        )
        SELECT
        prd_id,
        REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
        SUBSTRING(prd_key, 7, LEN(prd_key)) AS prd_key,
        prd_nm,
        ISNULL(prd_cost, 0) AS prd_cost,
        CASE UPPER(TRIM(prd_line))
            WHEN 'M' THEN 'Mountain'
            WHEN 'R' THEN 'Road'
            WHEN 'T' THEN 'Touring'
            WHEN 'S' THEN 'other Sales'
            ELSE 'n/a'
        END AS prd_line,
        CAST(prd_start_dt AS DATE) AS prd_start_dt,
        CAST(LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt)-1 AS DATE) AS prd_end_dt
        FROM DataWareHouse.bronze.crm_prd_info;
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        SET @start_time = GETDATE();
        PRINT '>> Truncating table: silver.crm_sales_details';
        TRUNCATE TABLE silver.crm_sales_details;
        PRINT '>> Loading data into table: silver.crm_sales_details';
        INSERT INTO silver.crm_sales_details(
            sls_ord_num,
            sls_prd_key,
            sls_cust_id,
            sls_order_dt,
            sls_ship_dt,
            sls_due_dt,
            sls_sales,
            sls_quantity,
            sls_price
        )
        SELECT
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        CASE WHEN sls_order_dt = 0 OR LEN(sls_order_dt) != 8 THEN NULL
            ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE)
        END AS sls_order_dt,
        CASE WHEN sls_ship_dt = 0 OR LEN(sls_ship_dt) != 8 THEN 'n/a'
            ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
        END AS sls_ship_dt,
        CASE WHEN sls_due_dt = 0 OR LEN(sls_due_dt) != 8 THEN 'n/a'
            ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
        END AS sls_due_dt,
        CASE WHEN sls_sales IS NULL OR sls_sales <= 0 OR sls_sales != sls_quantity * ABS(sls_price) THEN sls_quantity * ABS(sls_price)
            ELSE sls_sales
        END AS sls_sales,
        sls_quantity,
        CASE WHEN sls_price IS NULL OR sls_price <= 0 THEN sls_sales / sls_quantity
            ELSE sls_price
        END AS sls_price
        FROM bronze.crm_sales_details;
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        PRINT '==========================================';
        PRINT 'Loading ERP Tables';
        PRINT '==========================================';

        SET @start_time = GETDATE();
        PRINT '>> Truncating table: silver.erp_cust_az12';
        TRUNCATE TABLE silver.erp_cust_az12;
        PRINT '>> Loading data into table: silver.erp_cust_az12';
        INSERT INTO silver.erp_cust_az12(
            cid,
            bdate,
            gen
        )
        SELECT
        CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
            ELSE cid
        END AS cid,
        CASE WHEN bdate > GETDATE() THEN NULL
            ELSE bdate
        END AS bdate,
        CASE WHEN UPPER(TRIM(gen)) LIKE 'M%' OR UPPER(TRIM(gen)) LIKE 'MALE%' THEN 'Male'
            WHEN UPPER(TRIM(gen)) LIKE 'F%' OR UPPER(TRIM(gen)) LIKE 'FEMALE%' THEN 'Female'
            ELSE 'n/a'
        END AS gen_cleaned
        FROM bronze.erp_cust_az12;
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        SET @start_time = GETDATE();
        PRINT '>> Truncating table: silver.erp_loc_a101';
        TRUNCATE TABLE silver.erp_loc_a101;
        PRINT '>> Loading data into table: silver.erp_loc_a101';
        INSERT INTO silver.erp_loc_a101(
            cid,
            cntry
        )
        SELECT
        REPLACE(cid, '-', '') cid,
        CASE WHEN UPPER(TRIM(clean_cntry)) LIKE 'US%' THEN 'United States'
            WHEN UPPER(TRIM(clean_cntry)) LIKE 'USA%' THEN 'United States'
            WHEN UPPER(TRIM(clean_cntry)) LIKE 'UNITED STATES%' THEN 'United States'
            WHEN UPPER(TRIM(clean_cntry)) IN ('UK', 'UNITED KINGDOM') THEN 'United Kingdom'
            WHEN UPPER(TRIM(clean_cntry)) IN ('DE', 'GERMANY', 'GER') THEN 'Germany'
            WHEN UPPER(TRIM(clean_cntry)) IN ('FR', 'FRANCE', 'FRA') THEN 'France'
            WHEN TRIM(clean_cntry) = '' OR cntry IS NULL THEN 'n/a'
            ELSE TRIM(clean_cntry)
        END AS cntry
        FROM (
            SELECT cid, cntry, REPLACE(REPLACE(cntry, CHAR(10), ''), CHAR(13), '') AS clean_cntry
            FROM bronze.erp_loc_a101
        ) t;
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';


        SET @start_time = GETDATE();
        PRINT '>> Truncating table: silver.erp_px_cat_g1v2';
        TRUNCATE TABLE silver.erp_px_cat_g1v2;
        PRINT '>> Loading data into table: silver.erp_px_cat_g1v2';
        INSERT INTO silver.erp_px_cat_g1v2(
            id,
            cat,
            subcat,
            maintenance
        )
        SELECT
        id,
        cat,
        subcat,
        REPLACE(REPLACE(maintenance, CHAR(10), ''), CHAR(13), '') maintenance
        FROM bronze.erp_px_cat_g1v2;
        SET @end_time = GETDATE();
        PRINT '>> Loading duration: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';

        SET @end_silver = GETDATE();

        PRINT '############################################';
        PRINT 'Silver Layer Loading Completed Successfully in ' + CAST(DATEDIFF(second, @start_silver, @end_silver) AS NVARCHAR) + ' seconds';
        PRINT '############################################';
    END TRY

    BEGIN CATCH
        PRINT  '==========================================';
        PRINT 'ERROR OCCURRED DURING SILVER LAYER LOADING: '
        PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Number: ' + CAST(ERROR_NUMBER() AS NVARCHAR);
        PRINT 'Error State: ' + CAST(ERROR_STATE() AS NVARCHAR);
        PRINT 'Error Line: ' + CAST(ERROR_LINE() AS NVARCHAR);
        PRINT  '==========================================';
    END CATCH
END;
GO

EXECUTE silver.load_silver;
GO