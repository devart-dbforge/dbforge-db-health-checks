SELECT
    'PRIV-01' AS check_id,
    'warning' AS severity,
    p.name AS object_name,
    'excessive_server_privilege' AS metric,
    1 AS value,
    0 AS threshold,
    'Review this login and remove sysadmin, securityadmin, serveradmin or dbcreator membership if not required.' AS recommendation
FROM sys.server_principals AS p
INNER JOIN sys.server_role_members AS rm ON rm.member_principal_id = p.principal_id
INNER JOIN sys.server_principals AS r ON r.principal_id = rm.role_principal_id
WHERE p.type IN ('S', 'U', 'G', 'C', 'K', 'E', 'X')
AND r.name IN ('sysadmin', 'securityadmin', 'serveradmin', 'dbcreator')
GROUP BY p.name
ORDER BY object_name;
