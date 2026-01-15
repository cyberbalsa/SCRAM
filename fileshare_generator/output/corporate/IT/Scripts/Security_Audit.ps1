# Security Audit Script
# Author: Robert Martinez
# Purpose: Check for common security misconfigurations
# Schedule: Weekly via scheduled task

function Audit-PasswordPolicies {
    $policy = Get-ADDefaultDomainPasswordPolicy
    $results = @()

    if ($policy.MinPasswordLength -lt 14) {
        $results += "WARNING: Password minimum length is only $($policy.MinPasswordLength) characters"
    }

    if ($policy.LockoutDuration -eq 0) {
        $results += "WARNING: Account lockout duration is permanent"
    }

    if (-not $policy.ComplexityEnabled) {
        $results += "CRITICAL: Password complexity is disabled"
    }

    return $results
}

function Audit-AdminAccounts {
    # Find users with admin privileges
    $adminGroups = @(
        "Domain Admins",
        "Enterprise Admins",
        "Schema Admins",
        "Administrators"
    )

    $results = @()
    foreach ($group in $adminGroups) {
        $members = Get-ADGroupMember -Identity $group -Recursive
        foreach ($member in $members) {
            if ($member.ObjectClass -eq "user") {
                $lastLogon = (Get-ADUser -Identity $member.SamAccountName -Properties LastLogonDate).LastLogonDate
                $results += @{
                    Group = $group
                    User = $member.Name
                    LastLogon = $lastLogon
                }
            }
        }
    }
    return $results
}

function Audit-DisabledAccounts {
    $disabled = Get-ADUser -Filter "Enabled -eq `$false" -Properties LastLogonDate
    $results = @()
    foreach ($user in $disabled) {
        if ($user.LastLogonDate -gt (Get-Date).AddYears(-1)) {
            $results += @{
                Username = $user.SamAccountName
                LastLogon = $user.LastLogonDate
                DaysInactive = ((Get-Date) - $user.LastLogonDate).Days
            }
        }
    }
    return $results
}

Write-Host "Security Audit Report - $(Get-Date)"
Write-Host "=========================================="

Write-Host "`nPassword Policies:"
Audit-PasswordPolicies | ForEach-Object { Write-Host "  $_" }

Write-Host "`nAdministrators:"
Audit-AdminAccounts | Format-Table -AutoSize

Write-Host "`nLong-Disabled Accounts:"
Audit-DisabledAccounts | Format-Table -AutoSize
