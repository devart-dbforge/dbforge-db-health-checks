# SQL Server: Tables without a primary key – full article

**Check ID:** QUAL-01 · **Category:** QUAL · **Severity:** warning  
**Flags:** –  
**Tested on:** SQL Server 2025 (17.x)  
**Docker image:** `mcr.microsoft.com/mssql/server:2025-CU10-ubuntu-24.04`  
**Brief version:** [brief](QUAL-01-tables-without-a-primary-key.md)

---

## 0. Check passport

| Field | Value |
|-------|-------|
| Check ID | QUAL-01 |
| Category | QUAL |
| Provider | SQL Server |
| Scope | database-level |
| Object type | table |
| Reference version | SQL Server 2025 (17.x) |
| Minimum version | SQL Server 2016 |
| Severity | warning |
| Flags | – |
| Minimum permissions | `VIEW DEFINITION` |
| Expected overhead | low; metadata-only query. Performance benchmark: not performed. |
| Reads user data | no |
| Related checks | QUAL-02, HA-06, SCH-01 |

---

## 1. SQL Server: Tables without a primary key

QUAL-01 detects visible user tables in the current database that lack a PRIMARY KEY constraint, excluding Microsoft-shipped objects and active temporal history tables. Alternative unique indexes do not satisfy this check.

---

## 2. Why check this

A primary key provides a designated, engine-enforced row identifier. Applications that rely on primary-key metadata may have difficulty identifying rows without one. Other suitable unique keys can still guarantee row uniqueness. Duplicates can be detected without a primary key, but targeting an individual row may be difficult without another suitable unique key.

Transactional replication requires a primary key on published tables. Change Data Capture (CDC) can capture all changes without a primary key or unique index. Net-changes support requires a primary key or a suitable unique index specified through the capture-instance configuration.


---

## 3. Data sources

The query reads database-level system catalog views of the checked database:

- [`sys.tables`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-tables-transact-sql)
- [`sys.indexes`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-indexes-transact-sql)

The query does not read user table data.

---

## 4. Query

For database-wide metadata visibility, use database-level `VIEW DEFINITION` and verify that no additional restrictions limit the executing principal. An empty result under restricted visibility is inconclusive.

```sql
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
```

![Illustrative query result in sqlcmd](QUAL-01-tables-without-a-primary-key.png)

*Illustrative output from the original publication; not a complete record of all test scenarios.*

---

## 5. How to read the result

Check_id identifies which check produced the row.  
Severity is always 'warning' for this check.  
Object_name is the two-part schema.table name of the flagged table. The result uses an unquoted schema.table display name. Names containing dots can be ambiguous; verify the object identity in the catalog before remediation.  
Metric is the name of the measured property, not a count.  
Value is always 1, a binary flag meaning the problem was found on this object.  
Threshold is always 0, meaning any value above zero is a finding.  
Recommendation is the suggested corrective action for this specific object.  
The number of rows returned equals the number of flagged objects.  
Zero rows means no missing primary key was detected within the evaluated scope. A full-database pass requires sufficient metadata visibility.

---

## 6. Thresholds

| Rows returned | Assessment | Recommended action |
|---------------|------------|-------------------|
| 0 | No findings | None |
| 1 or more | Warning | Review each flagged table before treating it as a defect |

---

## 7. False positives and false negatives

**False positives.**
Staging tables, temporary landing tables, or bulk-load targets intentionally built
without a primary key may appear in results. If a table is designed to be transient
or is owned by a process that enforces uniqueness through application logic rather
than a database constraint, the finding may not represent a real problem. Review the
purpose of each flagged object before treating the finding as an action item.

**False negatives.**
The check queries the catalog for the absence of a PRIMARY KEY constraint. If a
PRIMARY KEY constraint is present in the catalog but its underlying index has been
disabled using ALTER INDEX, the constraint still appears in the catalog and the table
will not be reported by QUAL-01. A disabled primary key index means the constraint
cannot be enforced, but the catalog entry hides the problem from this check. That
condition should be investigated separately by examining index disable state.

**Edge case.**
A table with a UNIQUE index but no PRIMARY KEY constraint is flagged because this check tests the primary key designation. A future complementary check may evaluate suitable alternative unique keys, distinguishing enabled, unfiltered uniqueness from filtered or disabled indexes and considering the actual key columns. Ledger and external-table applicability has not been separately validated.

---

## 8. Reproduction

### 8.1 Environment

```
Server:       SQL Server 2025 (17.x)
Image:        mcr.microsoft.com/mssql/server:2025-CU10-ubuntu-24.04
Digest:       sha256:245f6b1c8903edae52cb20fa31419cefcde1a49938bb8c3447099011fc871ca3
OS:           Ubuntu 26.04
Hypervisor:   Xen
Docker:       Docker Engine 29.1.3
Container:    --cpus 2 --memory 4g
Port:         127.0.0.1:14335:1433
```

### 8.2 Lab setup

