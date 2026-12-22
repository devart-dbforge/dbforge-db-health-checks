# dbForge Database Benchmark & Health Checks

Each check includes a read-only SQL file, a brief article, a full article and an illustrative screenshot.

Run the diagnostic SQL in the appropriate database or server context after verifying the documented version and permissions. Findings require review; an empty result is not proof of health if metadata visibility or applicability is uncertain.

**Laboratory safety:** the scripts in `lab/sql-server` are for disposable test instances only. They can delete databases and logins and change server configuration. The public archive does not include the scenario runner, scenario-specific setup or raw test logs. Published test results are historical reports, not independently reproduced results. No performance benchmark is supplied.

<!-- categories:start -->
## Check categories

| Category | Prefix |
|---|---|
| Configuration and installed features | [CFG](sql-server/cfg) |
| Data quality and integrity | [QUAL](sql-server/qual) |
| Privacy and sensitive data | [PRIV](sql-server/priv) |
| Schema hygiene | [SCH](sql-server/sch) |
<!-- categories:end -->
