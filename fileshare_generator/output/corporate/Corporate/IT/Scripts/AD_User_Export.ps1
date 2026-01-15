# AD_User_Export.ps1
# Export all Active Directory users to CSV for compliance/audit
# Run by: Administrators or IT team

param(
    [string]$OutputPath = "C:\Reports\AD_Export_$(Get-Date -Format 'yyyyMMdd').csv"
)

# Import Active Directory module
Import-Module ActiveDirectory

# Retrieve all users from all OUs
$users = Get-ADUser -Filter * -Properties Name, UserPrincipalName, Enabled, LastLogonDate, PasswordLastSet, Created, Department, Title

# Add custom properties for reporting
$exportData = $users | Select-Object @{
    Name = "Username"
    Expression = { $_.SamAccountName }
}, Name, UserPrincipalName, Department, Title, Enabled, @{
    Name = "Created"
    Expression = { $_.Created.ToString("yyyy-MM-dd") }
}, @{
    Name = "PasswordLastSet"
    Expression = { $_.PasswordLastSet.ToString("yyyy-MM-dd") }
}, @{
    Name = "LastLogon"
    Expression = { $_.LastLogonDate.ToString("yyyy-MM-dd") }
}

# Export to CSV
$exportData | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8

Write-Host "User export completed: $OutputPath"
Write-Host "Total users exported: $($exportData.Count)"

# Log the export
"$(Get-Date) - AD User Export completed: $($exportData.Count) users" >> C:\Logs\AD_Operations.log