Warning: the baseline script forcibly drops an existing health_lab database and creates or reuses a diagnostic login with a fixed laboratory password. Use only a disposable instance. The script does not grant database-level VIEW DEFINITION; verify and grant the required access separately.

The lab database `health_lab` is created by [`lab/sql-server/baseline-db.sql`](../../lab/sql-server/baseline-db.sql).

### 8.3 Test scenarios

The reported test procedure restores the baseline, applies scenario-specific setup and executes the query under the diagnostic login. The scenario scripts and permission evidence are not included in the public archive.

**Scenario a-normal** – expected: no rows.

**Scenario b-problem** – expected: 1 row(s) – `lab.orders_no_pk`.

**Scenario c-edge** – expected: 1 row(s) – `lab.orders_unique_only`.

**Scenario d-temporal** – expected: no rows.

### 8.4 Verification

The original test report states that all 4 scenarios passed on 2026-12-19. The reported execution context was `diag_user` with `VIEW DEFINITION`.

| Scenario | Expected rows | Returned rows | Flagged objects | Result |
|----------|---------------|---------------|-----------------|--------|
| a-normal | 0 | 0 | – | passed |
| b-problem | 1 | 1 | `lab.orders_no_pk` | passed |
| c-edge | 1 | 1 | `lab.orders_unique_only` | passed |
| d-temporal | 0 | 0 | – | passed |

The original publication reports the scenario results above. The public archive does not include the scenario-specific setup scripts, runner or raw execution logs, so the complete scenario suite cannot be independently reproduced from this archive alone. The diagnostic SQL can be run manually in an isolated test instance after preparing the relevant fixtures and verifying permissions.

---

## 9. What to do next

Before adding a primary key, identify the column or combination of columns that
naturally and uniquely identifies each row. Consider whether the key should be
surrogate, such as an IDENTITY or SEQUENCE column, or natural, based on existing
business data. Verify that the candidate key contains no duplicates or NULL values and that every key column is defined as NOT NULL before adding the constraint. Assess space, logging and locking requirements.

When no clustered index exists, SQL Server normally creates a clustered primary key unless NONCLUSTERED is specified. Creating a clustered index on a heap can require rebuilding existing nonclustered indexes to change their row locators. If a suitable clustered index already exists, consider a nonclustered primary key.

On large tables, the ALTER TABLE ADD CONSTRAINT operation acquires a schema
modification lock and may cause blocking during the index build phase. Plan the
change for a maintenance window or use online index options where the edition and
table structure permit. Test the operation in a non-production environment first to
estimate duration and locking behavior before executing in production.

---

## 10. Safe to run on production

Production safety applies to the read-only diagnostic query only. Laboratory setup, cleanup and remediation may make disruptive changes and must be evaluated separately.

This check is read-only and accesses system catalog views only without reading user
data. It is expected to have low execution overhead on typical systems. Execution
time and resource usage may vary depending on the number of objects, concurrent DDL
activity, and server workload. Do not assume specific execution times or absence of
blocking without measuring on the target system.

---

## 11. Common misconceptions

Misconception 1: A table with a UNIQUE index has effectively the same guarantees as
a table with a PRIMARY KEY. This is incorrect. A UNIQUE index enforces uniqueness
but does not designate an official row identifier recognized by replication, some
ORMs, and certain SQL Server features. Transactional replication specifically
requires a PRIMARY KEY constraint on published tables and will not accept a UNIQUE
index as a substitute.

Misconception 2: Adding a nonclustered PRIMARY KEY automatically includes its key columns in all existing nonclustered indexes. This is incorrect. In disk-based rowstore tables, nonclustered indexes use a RID as the row locator for a heap, or the clustering key for a clustered table, including a uniqueifier where required. Adding a nonclustered primary key does not by itself change existing row locators.

---

## 12. Related checks

- **QUAL-02** – Planned; not yet published in this archive
- **HA-06** – Planned; not yet published in this archive
- **SCH-01** – [article](../sch/SCH-01-tables-without-a-foreign-key-reference.md)

---

## 13. Cleanup

Only on a disposable test instance, and after confirming that health_lab was created for this run, drop the lab database after testing. The following original cleanup command forcibly disconnects sessions and deletes the database:

```sql
USE master;
GO
ALTER DATABASE health_lab SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
DROP DATABASE health_lab;
GO
```

---

## 14. Sources

- [sys.tables (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-tables-transact-sql)
- [sys.indexes (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-indexes-transact-sql)
- [sys.sp_cdc_enable_table](https://learn.microsoft.com/en-us/sql/relational-databases/system-stored-procedures/sys-sp-cdc-enable-table-transact-sql)
- [SQL Server index architecture and design guide](https://learn.microsoft.com/en-us/sql/relational-databases/sql-server-index-design-guide)
- [Create primary keys](https://learn.microsoft.com/en-us/sql/relational-databases/tables/create-primary-keys)
- [Metadata visibility configuration](https://learn.microsoft.com/en-us/sql/relational-databases/security/metadata-visibility-configuration)
