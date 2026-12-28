-- Oracle Database 19c DBA health snapshot (read-only).
-- Run through SQL*Plus or SQLcl in an authorized database/container.
SET PAGESIZE 100
SET LINESIZE 180
SET FEEDBACK ON
WHENEVER SQLERROR EXIT SQL.SQLCODE
PROMPT === Instance and database status ===
SELECT instance_name, status, database_status, startup_time
FROM v$instance;
SELECT name, open_mode, log_mode, database_role, force_logging
FROM v$database;

PROMPT === Tablespace capacity review (current container) ===
-- USED_PERCENT represents capacity relative to the maximum possible size.
-- Thresholds are examples; align with your monitoring policy.
SELECT tablespace_name, ROUND(used_percent, 2) AS used_pct,
       CASE WHEN used_percent >= 90 THEN 'CRITICAL_REVIEW'
            WHEN used_percent >= 80 THEN 'WARNING_REVIEW'
            ELSE 'NORMAL' END AS review_status
FROM dba_tablespace_usage_metrics
ORDER BY used_percent DESC;

PROMPT === Sessions waiting on a blocker (current instance) ===
SELECT sid, serial#, blocking_instance, blocking_session,
       wait_class, event, seconds_in_wait
FROM v$session
WHERE blocking_session_status = 'VALID'
ORDER BY seconds_in_wait DESC;

PROMPT === RMAN backup jobs in the last seven days ===
-- A completed job does not prove that restore or recovery will succeed.
SELECT session_key, input_type, status,
       start_time, end_time,
       ROUND(output_bytes / POWER(1024, 3), 2) AS output_gib
FROM v$rman_backup_job_details
WHERE start_time >= SYSDATE - 7
ORDER BY start_time DESC;
