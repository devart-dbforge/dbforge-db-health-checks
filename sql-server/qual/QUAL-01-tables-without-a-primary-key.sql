SELECT
    'QUAL-01' AS check_id,
    'warning' AS severity,
    SCHEMA_NAME(t.schema_id) + '.' + t.name AS object_name,
    'missing_primary_key' AS metric,
    1 AS value,
    0 AS threshold,
    'Review whether this table requires a PRIMARY KEY constraint.' AS recommendation
FROM sys.tables AS t
WHERE t.is_ms_shipped = 0
  AND t.temporal_type <> 1
  AND NOT EXISTS (
      SELECT 1
      FROM sys.indexes AS i
      WHERE i.object_id = t.object_id
        AND i.is_primary_key = 1
  )
ORDER BY object_name;
