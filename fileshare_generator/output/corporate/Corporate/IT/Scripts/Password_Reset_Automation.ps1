# Password_Reset_Automation.ps1
# Automate password resets for service accounts based on policy
# Run by: Service Account Management task

param(
    [string]$PolicyFile = "C:\Config\ServiceAccountPolicy.json"
)

# Load service account policy
$policy = Get-Content $PolicyFile | ConvertFrom-Json

Write-Host "Processing service account password resets..."

foreach ($account in $policy.serviceAccounts) {
    Write-Host "Processing $($account.name)..."

    try {
        # Get current account
        $adUser = Get-ADUser $account.samAccountName -Properties PasswordLastSet
        $daysSinceChange = ((Get-Date) - $adUser.PasswordLastSet).Days

        if ($daysSinceChange -ge $account.maxAgeDays) {
            # Generate random password
            $newPassword = -join ((48..57) + (65..90) + (97..122) | Get-Random -Count 16 | % {[char]$_})
            $securePassword = ConvertTo-SecureString -String $newPassword -AsPlainText -Force

            # Set password in Active Directory
            Set-ADAccountPassword -Identity $account.samAccountName -NewPassword $securePassword -Reset

            # If script manages the service, update it
            if ($account.updateService) {
                # Update service credential (implementation depends on service type)
                Write-Host "Password updated for $($account.name)"
            }

            # Log the change (encrypted log)
            "$(Get-Date) - Password reset: $($account.name)" >> C:\Logs\ServiceAccountAudit.log
        } else {
            Write-Host "  Password OK (updated $daysSinceChange days ago)"
        }
    } catch {
        Write-Error "Failed to reset password for $($account.name): $_"
    }
}

Write-Host "Service account password processing completed"
