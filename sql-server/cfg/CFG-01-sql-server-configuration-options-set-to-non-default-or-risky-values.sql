SELECT
    'CFG-01' AS check_id,
    'warning' AS severity,
    c.name AS object_name,
    'non_default_config_value' AS metric,
    1 AS value,
    0 AS threshold,
    'Review this configuration option and restore it to the documented default or document a business justification for the current value.' AS recommendation
FROM sys.configurations AS c
WHERE
    (c.name = 'cross db ownership chaining' AND c.value_in_use <> 0)
    OR (c.name = 'remote admin connections' AND c.value_in_use <> 0)
    OR (c.name = 'clr enabled' AND c.value_in_use <> 0)
    OR (c.name = 'Ad Hoc Distributed Queries' AND c.value_in_use <> 0)
    OR (c.name = 'Database Mail XPs' AND c.value_in_use <> 0)
    OR (c.name = 'scan for startup procs' AND c.value_in_use <> 0)
ORDER BY object_name;
