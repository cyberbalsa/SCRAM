# User Offboarding Script
# Author: Robert Martinez
# Purpose: Disable accounts and archive user data
# WARNING: This script performs destructive operations - review carefully

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$Username,

    [switch]$DisableOnly,
    [switch]$ArchiveData
)

function Remove-ESNUser {
    param(
        [string]$Username,
        [switch]$DisableOnly,
        [switch]$ArchiveData
    )

    try {
        # Get user details
        $user = Get-ADUser -Identity $Username

        # Disable account
        Disable-ADAccount -Identity $Username
        Write-Host "Account disabled: $Username"

        # Remove from all groups
        Get-ADPrincipalGroupMembership -Identity $Username |
            Where-Object { $_.Name -ne "Domain Users" } |
            ForEach-Object { Remove-ADGroupMember -Identity $_.SamAccountName -Members $username -Confirm:$false }

        Write-Host "Removed from all groups: $Username"

        # Archive home directory
        if ($ArchiveData) {
            $homeDir = "\\ESN-HQ-FS01\Users\$Username"
            if (Test-Path $homeDir) {
                $archivePath = "\\ESN-HQ-FS01\Archive\$Username-$(Get-Date -Format yyyyMMdd)"
                Move-Item -Path $homeDir -Destination $archivePath -Force
                Write-Host "Archived home directory to: $archivePath"
            }
        }

        if (-not $DisableOnly) {
            Remove-ADUser -Identity $Username -Confirm:$false
            Write-Host "User account deleted: $Username"
        }
    }
    catch {
        Write-Error "Failed to process offboarding for $Username : $_"
    }
}

Remove-ESNUser -Username $Username -DisableOnly:$DisableOnly -ArchiveData:$ArchiveData
