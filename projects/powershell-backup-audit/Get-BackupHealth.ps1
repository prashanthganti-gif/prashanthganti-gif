<#
.SYNOPSIS
    Audit exported SQL Server backup timestamps without modifying databases.
.DESCRIPTION
    Requires PowerShell 7+. Accepts a normalized CSV with ISO 8601 UTC dates.
    Produces structured JSON suitable for a monitoring/reporting workflow.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $InputPath,
    [DateTimeOffset] $AsOfUtc = [DateTimeOffset]::UtcNow,
    [ValidateRange(1, 8760)] [int] $FullMaxHours = 24,
    [ValidateRange(1, 10080)] [int] $LogMaxMinutes = 60
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-RecencyStatus {
    param([string] $Timestamp, [DateTimeOffset] $Now, [TimeSpan] $MaxAge)
    if ([string]::IsNullOrWhiteSpace($Timestamp)) { return 'MISSING_HISTORY' }
    # Require an explicit UTC offset; never guess local time.
    if ($Timestamp -notmatch '(Z|\+00:00)$') { return 'INVALID_TIMESTAMP' }
    $value = [DateTimeOffset]::MinValue
    if (-not [DateTimeOffset]::TryParse($Timestamp, [Globalization.CultureInfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::None, [ref]$value)) {
        return 'INVALID_TIMESTAMP'
    }
    if ($value -gt $Now) { return 'FUTURE_TIMESTAMP' }
    if (($Now - $value) -gt $MaxAge) { return 'STALE' }
    return 'RECENT'
}

$rows = @(Import-Csv -LiteralPath $InputPath)
$required = @('server','database','recovery_model','last_full_utc','last_log_utc')
if ($rows.Count -eq 0) { throw 'Input contains no database records.' }

$results = @(foreach ($row in $rows) {
    foreach ($column in $required) {
        if ($column -notin $row.PSObject.Properties.Name) { throw "Missing column: $column" }
    }
    if ([string]::IsNullOrWhiteSpace($row.server) -or [string]::IsNullOrWhiteSpace($row.database)) {
        throw 'Server and database names are required.'
    }
    $recovery = $row.recovery_model.Trim().ToUpperInvariant()
    $logStatus = switch ($recovery) {
        'SIMPLE' { 'NOT_APPLICABLE' }
        'FULL' { Get-RecencyStatus $row.last_log_utc $AsOfUtc ([TimeSpan]::FromMinutes($LogMaxMinutes)) }
        'BULK_LOGGED' { Get-RecencyStatus $row.last_log_utc $AsOfUtc ([TimeSpan]::FromMinutes($LogMaxMinutes)) }
        default { 'UNKNOWN_RECOVERY_MODEL' }
    }
    [PSCustomObject]@{
        server = $row.server
        database = $row.database
        recovery_model = $recovery
        full_backup_status = Get-RecencyStatus $row.last_full_utc $AsOfUtc ([TimeSpan]::FromHours($FullMaxHours))
        log_backup_status = $logStatus
    }
})

[PSCustomObject]@{
    as_of_utc = $AsOfUtc.ToUniversalTime().ToString('o')
    full_backup_max_hours = $FullMaxHours
    log_backup_max_minutes = $LogMaxMinutes
    database_count = $results.Count
    databases = $results
} | ConvertTo-Json -Depth 5
