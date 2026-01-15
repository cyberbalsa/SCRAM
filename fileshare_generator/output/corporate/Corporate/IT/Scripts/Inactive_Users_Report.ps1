# Inactive_Users_Report.ps1
# Identify inactive user accounts for deprovisioning review

Import-Module ActiveDirectory

param(
    [int]$DaysInactive = 90
)

$cutoffDate = (Get-Date).AddDays(-$DaysInactive)

Write-Host "Finding users inactive for more than $DaysInactive days..."

$inactiveUsers = Get-ADUser -Filter * -Properties LastLogonDate, Enabled, Created, Description | Where-Object {
    $_.LastLogonDate -lt $cutoffDate -and $_.Enabled -eq $true
}

# Generate report
$report = $inactiveUsers | Select-Object @{N="Username"; E={$_.SamAccountName}}, Name, @{N="LastLogon"; E={$_.LastLogonDate}}, @{N="DaysInactive"; E={((Get-Date) - $_.LastLogonDate).Days}}, Created, Enabled | Sort-Object DaysInactive -Descending

$reportPath = "C:\Reports\Inactive_Users_$(Get-Date -Format 'yyyyMMdd').csv"
$report | Export-Csv -Path $reportPath -NoTypeInformation

Write-Host "Inactive users report generated: $reportPath"
Write-Host "Total inactive users: $($inactiveUsers.Count)"

# Recommended actions for security
Write-Host ""
Write-Host "RECOMMENDED ACTIONS:"
Write-Host "  - Review with managers for accounts no longer needed"
Write-Host "  - Disable inactive accounts (preserve for 6 months)"
Write-Host "  - Archive data from inactive users' home drives"
Write-Host "  - Consider disabling former employee accounts"
