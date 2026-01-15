# Group_Membership_Report.ps1
# Generate detailed group membership report for compliance

Import-Module ActiveDirectory

$report = @()

# Get all groups from Active Directory
$groups = Get-ADGroup -Filter * -Properties Description, ManagedBy

foreach ($group in $groups) {
    $members = Get-ADGroupMember -Identity $group -Recursive
    $memberCount = @($members).Count

    $report += [PSCustomObject]@{
        GroupName = $group.Name
        GroupType = $group.GroupCategory
        Scope = $group.GroupScope
        MemberCount = $memberCount
        ManagedBy = (Get-ADUser $group.ManagedBy -ErrorAction SilentlyContinue).Name
        Description = $group.Description
    }
}

# Export comprehensive report
$reportPath = "C:\Reports\Group_Membership_$(Get-Date -Format 'yyyyMMdd').csv"
$report | Export-Csv -Path $reportPath -NoTypeInformation

Write-Host "Group membership report generated: $reportPath"

# Also export detailed member list
$detailedPath = "C:\Reports\Group_Members_$(Get-Date -Format 'yyyyMMdd').csv"
foreach ($group in $groups) {
    $members = Get-ADGroupMember -Identity $group -Recursive | Select-Object @{N="Group"; E={$group.Name}}, SamAccountName, @{N="Type"; E={$_.objectClass}}
    $members | Export-Csv -Path $detailedPath -NoTypeInformation -Append
}

Write-Host "Detailed group members report: $detailedPath"
