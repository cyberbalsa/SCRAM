# Disk Space Monitoring Script
# Author: Robert Martinez
# Purpose: Monitor disk usage across IT infrastructure
# Frequency: Daily via scheduled task

[CmdletBinding()]
param(
    [int]$WarningPercent = 85,
    [int]$CriticalPercent = 95
)

function Get-ServerDiskUsage {
    param([string[]]$Servers)

    $results = @()
    foreach ($server in $Servers) {
        try {
            $disks = Get-WmiObject -Class Win32_LogicalDisk -ComputerName $server -Filter "DriveType=3"
            foreach ($disk in $disks) {
                $percentUsed = [math]::Round(($disk.Size - $disk.FreeSpace) / $disk.Size * 100, 2)
                $results += @{
                    Server = $server
                    Drive = $disk.Name
                    PercentUsed = $percentUsed
                    FreeGB = [math]::Round($disk.FreeSpace / 1GB, 2)
                    SizeGB = [math]::Round($disk.Size / 1GB, 2)
                    Status = if ($percentUsed -ge $CriticalPercent) { "CRITICAL" }
                            elseif ($percentUsed -ge $WarningPercent) { "WARNING" }
                            else { "OK" }
                }
            }
        }
        catch {
            Write-Warning "Failed to query $server : $_"
        }
    }
    return $results
}

$servers = @(
    "ESN-HQ-DC01",
    "ESN-HQ-DC02",
    "ESN-HQ-FS01",
    "ESN-HQ-EXCH01",
    "ESN-SF-DC01",
    "ESN-MR-DC01"
)

$diskUsage = Get-ServerDiskUsage -Servers $servers
$diskUsage | Where-Object { $_.Status -ne "OK" } | ForEach-Object {
    Write-Host "ALERT: $($_.Server) $($_.Drive) is $($_.PercentUsed)% full"
}

$diskUsage | Format-Table -AutoSize
