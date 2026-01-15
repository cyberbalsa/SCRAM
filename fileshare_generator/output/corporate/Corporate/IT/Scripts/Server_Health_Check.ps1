# Server_Health_Check.ps1
# Daily health check for all critical servers
# Reports CPU, Memory, Disk, Network status

param(
    [string[]]$Servers = @("ESN-HQ-DC01", "ESN-HQ-DC02", "ESN-HQ-FS01", "ESN-HQ-EX01")
)

$report = @()

foreach ($server in $Servers) {
    Write-Host "Checking $server..."

    try {
        # Get system metrics
        $cpu = Get-Counter "\\$server\Processor(_Total)\% Processor Time" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty CounterSamples | Select-Object -ExpandProperty CookedValue | Measure-Object -Average | Select-Object -ExpandProperty Average

        $memory = Get-CimInstance -ComputerName $server -ClassName Win32_OperatingSystem -ErrorAction SilentlyContinue | Select-Object @{N="FreeMemoryPercent"; E={[math]::Round(($_.FreePhysicalMemory / $_.TotalVisibleMemorySize) * 100, 2)}}

        # Get disk usage
        $disks = Get-CimInstance -ComputerName $server -ClassName Win32_LogicalDisk -ErrorAction SilentlyContinue | Where-Object {$_.DriveType -eq 3}

        # Get network stats
        $netStats = Get-CimInstance -ComputerName $server -ClassName Win32_NetworkAdapterConfiguration -ErrorAction SilentlyContinue | Where-Object {$_.IPAddress}

        $report += [PSCustomObject]@{
            Server = $server
            Status = "Online"
            CPU = "$([math]::Round($cpu, 2))%"
            FreeMemory = "$($memory.FreeMemoryPercent)%"
            DisksOK = $(if ($disks) {"Yes"} else {"No"})
            Network = $(if ($netStats) {"OK"} else {"Issues"})
        }
    } catch {
        $report += [PSCustomObject]@{
            Server = $server
            Status = "OFFLINE"
            CPU = "N/A"
            FreeMemory = "N/A"
            DisksOK = "N/A"
            Network = "N/A"
        }
    }
}

# Display and export report
$report | Format-Table -AutoSize
$report | Export-Csv "C:\Reports\Server_Health_$(Get-Date -Format 'yyyyMMdd_HHmmss').csv" -NoTypeInformation

# Alert on issues
$issues = $report | Where-Object {$_.Status -eq "OFFLINE" -or $_.FreeMemory -lt 20 -or $_.CPU -gt 80}
if ($issues) {
    Write-Warning "HEALTH ISSUES DETECTED - Check server status"
    # In production: send email alert
}
