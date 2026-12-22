SELECT DISTINCT
    'SCH-01' AS check_id,
    'warning' AS severity,
    SCHEMA_NAME(t.schema_id) + '.' + t.name AS object_name,
    'missing_foreign_key' AS metric,
    1 AS value,
    0 AS threshold,
    'Review this table and add a FOREIGN KEY constraint if referential integrity is required.' AS recommendation
FROM sys.tables AS t
INNER JOIN sys.columns AS c ON c.object_id = t.object_id
WHERE t.is_ms_shipped = 0
AND t.temporal_type <> 1
AND c.name LIKE N'%[_]id'
AND NOT EXISTS (
    SELECT 1
    FROM sys.indexes AS i
    INNER JOIN sys.index_columns AS ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
    WHERE i.object_id = t.object_id
    AND i.is_primary_key = 1
    AND ic.column_id = c.column_id
)
AND NOT EXISTS (
    SELECT 1
    FROM sys.foreign_key_columns AS fkc
    INNER JOIN sys.foreign_keys AS fk ON fk.object_id = fkc.constraint_object_id
    WHERE fkc.parent_object_id = t.object_id
    AND fkc.parent_column_id = c.column_id
)
ORDER BY object_name;
