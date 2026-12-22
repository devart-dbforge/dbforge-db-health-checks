# SQL Server: Tables without a foreign key reference

**Check ID:** SCH-01 · **Category:** SCH · **Severity:** warning  
**Flags:** –  
**Tested on:** SQL Server 2025 (17.x)

SCH-01 identifies visible user tables with at least one column matching the `_id` suffix under the applicable collation that is not part of a primary key or an outgoing foreign key. Microsoft-shipped objects and active temporal history tables are excluded. Findings are candidates for review, not confirmed missing relationships.

## Why check this

Foreign keys can enforce intended relationships and prevent orphaned references when enabled and appropriately validated. This check uses a naming heuristic, not a model of business relationships. A column ending in `_id` may represent an external identifier or another value for which no foreign key is appropriate. Review each candidate before adding a constraint.


## Query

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

## How to read the result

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

## Thresholds

| Rows returned | Assessment | Recommended action |
|---------------|------------|-------------------|
| 0 | No findings | None |
| 1 or more | Warning | Review each flagged table before treating it as a defect |

## What to do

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

## False positives and edge cases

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

A table that serves as a lookup or reference table, such as a status code table or
a category table, typically has only a primary key column and no columns ending in
_id that would qualify as a foreign key candidate. Such tables are intentionally
standalone and are not flagged by this check. The check applies only where at least
one column meets all three conditions simultaneously, that its name ends in _id,
that it is not the table's own primary key column, and that it is not already
covered by a foreign key constraint.

Columns in composite primary keys are excluded, so junction tables may be missed. Other naming conventions are outside scope. Existing foreign key definitions suppress findings even if disabled or untrusted.

## Common misconceptions

Misconception 1: Every table in a well-designed schema must have a foreign key. This
is incorrect. Lookup tables, reference tables, root aggregate tables, and certain
purpose-built structures have no parent to reference and are correct without any
foreign key. The requirement is not universal; it applies only to tables that are
designed to reference other tables.

Misconception 2: Application-level referential integrity makes database constraints redundant. Application checks can be bypassed. An enabled foreign key normally enforces applicable data modifications; disabled constraints are not enforced, untrusted constraints may not have validated all existing data, and NOT FOR REPLICATION has special behavior. Constraint state should be audited separately.

## Sources

- [sys.tables](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-tables-transact-sql)
- [Metadata visibility configuration](https://learn.microsoft.com/en-us/sql/relational-databases/security/metadata-visibility-configuration)
- [sys.foreign_keys](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-foreign-keys-transact-sql)

## Related checks

- **QUAL-01** – [article](../qual/QUAL-01-tables-without-a-primary-key.md)
- **QUAL-02** – Planned; not yet published in this archive

---

*For the full article with test environment, reported scenario results and reproduction limitations, see [full article](SCH-01-tables-without-a-foreign-key-reference-full.md).*
