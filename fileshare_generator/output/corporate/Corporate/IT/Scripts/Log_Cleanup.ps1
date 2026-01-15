# Log_Cleanup.ps1
# Cleanup old log files from servers to prevent disk space issues
# Run monthly via scheduled task

param(
    [int]$DaysOld = 90,  # Delete logs older than 90 days
    [string[]]$LogPaths = @(
        "C:\Windows\System32\winevt\Logs",
        "C:\Logs",
        "\\ESN-HQ-FS01\Logs"
    )
)

$deletedCount = 0
$totalSize = 0

foreach ($logPath in $LogPaths) {
    if (!(Test-Path $logPath)) { continue }

    Write-Host "Cleaning logs in $logPath (older than $DaysOld days)..."

    $cutoffDate = (Get-Date).AddDays(-$DaysOld)
    $oldFiles = Get-ChildItem -Path $logPath -Recurse -Include "*.log", "*.evtx" | Where-Object {$_.LastWriteTime -lt $cutoffDate}

    foreach ($file in $oldFiles) {
        try {
            $size = $file.Length
            Remove-Item -Path $file.FullName -Force -ErrorAction SilentlyContinue
            $deletedCount++
            $totalSize += $size
            Write-Host "Deleted: $($file.Name)"
        } catch {
            Write-Warning "Failed to delete $($file.FullName): $_"
        }
    }
}

$sizeGB = [math]::Round($totalSize / 1GB, 2)
Write-Host "Cleanup completed: $deletedCount files deleted, $sizeGB GB freed"

# Log the cleanup operation
"$(Get-Date) - Log cleanup: Deleted $deletedCount files, freed $sizeGB GB" >> C:\Logs\Maintenance.log
