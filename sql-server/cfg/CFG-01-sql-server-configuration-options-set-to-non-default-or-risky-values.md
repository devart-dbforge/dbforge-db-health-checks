# SQL Server: SQL Server configuration options set to non-default or risky values

**Check ID:** CFG-01 · **Category:** CFG · **Severity:** warning  
**Flags:** –  
**Related guidance:** CIS SQL Server Benchmark (control-level mapping pending)  
**Tested on:** SQL Server 2025 (17.x)

CFG-01 checks the current running values of six explicitly selected server configuration options against a zero-value policy baseline: cross db ownership chaining, remote admin connections, clr enabled, Ad Hoc Distributed Queries, Database Mail XPs, and scan for startup procs. It is not a comprehensive configuration drift or security audit.

## Why check this

Periodic review of the six tracked options can reveal configuration changes that require investigation. The expected zero values represent the policy used by this check, not universally safe settings. Remote dedicated administrator connections (DAC), Database Mail, CLR and other capabilities may be intentionally enabled under approved controls. Ole Automation Procedures and xp_cmdshell are outside the current query scope.


## Query

Documented permissions for `sys.configurations`: membership in public on SQL Server 2016–2019; `VIEW SERVER PERFORMANCE STATE` on SQL Server 2022 and later. The reported laboratory run used `VIEW SERVER STATE`; the narrower permission has not been independently verified here.

```sql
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
```

![Illustrative query result in sqlcmd](CFG-01-sql-server-configuration-options-set-to-non-default-or-risky-values.png)

*Illustrative output from the original publication; not a complete record of all test scenarios.*

## How to read the result

Check_id identifies which check produced the row.  
Severity is always 'warning' for this check.  
Object_name is the name of the flagged configuration option as it appears in sys.configurations.  
Metric is the name of the measured property, not a count.  
Value is always 1, a binary flag meaning the problem was found on this object.  
Threshold is always 0, meaning any value above zero is a finding.  
Recommendation is the suggested corrective action for this specific object.  
The number of rows returned equals the number of flagged configuration options. The binary value does not expose the actual running or configured value; inspect sys.configurations separately.  
Zero rows means no running-value deviations were detected for the applicable tracked options. It does not establish that every configuration option is safe or that pending changes are absent. Options absent from sys.configurations on the target platform are not evaluated. Verify their availability before interpreting a zero-row result as full coverage.

## Thresholds

| Rows returned | Assessment | Recommended action |
|---------------|------------|-------------------|
| 0 | No findings | None |
| 1 or more | Warning | Review each flagged configuration before treating it as a defect |

## What to do

For each flagged option, determine whether the non-default value is intentional
and approved. Review change history, ticket records, or application documentation
before making any change. Reverting a setting that a running application depends
on can cause failures.

If a change is not approved or no longer required, plan a controlled change to the approved target value using sp_configure and RECONFIGURE where appropriate. Consider dependencies and restart requirements. Do not automatically restore a default solely because this query returned a finding.

Some options take effect immediately after RECONFIGURE. Others require a service
restart to fully apply. Consult the Microsoft documentation for the specific
option before proceeding in a production environment.

After remediation, re-run the check and verify the actual running value against the approved target. A justified nonzero value may continue to produce a finding; document it as an approved exception.
Document any options that are intentionally left at non-default values so that
future reviews can distinguish approved exceptions from new findings.

## False positives and edge cases

Some environments intentionally require nonzero values for tracked options, such as Database Mail XPs or remote admin connections. Review findings against an approved configuration baseline; the query cannot distinguish approved exceptions from unintended changes.

The check evaluates `value_in_use`, not the configured value or historical changes. A different configured value may be pending application or restart. Review `value`, `value_in_use`, and `is_dynamic` separately.

## Common misconceptions

Misconception 1: If SQL Server is running normally and no errors appear, the
configuration must be safe. This is wrong because risky configuration options
do not cause errors on their own. They expand attack surface or enable dangerous
capabilities silently, and the harm only becomes visible when those capabilities
are exploited.

Misconception 2: A configured value of zero guarantees that the check will not report the option. The query evaluates the running value only; a configured change may still be pending application or restart.

## Sources

- [sys.configurations](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-configurations-transact-sql)
- [Server configuration: remote admin connections](https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/remote-admin-connections-server-configuration-option)

## Related checks

- **PRIV-01** – [article](../priv/PRIV-01-users-with-excessive-server-level-privileges.md)
- **SEC-01** – Planned; not yet published in this archive

---

*For the full article with test environment, reported scenario results and reproduction limitations, see [full article](CFG-01-sql-server-configuration-options-set-to-non-default-or-risky-values-full.md).*
