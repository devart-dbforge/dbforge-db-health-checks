# SQL Server: Users with excessive server-level privileges – full article

**Check ID:** PRIV-01 · **Category:** PRIV · **Severity:** warning  
**Flags:** –  
**Related guidance:** CIS SQL Server Benchmark (control-level mapping pending)  
**Tested on:** SQL Server 2025 (17.x)  
**Docker image:** `mcr.microsoft.com/mssql/server:2025-CU10-ubuntu-24.04`  
**Brief version:** [brief](PRIV-01-users-with-excessive-server-level-privileges.md)

---

## 0. Check passport

| Field | Value |
|-------|-------|
| Check ID | PRIV-01 |
| Category | PRIV |
| Provider | SQL Server |
| Scope | server-level |
| Object type | server principal |
| Reference version | SQL Server 2025 (17.x) |
| Minimum version | SQL Server 2012 |
| Severity | warning |
| Flags | – |
| Minimum permissions | `VIEW ANY DEFINITION` |
| Related guidance | CIS SQL Server Benchmark; control-level mapping pending |
| Expected overhead | low; metadata-only query. Performance benchmark: not performed. |
| Reads user data | no |
| Related checks | PRIV-02, SEC-01 |

---

## 1. SQL Server: Users with excessive server-level privileges

PRIV-01 lists visible server principals of the selected types that are direct members of sysadmin, securityadmin, serveradmin, or dbcreator. It returns one row per principal, not per role. Findings indicate privileged membership requiring review, not necessarily excessive privileges.

---

## 2. Why check this

Members of the sysadmin role bypass all permission checks and can perform
any action on the SQL Server instance, including reading, modifying, or
deleting any data, changing configuration, and managing other logins. A
single compromised or misused sysadmin account can result in a complete
loss of data confidentiality, integrity, and availability. Controlling
SQL Server privileges at this level is central to any database security
strategy.

Securityadmin can manage logins and grant, deny, or revoke extensive permissions. Microsoft recommends treating it as comparable to sysadmin in security risk; membership alone does not authorize directly modifying membership of every fixed server role. Serveradmin can change server-wide configuration and shut down the instance. Dbcreator can create, alter, drop, and restore databases. Review membership in all four roles against operational requirements.

---

## 3. Data sources

The query reads server-level system catalog views of the instance:

- [`sys.server_principals`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-server-principals-transact-sql)
- [`sys.server_role_members`](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-server-role-members-transact-sql)

The query does not read data from any user database.

---

## 4. Query

Minimum permissions: `VIEW ANY DEFINITION`.

```sql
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
```

![Illustrative query result in sqlcmd](PRIV-01-users-with-excessive-server-level-privileges.png)

*Illustrative output from the original publication; not a complete record of all test scenarios.*

---

## 5. How to read the result

Check_id identifies which check produced the row.  
All rows in this result set belong to PRIV-01.  
Severity is always 'warning' for this check, indicating that each finding requires human review and remediation judgment rather than automated action.  
Object_name is the name of the flagged server principal. The legacy metric name excessive_server_privilege indicates direct membership in at least one selected role; it does not establish that the privilege is excessive.  
Metric is the name of the measured property being evaluated for this object, not a numeric count.  
It indicates that at least one selected privileged role membership was detected; inspect server role membership separately to identify the matching roles.  
Value is always 1 for every row returned by this check.  
It is a binary flag meaning the problem condition was detected on this specific object.  
Threshold is always 0 for this check.  
Any value above zero constitutes a finding, so a value of 1 always exceeds the threshold.  
Recommendation is the suggested corrective action specific to the flagged login.  
Read this field alongside object_name to understand what action is proposed for each individual account.  
The number of rows returned equals the number of flagged server principal names.  
Zero rows means no matching direct role membership was found in the visible metadata. The query does not validate membership against an approved inventory or establish the absence of other elevated privileges.

---

## 6. Thresholds

| Rows returned | Assessment | Recommended action |
|---------------|------------|-------------------|
| 0 | No findings | None |
| 1 or more | Warning | Review each flagged login before treating it as a defect |

---

## 6a. Standards and compliance

Related guidance: CIS SQL Server Benchmark; control-level mapping pending. This query alone does not establish compliance.

- CIS SQL Server Benchmark

---

## 7. False positives and false negatives

**False positives.**
Legitimate DBA service accounts and designated administrative logins will
appear in the results if they hold membership in one of the four roles.
These are expected and do not represent a problem. The check flags all
members regardless of intent, so results must be compared against an
approved account inventory maintained by the DBA or security team.
Accounts that appear on the approved list should be documented and
acknowledged so that future reviews can focus on genuinely unexpected
entries.

**False negatives.**
This check does not compute effective permissions or resolve nested user-defined server roles and individual members of Windows or Entra groups. Direct grants such as CONTROL SERVER and other privilege paths are outside scope.

**Edge case.**
Disabled logins can still appear because membership persists. Disabling a login does not terminate existing sessions or necessarily block other access paths. Review dependencies and approved exceptions; do not remove or drop accounts automatically.

