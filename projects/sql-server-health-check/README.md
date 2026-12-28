# SQL Server DBA Health Check

Read-only T-SQL diagnostics for routine database administration on SQL Server 2016+ (on-premises or Azure Virtual Machines).

## What it checks

| Check | Output |
| --- | --- |
| Database inventory | State, recovery model, read-only state, page verification, allocated data and log sizes |
| Backup recency | Last non-copy-only full and log backup, last differential backup, configurable age flags |
| Blocking | Currently blocked requests, blockers, database and wait duration |

## Runbook

1. Connect to a non-production SQL Server instance using an authorized account in SQL Server Management Studio (SSMS).
2. Open [health-check.sql](health-check.sql), review its queries, and adjust backup thresholds to the organization's recovery objectives.
3. Execute it on the intended instance and review all three result sets.
4. Investigate stale or missing backup history, offline databases, and persistent blocking according to your operational runbook.

The account needs access to relevant database metadata, local msdb backup history, and server-level monitoring permissions for complete blocking visibility. SQL Server 2022 and later may require VIEW SERVER PERFORMANCE STATE for this DMV; earlier versions use VIEW SERVER STATE. Ask your DBA for the least privileges needed. No data is modified by the script.

## Limitations

This is not an Azure SQL Database script. Backup history is local to the instance and can be pruned, restored, or distributed across replicas. A backup history entry does not prove restorability. File sizes are allocated sizes, not unused disk space. Blocking data is a point-in-time snapshot. Validate backup/restore recovery and availability-group policies separately.

The included script has been reviewed against SQL Server catalog documentation but has not been executed against a live SQL Server in this portfolio.

## Documentation

- [SQL Server backup history](https://learn.microsoft.com/en-us/sql/relational-databases/system-tables/backupset-transact-sql)
- [Database metadata](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-databases-transact-sql)
- [Current requests](https://learn.microsoft.com/en-us/sql/relational-databases/system-dynamic-management-views/sys-dm-exec-requests-transact-sql)
