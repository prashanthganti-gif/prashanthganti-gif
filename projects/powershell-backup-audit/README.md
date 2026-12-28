# PowerShell SQL Backup Audit

A repeatable reporting tool for classifying SQL Server backup recency from authorized CSV exports. It works without a live SQL Server connection or credentials.

## Run the synthetic demo

Requires PowerShell 7+.

```powershell
pwsh -File Get-BackupHealth.ps1 -InputPath sample.csv -AsOfUtc '2026-01-15T12:00:00Z'
pwsh -File Test-BackupHealth.ps1
```

The example uses a fixed reference date so results remain reproducible. For operational use, supply a current CSV extract with columns `server,database,recovery_model,last_full_utc,last_log_utc` and UTC ISO 8601 timestamps. Normalize timestamps using the source server's correct time zone before export. Empty date fields indicate no observed history.

## Features

- Configurable full and transaction-log backup thresholds
- Handles SIMPLE, FULL and BULK_LOGGED recovery models
- Flags missing, stale, invalid and future timestamps
- JSON output and a reproducible four-database test fixture

## Operations

This is a monitoring/reporting utility, not a backup or restore command. A recent backup is not proof of recovery readiness; policy review, backup-chain verification and restore tests are separate activities. Keep real exports and reports private. The included test script is provided for execution on a PowerShell 7 host; it has not been run in this environment.