NT SERVICE accounts created automatically by SQL Server during installation
or feature setup may also appear. These accounts support internal SQL Server
components and their role membership may be required for correct operation.
Each NT SERVICE account must be evaluated individually against Microsoft
documentation for the relevant SQL Server version and feature set before
any membership is removed.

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

Server-level fixtures are reset by [`lab/sql-server/baseline-server.sql`](../../lab/sql-server/baseline-server.sql); each scenario creates its own test logins in `setup.sql`.

### 8.3 Test scenarios

The reported test procedure restores the baseline, applies scenario-specific setup and executes the query under the diagnostic login. The scenario scripts and permission evidence are not included in the public archive.

**Scenario a-normal** – reported expected: 3 rows for the original instance baseline. The count is environment-specific; record the exact baseline principal and role set before comparing additional findings.

**Scenario b-problem** – expected: 5 row(s) – `diag_test_sysadmin`, `diag_test_securityadmin` plus the built-in logins.

**Scenario c-edge** – expected: 4 row(s) – `diag_test_disabled_sysadmin` plus the built-in logins.

**Scenario d-serveradmin** – expected: 4 row(s) – `diag_test_serveradmin` plus the built-in logins.

**Scenario e-multi-role** – expected: 4 row(s) – `diag_test_multirole` plus the built-in logins.

### 8.4 Verification

The original test report states that all 5 scenarios passed on 2026-12-19. The reported execution context was `diag_user` with `VIEW ANY DEFINITION`.

| Scenario | Expected rows | Returned rows | Flagged objects | Result |
|----------|---------------|---------------|-----------------|--------|
| a-normal | 3 | 3 | built-in logins | passed |
| b-problem | 5 | 5 | `diag_test_securityadmin`, `diag_test_sysadmin`, built-in logins | passed |
| c-edge | 4 | 4 | `diag_test_disabled_sysadmin`, built-in logins | passed |
| d-serveradmin | 4 | 4 | `diag_test_serveradmin`, built-in logins | passed |
| e-multi-role | 4 | 4 | `diag_test_multirole`, built-in logins | passed |

The original publication reports the scenario results above. The public archive does not include the scenario-specific setup scripts, runner or raw execution logs, so the complete scenario suite cannot be independently reproduced from this archive alone. The diagnostic SQL can be run manually in an isolated test instance after preparing the relevant fixtures and verifying permissions.

---

## 9. What to do next

Before making any changes, verify the purpose of each flagged account by
consulting the DBA team, Active Directory owners, and application owners
as appropriate. Confirm whether the account is in active use, whether its
current role membership is intentional, and whether a less privileged
alternative role or permission set could satisfy its operational
requirements.

After validating requirements and dependencies, use `ALTER SERVER ROLE [role_name] DROP MEMBER [principal_name]` where applicable. Preserve administrative access and test the change before applying it to production. The sa principal cannot simply be removed from sysadmin.

For accounts that are no longer needed, plan retirement only after reviewing ownership, dependencies, active sessions and alternative access paths. Built-in and service principals require platform-specific review. Document approved exceptions and changes.

---

## 10. Safe to run on production

Production safety applies to the read-only diagnostic query only. Laboratory setup, cleanup and remediation may make disruptive changes and must be evaluated separately.

This check is read-only and accesses system catalog views only without
reading user data. It is expected to have low execution overhead on typical
systems. Execution time and resource usage may vary depending on the number
of objects, concurrent DDL activity, and server workload. Execution time and blocking behavior should be measured on the target system; no specific execution time or absence of blocking is guaranteed.

---

## 11. Common misconceptions

Misconception 1: A disabled login poses no risk because it cannot be used
to authenticate. This is incorrect because the fixed server role membership
persists while the login is disabled. If the login is re-enabled by any
means, the elevated privilege is immediately available. Disabled accounts with high-privilege memberships should still be reviewed. Remove memberships or retire the account only when the change is justified, dependencies have been checked, and continued administrative access is ensured.

Misconception 2: Removing an account from sysadmin will break SQL Server
or its core services. This is incorrect for application and user accounts
that were granted sysadmin unnecessarily. SQL Server itself relies on
specific internal and service accounts, not on arbitrary user logins, for
its operation. Removing sysadmin from an account that never required it
does not affect the instance, though the affected application or job must
be tested to confirm it functions correctly with reduced privileges.

---

## 12. Related checks

- **PRIV-02** – Planned; not yet published in this archive
- **SEC-01** – Planned; not yet published in this archive

---

## 13. Cleanup

Destroy the disposable test instance after the run, or restore only settings changed and remove only principals created by that run. Verify the resulting baseline. Do not execute laboratory cleanup against production.

---

## 14. Sources

- [sys.server_principals (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-server-principals-transact-sql)
- [sys.server_role_members (Transact-SQL)](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-server-role-members-transact-sql)
- [Server-level roles](https://learn.microsoft.com/en-us/sql/relational-databases/security/authentication-access/server-level-roles)
- [ALTER SERVER ROLE](https://learn.microsoft.com/en-us/sql/t-sql/statements/alter-server-role-transact-sql)
- [Security and permissions guide for SQL Server on Linux](https://learn.microsoft.com/en-us/sql/linux/security/permissions-guide)
- CIS SQL Server Benchmark (related guidance)
