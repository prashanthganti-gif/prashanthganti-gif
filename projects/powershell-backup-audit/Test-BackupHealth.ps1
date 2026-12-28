$ErrorActionPreference = 'Stop'
$json = & (Join-Path $PSScriptRoot 'Get-BackupHealth.ps1') -InputPath (Join-Path $PSScriptRoot 'sample.csv') -AsOfUtc '2026-01-15T12:00:00Z'
$result = $json | ConvertFrom-Json
if ($result.database_count -ne 4) { throw 'Expected four sample databases.' }
$expected = @{
    Sales = @('RECENT', 'RECENT')
    Reporting = @('STALE', 'NOT_APPLICABLE')
    Operations = @('MISSING_HISTORY', 'STALE')
    Review = @('FUTURE_TIMESTAMP', 'INVALID_TIMESTAMP')
}
foreach ($entry in $result.databases) {
    $pair = $expected[$entry.database]
    if ($entry.full_backup_status -ne $pair[0] -or $entry.log_backup_status -ne $pair[1]) {
        throw "Unexpected result for $($entry.database)"
    }
}
Write-Output 'PASS: all four backup audit scenarios'
