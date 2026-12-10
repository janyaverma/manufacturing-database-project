USE data_manage_auto_project;
GO

-- 1. Enable xp_cmdshell temporarily
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
EXEC sp_configure 'xp_cmdshell', 1;
RECONFIGURE;
GO

-- 2. Set your exact local Windows directory path (must end with \)
DECLARE @ExportDir NVARCHAR(500) = 'C:\Users\anon-\OneDrive\Desktop\to_mac\projects\data_analytics\02_manufacturing_database_project\final\manufacturing_database_project\data\processed\';
DECLARE @ServerName NVARCHAR(255) = @@SERVERNAME;
DECLARE @DbName NVARCHAR(128) = DB_NAME();

-- Ensure target folder exists
DECLARE @MkdirCmd VARCHAR(1000) = 'if not exist "' + @ExportDir + '" mkdir "' + @ExportDir + '"';
EXEC xp_cmdshell @MkdirCmd, NO_OUTPUT;

-- 3. Loop through final cleaned tables (excluding staging tables) and export as CSVs
DECLARE @TableName NVARCHAR(128);
DECLARE @Headers VARCHAR(MAX);
DECLARE @Columns VARCHAR(MAX);
DECLARE @ViewSql NVARCHAR(MAX);
DECLARE @BcpCmd VARCHAR(8000);

DECLARE table_cursor CURSOR FOR
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
  AND TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME NOT IN ('Dummy', 'employees_raw', 'processed')
ORDER BY TABLE_NAME;

OPEN table_cursor;
FETCH NEXT FROM table_cursor INTO @TableName;

WHILE @@FETCH_STATUS = 0
BEGIN
    SELECT 
        -- Added AS [ColumnName] alias so CREATE VIEW succeeds
        @Headers = STRING_AGG('''' + COLUMN_NAME + ''' AS ' + QUOTENAME(COLUMN_NAME), ','),
        @Columns = STRING_AGG(
            CASE 
                WHEN DATA_TYPE IN ('varchar', 'nvarchar', 'char', 'nchar', 'text', 'ntext')
                    THEN 'ISNULL(''"'' + REPLACE(CAST(' + QUOTENAME(COLUMN_NAME) + ' AS VARCHAR(MAX)), ''"'', ''""'') + ''"'', '''')'
                WHEN DATA_TYPE IN ('datetime', 'datetime2', 'smalldatetime')
                    THEN 'ISNULL(CONVERT(VARCHAR(23), ' + QUOTENAME(COLUMN_NAME) + ', 121), '''')'
                WHEN DATA_TYPE = 'date'
                    THEN 'ISNULL(CONVERT(VARCHAR(10), ' + QUOTENAME(COLUMN_NAME) + ', 23), '''')'
                ELSE 'ISNULL(CAST(' + QUOTENAME(COLUMN_NAME) + ' AS VARCHAR(MAX)), '''')'
            END,
            ','
        )
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = @TableName
      AND TABLE_SCHEMA = 'dbo';

    -- Drop temp view if left over from an earlier run
    EXEC('DROP VIEW IF EXISTS dbo.vw_temp_bcp_export;');

    -- Create temporary view with explicit column aliases on row 1
    SET @ViewSql = 'CREATE VIEW dbo.vw_temp_bcp_export AS SELECT ' + @Headers + ' UNION ALL SELECT ' + @Columns + ' FROM dbo.' + QUOTENAME(@TableName) + ';';
    EXEC sp_executesql @ViewSql;

    -- Export the view cleanly using bcp out
    SET @BcpCmd = 'bcp "' + @DbName + '.dbo.vw_temp_bcp_export" out "' + @ExportDir + @TableName + '.csv" -c -t, -T -u -S "' + @ServerName + '"';
    
    PRINT 'Exporting ' + @TableName + '.csv...';
    EXEC xp_cmdshell @BcpCmd;

    -- Clean up temporary view
    EXEC('DROP VIEW IF EXISTS dbo.vw_temp_bcp_export;');

    FETCH NEXT FROM table_cursor INTO @TableName;
END

CLOSE table_cursor;
DEALLOCATE table_cursor;
GO

-- 4. Disable xp_cmdshell again for security
EXEC sp_configure 'xp_cmdshell', 0;
RECONFIGURE;
EXEC sp_configure 'show advanced options', 0;
RECONFIGURE;
GO

--5. Save the .bak file for this database
BACKUP DATABASE [data_manage_auto_project]
TO DISK = 'C:\Program Files\Microsoft SQL Server\MSSQL17.SQLEXPRESS\MSSQL\Backup\data_manage_auto_project.bak'
WITH FORMAT,
     MEDIANAME = 'SQLServerBackups',
     NAME = 'Full Backup of data_manage_auto_project';

