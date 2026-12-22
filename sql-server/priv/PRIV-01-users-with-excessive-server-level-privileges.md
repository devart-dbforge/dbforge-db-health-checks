# SQL Server: Users with excessive server-level privileges

**Check ID:** PRIV-01 · **Category:** PRIV · **Severity:** warning  
**Flags:** –  
**Related guidance:** CIS SQL Server Benchmark (control-level mapping pending)  
**Tested on:** SQL Server 2025 (17.x)

PRIV-01 lists visible server principals of the selected types that are direct members of sysadmin, securityadmin, serveradmin, or dbcreator. It returns one row per principal, not per role. Findings indicate privileged membership requiring review, not necessarily excessive privileges.

## Why check this

Members of the sysadmin role bypass all permission checks and can perform
any action on the SQL Server instance, including reading, modifying, or
deleting any data, changing configuration, and managing other logins. A
single compromised or misused sysadmin account can result in a complete
loss of data confidentiality, integrity, and availability. Controlling
SQL Server privileges at this level is central to any database security
strategy.

Securityadmin can manage logins and grant, deny, or revoke extensive permissions. Microsoft recommends treating it as comparable to sysadmin in security risk; membership alone does not authorize directly modifying membership of every fixed server role. Serveradmin can change server-wide configuration and shut down the instance. Dbcreator can create, alter, drop, and restore databases. Review membership in all four roles against operational requirements.

## Query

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

## How to read the result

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

## Thresholds

| Rows returned | Assessment | Recommended action |
|---------------|------------|-------------------|
| 0 | No findings | None |
| 1 or more | Warning | Review each flagged login before treating it as a defect |

## What to do

Before making any changes, verify the purpose of each flagged account by
consulting the DBA team, Active Directory owners, and application owners
as appropriate. Confirm whether the account is in active use, whether its
current role membership is intentional, and whether a less privileged
alternative role or permission set could satisfy its operational
requirements.

After validating requirements and dependencies, use `ALTER SERVER ROLE [role_name] DROP MEMBER [principal_name]` where applicable. Preserve administrative access and test the change before applying it to production. The sa principal cannot simply be removed from sysadmin.

For accounts that are no longer needed, plan retirement only after reviewing ownership, dependencies, active sessions and alternative access paths. Built-in and service principals require platform-specific review. Document approved exceptions and changes.

## False positives and edge cases

Legitimate DBA service accounts and designated administrative logins will
appear in the results if they hold membership in one of the four roles.
These are expected and do not represent a problem. The check flags all
members regardless of intent, so results must be compared against an
approved account inventory maintained by the DBA or security team.
Accounts that appear on the approved list should be documented and
acknowledged so that future reviews can focus on genuinely unexpected
entries.

Disabled logins can still appear because membership persists. Disabling a login does not terminate existing sessions or necessarily block other access paths. Review dependencies and approved exceptions; do not remove or drop accounts automatically.

NT SERVICE accounts created automatically by SQL Server during installation
or feature setup may also appear. These accounts support internal SQL Server
components and their role membership may be required for correct operation.
Each NT SERVICE account must be evaluated individually against Microsoft
documentation for the relevant SQL Server version and feature set before
any membership is removed.

The check does not resolve nested roles, group members or effective permissions. Built-in memberships vary by instance and platform.

## Common misconceptions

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

## Sources

- [Server-level roles](https://learn.microsoft.com/en-us/sql/relational-databases/security/authentication-access/server-level-roles)
- [ALTER SERVER ROLE](https://learn.microsoft.com/en-us/sql/t-sql/statements/alter-server-role-transact-sql)
- [sys.server_principals](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-server-principals-transact-sql), [sys.server_role_members](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-server-role-members-transact-sql)
- [Security and permissions guide for SQL Server on Linux](https://learn.microsoft.com/en-us/sql/linux/security/permissions-guide)

## Related checks

- **PRIV-02** – Planned; not yet published in this archive
- **SEC-01** – Planned; not yet published in this archive

---

*For the full article with test environment, reported scenario results and reproduction limitations, see [full article](PRIV-01-users-with-excessive-server-level-privileges-full.md).*
