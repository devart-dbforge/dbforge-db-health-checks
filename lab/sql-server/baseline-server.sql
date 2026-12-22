-- Server-level fixtures (logins, server roles)
-- populated per-article by scenario setup.sql

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'diag_user')
    CREATE LOGIN diag_user WITH PASSWORD = 'Diag$ecure1!';
GO

EXEC sp_configure 'show advanced options', 1; RECONFIGURE;
EXEC sp_configure 'remote admin connections', 0; RECONFIGURE;
EXEC sp_configure 'cross db ownership chaining', 0; RECONFIGURE;
EXEC sp_configure 'show advanced options', 0; RECONFIGURE;
GO

-- drop every test login left by any scenario (diag_test_*), so scenarios stay isolated
DECLARE @login sysname, @sql nvarchar(400);
DECLARE test_logins CURSOR LOCAL FAST_FORWARD FOR
    SELECT name FROM sys.server_principals
    WHERE name LIKE 'diag[_]test[_]%' AND type IN ('S', 'U', 'G');
OPEN test_logins;
FETCH NEXT FROM test_logins INTO @login;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'DROP LOGIN ' + QUOTENAME(@login) + N';';
    EXEC sys.sp_executesql @sql;
    FETCH NEXT FROM test_logins INTO @login;
END;
CLOSE test_logins;
DEALLOCATE test_logins;
GO
