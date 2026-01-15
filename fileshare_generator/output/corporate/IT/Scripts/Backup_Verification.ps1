# Backup Verification Script
# Author: David Thompson (DEPRECATED - OLDER SCRIPT)
# Purpose: Verify daily backups completed successfully
# WARNING: Some backup paths may be outdated

param(
    [string]$BackupPath = "\\\\ESN-HQ-FS01\\Backups",
    [int]$MaxHoursSinceBackup = 24
)

function Test-BackupIntegrity {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        Write-Warning "Backup path not found: $Path"
        return $false
    }

    $files = Get-ChildItem $Path -Filter "*.bak" -Recurse
    $now = Get-Date

    foreach ($file in $files) {
        $hoursSince = ($now - $file.LastWriteTime).TotalHours
        if ($hoursSince -gt $MaxHoursSinceBackup) {
            Write-Warning "Backup file out of date: $($file.Name) - $hoursSince hours old"
        }
    }
}

# Verify backups
Write-Host "Checking backups at: $BackupPath"
Test-BackupIntegrity -Path $BackupPath

# SENSITIVE: References actual backup paths
# ESN-HQ-FS01 is the corporate file server
# Backup locations include SQL Server, Exchange, and system state backups
