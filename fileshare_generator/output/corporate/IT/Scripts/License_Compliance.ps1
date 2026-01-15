# License Compliance Checker
# Author: Robert Martinez
# Purpose: Verify software licenses across ESN
# Note: Integrates with Microsoft licensing and internal tracking

[CmdletBinding()]
param(
    [switch]$ExportToCSV,
    [string]$ReportPath = "\\ESN-HQ-FS01\IT\Reports"
)

function Get-MicrosoftLicenses {
    # Query Microsoft 365 licensing
    $msolUsers = Get-MsolUser -All
    $results = @()

    foreach ($user in $msolUsers) {
        $licenses = $user.Licenses | ForEach-Object { $_.AccountSkuId }
        $results += @{
            DisplayName = $user.DisplayName
            UserPrincipalName = $user.UserPrincipalName
            Licenses = $licenses -join "; "
            LicenseCount = @($licenses).Count
        }
    }

    return $results
}

function Get-WindowsLicenses {
    # Check Windows Server licensing
    $servers = @("ESN-HQ-DC01", "ESN-HQ-DC02", "ESN-SF-DC01", "ESN-MR-DC01")

    foreach ($server in $servers) {
        try {
            $license = Get-WmiObject -ComputerName $server -Class SoftwareLicensingProduct |
                Where-Object { $_.PartialProductKey }
            Write-Host "$server : $($license.Name)"
        }
        catch {
            Write-Warning "Could not query $server"
        }
    }
}

Write-Host "Microsoft 365 Licenses:"
Get-MicrosoftLicenses | Format-Table -AutoSize

Write-Host "`nWindows Server Licenses:"
Get-WindowsLicenses

# SENSITIVE: References actual ESN licensing infrastructure
# Includes Microsoft 365 tenant information
# Server license details for all domain controllers
