# Oracle DBA Health Check

A read-only Oracle Database 19c diagnostic runbook for reviewing instance availability, tablespace capacity, session blocking, and recent RMAN jobs.

| Domain | Diagnostic source |
| --- | --- |
| Instance availability | `V$INSTANCE`, `V$DATABASE` |
| Tablespace capacity | `DBA_TABLESPACE_USAGE_METRICS` |
| Blocking sessions | `V$SESSION` |
| RMAN job history | `V$RMAN_BACKUP_JOB_DETAILS` |

## Operating procedure

1. Connect to the intended non-production Oracle database using SQL*Plus or SQLcl and an authorized account. Connect to the intended container in a multitenant environment.
2. Execute `@health-check.sql`.
3. Investigate unavailable databases, capacity review flags, sustained blocking, and unsuccessful or missing backup jobs.
4. Escalate according to your incident and change procedures. Do not terminate sessions or change datafiles from this report.

Request only the necessary catalog/dynamic-performance-view access from the database owner. Do not embed credentials in scripts or publish real infrastructure outputs.

## Interpretation

Tablespace percentages use the maximum possible capacity, including autoextend constraints; they do not independently measure storage free space. The blocking snapshot is for the current instance, not every RAC instance; a cluster-wide review needs approved GV$ access. RMAN job history is not proof of backup recoverability: use a separate restore-validation and recovery-testing procedure. The seven-day job history can be incomplete if records were aged out or backups were executed elsewhere.

## Validation and references

Reviewed against Oracle Database 19c reference documentation. Live execution against Oracle is pending.

- [Tablespace usage metrics](https://docs.oracle.com/en/database/oracle/oracle-database/19/refrn/DBA_TABLESPACE_USAGE_METRICS.html)
- [RMAN backup job details](https://docs.oracle.com/en/database/oracle/oracle-database/19/refrn/V-RMAN_BACKUP_JOB_DETAILS.html)
