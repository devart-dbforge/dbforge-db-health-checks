# SQL Server: Tables without a foreign key reference – full article

**Check ID:** SCH-01 · **Category:** SCH · **Severity:** warning  
**Flags:** –  
**Tested on:** SQL Server 2025 (17.x)  
**Docker image:** `mcr.microsoft.com/mssql/server:2025-CU10-ubuntu-24.04`  
**Brief version:** [brief](SCH-01-tables-without-a-foreign-key-reference.md)

---

## 0. Check passport

| Field | Value |
|-------|-------|
| Check ID | SCH-01 |
| Category | SCH |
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
| Related checks | QUAL-01, QUAL-02 |

---

## 1. SQL Server: Tables without a foreign key reference

SCH-01 identifies visible user tables with at least one column matching the `_id` suffix under the applicable collation that is not part of a primary key or an outgoing foreign key. Microsoft-shipped objects and active temporal history tables are excluded. Findings are candidates for review, not confirmed missing relationships.

---

## 2. Why check this

Foreign keys can enforce intended relationships and prevent orphaned references when enabled and appropriately validated. This check uses a naming heuristic, not a model of business relationships. A column ending in `_id` may represent an external identifier or another value for which no foreign key is appropriate. Review each candidate before adding a constraint.


---

## 3. Data sources

The query reads database-level system catalog views of the checked database:

- [`sys.tables`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-tables-transact-sql)
- [`sys.columns`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-columns-transact-sql)
- [`sys.indexes`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-indexes-transact-sql)
- [`sys.index_columns`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-index-columns-transact-sql)
- [`sys.foreign_key_columns`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-foreign-key-columns-transact-sql)
- [`sys.foreign_keys`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-foreign-keys-transact-sql)

The query does not read user table data.

---

## 4. Query

For database-wide metadata visibility, use database-level `VIEW DEFINITION` and verify that no additional restrictions limit the executing principal. An empty result under restricted visibility is inconclusive.

```sql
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
```

![Illustrative query result in sqlcmd](SCH-01-tables-without-a-foreign-key-reference.png)

*Illustrative output from the original publication; not a complete record of all test scenarios.*

---

## 5. How to read the result

Check_id identifies which check produced the row.  
All rows from this check carry the identifier SCH-01.  
Severity is always 'warning' for this check, indicating a structural concern that requires review but is not automatically a critical failure.  
Object_name is the two-part schema.table name of the flagged table, for example dbo.OrderLine.  
This is the table that contains the unconstrained _id column. The result uses an unquoted schema.table display name. Names containing dots can be ambiguous; verify the object identity in the catalog before remediation. DISTINCT may collapse identical display names. The legacy metric name missing_foreign_key identifies a naming-based candidate for review, not a confirmed missing relationship.  
Metric is the name of the measured property being evaluated, not a numeric count.  
It describes what aspect of the object was examined.  
Value is always 1 for each flagged row.  
It is a binary flag meaning the problem condition was detected on this object.  
It does not represent a count of columns.  
Threshold is always 0.  
Any value above zero constitutes a finding.  
A value of 1 with a threshold of 0 means the check did not pass for this object.  
Recommendation is the suggested corrective action tailored to the specific object named in that row.  
Read it in conjunction with object_name.  
The total number of rows returned equals the number of flagged tables.  
Zero rows means no qualifying unconstrained `_id` columns were detected within the evaluated scope. It does not establish that all intended relationships have foreign keys or that referential integrity is guaranteed. Full coverage requires sufficient metadata visibility.

---

## 6. Thresholds

| Rows returned | Assessment | Recommended action |
|---------------|------------|-------------------|
| 0 | No findings | None |
| 1 or more | Warning | Review each flagged table before treating it as a defect |

---

## 7. False positives and false negatives

**False positives.**
Not every _id column represents a foreign key relationship that must be enforced
with a constraint. Legitimate exceptions include staging or landing tables that
temporarily hold raw data before transformation, denormalized reporting tables where
referential integrity is intentionally relaxed for performance, tables that store
archived or historical snapshots where parent records may no longer exist by design,
and tables where the _id column stores an external system identifier that has no
corresponding parent table in this database.

Each finding must be evaluated individually against the table's documented purpose
before any corrective action is taken. The check flags candidates for review, not
confirmed defects.

**False negatives.**
Columns participating in a primary key are excluded, including columns in composite primary keys. A junction table with a composite primary key may therefore be missed even when foreign keys are absent. Naming conventions other than `_id` are outside scope. A foreign key on a different column does not suppress an otherwise qualifying candidate. The check does not infer the intended referenced table or assess whether existing foreign keys are enabled or trusted.

