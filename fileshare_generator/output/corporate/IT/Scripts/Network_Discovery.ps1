# Network Discovery and Documentation
# Author: Robert Martinez
# Purpose: Map network resources and validate connectivity
# Schedule: Monthly

function Get-NetworkTopology {
    param([string]$Domain = "esn.local")

    # Get all computers
    $computers = Get-ADComputer -Filter * -Properties OperatingSystem

    $results = @()
    foreach ($computer in $computers) {
        $ip = $null
        try {
            $ip = [System.Net.Dns]::GetHostAddresses($computer.Name) | Select-Object -First 1 -ExpandProperty IPAddressToString
        }
        catch { }

        $results += @{
            ComputerName = $computer.Name
            OS = $computer.OperatingSystem
            IPAddress = $ip
            Enabled = $computer.Enabled
        }
    }

    return $results
}

function Test-NetworkConnectivity {
    param([string[]]$Hosts)

    foreach ($host in $Hosts) {
        $ping = Test-Connection -ComputerName $host -Count 1 -ErrorAction SilentlyContinue
        $status = if ($ping) { "ONLINE" } else { "OFFLINE" }
        Write-Host "$host : $status"
    }
}

Write-Host "Network Topology for esn.local"
Get-NetworkTopology | Format-Table -AutoSize

$criticalHosts = @(
    "ESN-HQ-DC01",
    "ESN-HQ-DC02",
    "ESN-HQ-FS01",
    "ESN-SF-DC01",
    "ESN-MR-DC01"
)

Write-Host "`nCritical Host Connectivity:"
Test-NetworkConnectivity -Hosts $criticalHosts
