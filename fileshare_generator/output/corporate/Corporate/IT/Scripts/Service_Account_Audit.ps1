# Service_Account_Audit.ps1
# Audit all service accounts for security compliance

Import-Module ActiveDirectory

Write-Host "Auditing service accounts..."

# Get all service accounts (users with 'svc_' prefix or accounts with SPN)
$serviceAccounts = Get-ADUser -Filter {SamAccountName -like "svc_*"} -Properties ServicePrincipalNames, PasswordLastSet, LastLogonDate, UserAccountControl, AccountExpirationDate

$report = @()

foreach ($account in $serviceAccounts) {
    $acctFlags = [Enum]::GetValues([System.DirectoryServices.AccountManagement.AccountCredentialFlags])

    # Check for issues
    $issues = @()

    # Check if password hasn't been changed in 90 days
    if ((Get-Date) - $account.PasswordLastSet -gt 90) {
        $issues += "Password not changed in 90+ days"
    }

    # Check if account has never been disabled
    $isDisabled = [bool]($account.UserAccountControl -band 2)
    if (!$isDisabled -and $account.LastLogonDate -lt (Get-Date).AddDays(-180)) {
        $issues += "Disabled but still active in AD"
    }

    # Check for SPNs (Kerberoasting risk)
    if ($account.ServicePrincipalNames.Count -gt 0) {
        $issues += "Has SPNs (Kerberoasting target)"
    }

    $report += [PSCustomObject]@{
        ServiceAccount = $account.SamAccountName
        PasswordAge = ((Get-Date) - $account.PasswordLastSet).Days
        LastLogon = $account.LastLogonDate
        Disabled = $isDisabled
        SPNCount = $account.ServicePrincipalNames.Count
        Issues = $issues -join "; "
    }
}

# Export report
$reportPath = "C:\Reports\Service_Account_Audit_$(Get-Date -Format 'yyyyMMdd').csv"
$report | Export-Csv -Path $reportPath -NoTypeInformation

Write-Host "Service account audit completed: $reportPath"
Write-Host "Total service accounts audited: $($report.Count)"

# Summary of issues
$problemAccounts = $report | Where-Object {$_.Issues -ne ""}
if ($problemAccounts) {
    Write-Warning "Found $($problemAccounts.Count) accounts with security issues"
    $problemAccounts | Format-Table -AutoSize
}
