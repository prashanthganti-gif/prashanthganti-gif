/*
SQL Server DBA health check (read-only)
Target: SQL Server 2016+ (on-premises or Azure VM), not Azure SQL Database.
Run in SSMS using an authorized account; see README for permissions.
Thresholds are examples, not compliance requirements.
*/
USE master;
SET NOCOUNT ON;
DECLARE @FullBackupHours int = 24;
DECLARE @LogBackupMinutes int = 60;

-- 1. Database status and allocated file size (not free space).
SELECT
    d.name AS database_name,
    d.state_desc,
    d.recovery_model_desc,
    d.is_read_only,
    d.page_verify_option_desc,
    CAST(SUM(CASE WHEN f.type = 0 THEN CAST(f.size AS bigint) ELSE 0 END) * 8.0 / 1024 AS decimal(18,2)) AS data_allocated_mb,
    CAST(SUM(CASE WHEN f.type = 1 THEN CAST(f.size AS bigint) ELSE 0 END) * 8.0 / 1024 AS decimal(18,2)) AS log_allocated_mb
FROM sys.databases AS d
LEFT JOIN sys.master_files AS f ON d.database_id = f.database_id
WHERE d.database_id > 4
GROUP BY d.name, d.state_desc, d.recovery_model_desc, d.is_read_only, d.page_verify_option_desc
ORDER BY d.name;

-- 2. Backup history stored on this SQL Server instance.
-- Copy-only backups are excluded from the scheduled full/log indicators.
WITH backup_history AS (
    SELECT database_name,
        MAX(CASE WHEN type = 'D' AND is_copy_only = 0 THEN backup_finish_date END) AS last_full,
        MAX(CASE WHEN type = 'I' THEN backup_finish_date END) AS last_differential,
        MAX(CASE WHEN type = 'L' AND is_copy_only = 0 THEN backup_finish_date END) AS last_log
    FROM msdb.dbo.backupset
    WHERE backup_finish_date IS NOT NULL
    GROUP BY database_name
)
SELECT d.name AS database_name, d.state_desc, d.recovery_model_desc,
    h.last_full, h.last_differential, h.last_log,
    CASE
        WHEN d.state_desc <> 'ONLINE' THEN 'REVIEW_DATABASE_STATE'
        WHEN h.last_full IS NULL THEN 'NO_LOCAL_HISTORY'
        WHEN h.last_full < DATEADD(hour, -@FullBackupHours, GETDATE()) THEN 'STALE'
        ELSE 'RECENT'
    END AS full_backup_status,
    CASE
        WHEN d.recovery_model_desc = 'SIMPLE' THEN 'NOT_APPLICABLE'
        WHEN d.state_desc <> 'ONLINE' OR d.is_read_only = 1 THEN 'REVIEW_DATABASE_STATE'
        WHEN h.last_log IS NULL THEN 'NO_LOCAL_HISTORY'
        WHEN h.last_log < DATEADD(minute, -@LogBackupMinutes, GETDATE()) THEN 'STALE'
        ELSE 'RECENT'
    END AS log_backup_status
FROM sys.databases AS d
LEFT JOIN backup_history AS h ON d.name = h.database_name
WHERE d.database_id > 4
ORDER BY d.name;

-- 3. Currently blocked requests. No query text or credentials are collected.
SELECT r.session_id, r.blocking_session_id, DB_NAME(r.database_id) AS database_name,
    r.status, r.command, r.wait_type, r.wait_time AS wait_ms, r.total_elapsed_time AS elapsed_ms
FROM sys.dm_exec_requests AS r
WHERE r.blocking_session_id <> 0
ORDER BY r.wait_time DESC;