**Edge case.**
A table that serves as a lookup or reference table, such as a status code table or
a category table, typically has only a primary key column and no columns ending in
_id that would qualify as a foreign key candidate. Such tables are intentionally
standalone and are not flagged by this check. The check applies only where at least
one column meets all three conditions simultaneously, that its name ends in _id,
that it is not the table's own primary key column, and that it is not already
covered by a foreign key constraint.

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

**Scenario b-problem** – expected: 1 row(s) – `lab.orders_no_fk`.

**Scenario c-edge** – expected: no rows.

**Scenario d-partial-fk** – expected: 1 row(s) – `lab.order_lines`.

**Scenario e-like-wildcard** – expected: no rows.

**Scenario f-two-uncovered** – expected: 1 row(s) – `lab.two_uncovered`.

### 8.4 Verification

The original test report states that all 6 scenarios passed on 2026-12-19. The reported execution context was `diag_user` with `VIEW DEFINITION`.

| Scenario | Expected rows | Returned rows | Flagged objects | Result |
|----------|---------------|---------------|-----------------|--------|
| a-normal | 0 | 0 | – | passed |
| b-problem | 1 | 1 | `lab.orders_no_fk` | passed |
| c-edge | 0 | 0 | – | passed |
| d-partial-fk | 1 | 1 | `lab.order_lines` | passed |
| e-like-wildcard | 0 | 0 | – | passed |
| f-two-uncovered | 1 | 1 | `lab.two_uncovered` | passed |

The original publication reports the scenario results above. The public archive does not include the scenario-specific setup scripts, runner or raw execution logs, so the complete scenario suite cannot be independently reproduced from this archive alone. The diagnostic SQL can be run manually in an isolated test instance after preparing the relevant fixtures and verifying permissions.

---

## 9. What to do next

Review the candidate columns and confirm whether a foreign key relationship is intended before adding a constraint. The result identifies tables, not individual columns. Inspect their metadata to identify candidates; consider composite keys, NULL semantics and the intended referenced unique key.

First, verify that the column is genuinely intended to reference another table and
that the referenced table and column have been identified correctly. Do not create
a constraint based on naming convention alone without confirming the relationship.

Second, check the existing data for violations before creating the constraint. When adding a foreign key with validation of existing data (WITH CHECK), the operation fails if qualifying child rows violate the intended relationship. Verify the referenced primary key or other eligible unique key, composite-key and NULL semantics. Resolve violations before creating a trusted constraint.

Third, consider whether the table is a staging, archive, or reporting structure
where adding a constraint would be inappropriate or harmful to existing processes.
If the table is intentionally unconstrained, document that decision and suppress
the finding through the appropriate process for your environment rather than adding
an unnecessary constraint.

Fourth, assess the impact on write performance and on existing ETL or bulk load
operations, since enabled foreign key constraints are checked on applicable data modifications
and may require adjustments to load procedures.

Finally, if the relationship is valid and the data is clean, create the constraint
with appropriate naming conventions and test in a non-production environment before
applying the change to production.

---

## 10. Safe to run on production

Production safety applies to the read-only diagnostic query only. Laboratory setup, cleanup and remediation may make disruptive changes and must be evaluated separately.

This check is read-only and accesses system catalog views only without reading user
data. It is expected to have low execution overhead on typical systems. Execution
time and resource usage may vary depending on the number of objects, concurrent DDL
activity, and server workload. Execution time and blocking behavior should be measured on the target system; no specific execution time or absence of blocking is guaranteed.

---

## 11. Common misconceptions

Misconception 1: Every table in a well-designed schema must have a foreign key. This
is incorrect. Lookup tables, reference tables, root aggregate tables, and certain
purpose-built structures have no parent to reference and are correct without any
foreign key. The requirement is not universal; it applies only to tables that are
designed to reference other tables.

Misconception 2: Application-level referential integrity makes database constraints redundant. Application checks can be bypassed. An enabled foreign key normally enforces applicable data modifications; disabled constraints are not enforced, untrusted constraints may not have validated all existing data, and NOT FOR REPLICATION has special behavior. Constraint state should be audited separately.

---

## 12. Related checks

- **QUAL-01** – [article](../qual/QUAL-01-tables-without-a-primary-key.md)
- **QUAL-02** – Planned; not yet published in this archive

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
- [sys.columns (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-columns-transact-sql)
- [sys.indexes (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-indexes-transact-sql)
- [sys.index_columns (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-index-columns-transact-sql)
- [sys.foreign_key_columns (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-foreign-key-columns-transact-sql)
- [sys.foreign_keys (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-foreign-keys-transact-sql)
- [Metadata visibility configuration](https://learn.microsoft.com/en-us/sql/relational-databases/security/metadata-visibility-configuration)
