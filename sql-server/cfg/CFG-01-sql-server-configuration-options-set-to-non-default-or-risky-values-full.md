# SQL Server: SQL Server configuration options set to non-default or risky values – full article

**Check ID:** CFG-01 · **Category:** CFG · **Severity:** warning  
**Flags:** –  
**Related guidance:** CIS SQL Server Benchmark (control-level mapping pending)  
**Tested on:** SQL Server 2025 (17.x)  
**Docker image:** `mcr.microsoft.com/mssql/server:2025-CU10-ubuntu-24.04`  
**Brief version:** [brief](CFG-01-sql-server-configuration-options-set-to-non-default-or-risky-values.md)

---

## 0. Check passport

| Field | Value |
|-------|-------|
| Check ID | CFG-01 |
| Category | CFG |
| Provider | SQL Server |
| Scope | server-level |
| Object type | configuration |
| Reference version | SQL Server 2025 (17.x) |
| Minimum version | SQL Server 2016 |
| Severity | warning |
| Flags | – |
| Minimum permissions | public (2016–2019); `VIEW SERVER PERFORMANCE STATE` (2022+) |
| Related guidance | CIS SQL Server Benchmark; control-level mapping pending |
| Expected overhead | low; metadata-only query. Performance benchmark: not performed. |
| Reads user data | no |
| Related checks | PRIV-01, SEC-01 |

---

## 1. SQL Server: SQL Server configuration options set to non-default or risky values

CFG-01 checks the current running values of six explicitly selected server configuration options against a zero-value policy baseline: cross db ownership chaining, remote admin connections, clr enabled, Ad Hoc Distributed Queries, Database Mail XPs, and scan for startup procs. It is not a comprehensive configuration drift or security audit.

---

## 2. Why check this

Periodic review of the six tracked options can reveal configuration changes that require investigation. The expected zero values represent the policy used by this check, not universally safe settings. Remote dedicated administrator connections (DAC), Database Mail, CLR and other capabilities may be intentionally enabled under approved controls. Ole Automation Procedures and xp_cmdshell are outside the current query scope.


---

## 3. Data sources

The query reads server-level system catalog views of the instance:

- [`sys.configurations`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-configurations-transact-sql)

The query does not read data from any user database.

---

## 4. Query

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

---

## 5. How to read the result

Check_id identifies which check produced the row.  
Severity is always 'warning' for this check.  
Object_name is the name of the flagged configuration option as it appears in sys.configurations.  
Metric is the name of the measured property, not a count.  
Value is always 1, a binary flag meaning the problem was found on this object.  
Threshold is always 0, meaning any value above zero is a finding.  
Recommendation is the suggested corrective action for this specific object.  
The number of rows returned equals the number of flagged configuration options. The binary value does not expose the actual running or configured value; inspect sys.configurations separately.  
Zero rows means no running-value deviations were detected for the applicable tracked options. It does not establish that every configuration option is safe or that pending changes are absent. Options absent from sys.configurations on the target platform are not evaluated. Verify their availability before interpreting a zero-row result as full coverage.

---

## 6. Thresholds

| Rows returned | Assessment | Recommended action |
|---------------|------------|-------------------|
| 0 | No findings | None |
| 1 or more | Warning | Review each flagged configuration before treating it as a defect |

---

## 6a. Standards and compliance

Review against your approved security baseline. CIS SQL Server Benchmark is related guidance; control-level mapping is pending and this query alone does not establish compliance.

- CIS SQL Server Benchmark

---

## 7. False positives and false negatives

**False positives.**
Some environments intentionally require nonzero values for tracked options, such as Database Mail XPs or remote admin connections. Review findings against an approved configuration baseline; the query cannot distinguish approved exceptions from unintended changes.

**False negatives.**
This check only evaluates options that are listed in its zero-value policy baseline. A configuration option that has been changed but is not yet
included in that list will not be flagged. Additionally, options that affect
security at the database level rather than the instance level, such as database
scoped configurations or permissions, are outside the scope of this check.

**Edge case.**
The check evaluates `value_in_use`, not the configured value or historical changes. A different configured value may be pending application or restart. Review `value`, `value_in_use`, and `is_dynamic` separately.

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

Warning: use a disposable instance only. The baseline changes instance settings, reuses or creates a diagnostic login with a fixed laboratory password, and drops matching diag_test_* logins. It does not establish every required test setting or permission.

Server-level fixtures are reset by [`lab/sql-server/baseline-server.sql`](../../lab/sql-server/baseline-server.sql); each scenario creates its own test configurations in `setup.sql`.

### 8.3 Test scenarios

The reported test procedure restores the baseline, applies scenario-specific setup and executes the query under the diagnostic login. The scenario scripts and permission evidence are not included in the public archive.

The reported scenarios do not establish coverage of all six options or configured-versus-running state.

**Scenario a-normal** – expected: no rows.

**Scenario b-problem** – expected: 1 row(s) – `cross db ownership chaining`.

**Scenario c-edge** – expected: no rows.

### 8.4 Verification

The original test report states that all 3 scenarios passed on 2026-12-19. The reported execution context was `diag_user` with `VIEW SERVER STATE`.

| Scenario | Expected rows | Returned rows | Flagged objects | Result |
|----------|---------------|---------------|-----------------|--------|
| a-normal | 0 | 0 | – | passed |
| b-problem | 1 | 1 | `cross db ownership chaining` | passed |
| c-edge | 0 | 0 | – | passed |

The original publication reports the scenario results above. The public archive does not include the scenario-specific setup scripts, runner or raw execution logs, so the complete scenario suite cannot be independently reproduced from this archive alone. The diagnostic SQL can be run manually in an isolated test instance after preparing the relevant fixtures and verifying permissions.

---

## 9. What to do next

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

---

## 10. Safe to run on production

Production safety applies to the read-only diagnostic query only. Laboratory setup, cleanup and remediation may make disruptive changes and must be evaluated separately.

This check is read-only and accesses system catalog views only without reading
user data.
It is expected to have low execution overhead on typical systems.
Execution time and resource usage may vary depending on the number of objects,
concurrent DDL activity, and server workload.
Execution time and blocking behavior should be measured on the target system; no specific execution time or absence of blocking is guaranteed.

---

## 11. Common misconceptions

Misconception 1: If SQL Server is running normally and no errors appear, the
configuration must be safe. This is wrong because risky configuration options
do not cause errors on their own. They expand attack surface or enable dangerous
capabilities silently, and the harm only becomes visible when those capabilities
are exploited.

Misconception 2: A configured value of zero guarantees that the check will not report the option. The query evaluates the running value only; a configured change may still be pending application or restart.

---

## 12. Related checks

- **PRIV-01** – [article](../priv/PRIV-01-users-with-excessive-server-level-privileges.md)
- **SEC-01** – Planned; not yet published in this archive

---

## 13. Cleanup

Destroy the disposable test instance after the run, or restore only settings changed and remove only principals created by that run. Verify the resulting baseline. Do not execute laboratory cleanup against production.

---

## 14. Sources

- [sys.configurations (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-configurations-transact-sql)
- [Server configuration: remote admin connections](https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/remote-admin-connections-server-configuration-option)
- CIS SQL Server Benchmark (related guidance)
