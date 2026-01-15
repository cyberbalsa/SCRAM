# User Onboarding Script
# Author: Robert Martinez
# Purpose: Automate new user account creation and setup
# Usage: .\\User_Onboarding.ps1 -Firstname "John" -Lastname "Doe" -Department "Engineering"

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$FirstName,

    [Parameter(Mandatory=$true)]
    [string]$LastName,

    [Parameter(Mandatory=$true)]
    [string]$Department,

    [string]$Title = "Staff",

    [string]$Manager = ""
)

function New-ESNUser {
    param(
        [string]$FirstName,
        [string]$LastName,
        [string]$Department,
        [string]$Title
    )

    # Generate username
    $username = "$($FirstName.Substring(0,1))$LastName".ToLower()

    # Build OU path based on department
    $ouPath = "OU=$Department,OU=Users,DC=esn,DC=local"

    # Create AD user
    New-ADUser -SamAccountName $username `
        -GivenName $FirstName `
        -Surname $LastName `
        -DisplayName "$FirstName $LastName" `
        -UserPrincipalName "$username@esn.local" `
        -Path $ouPath `
        -Title $Title `
        -ChangePasswordAtLogon $true `
        -Enabled $true `
        -Department $Department

    # Set initial password
    $password = ConvertTo-SecureString "TempPassword2024!" -AsPlainText -Force
    Set-ADAccountPassword -Identity $username -NewPassword $password -Reset

    # Add to appropriate groups
    Add-ADGroupMember -Identity "All-ESN-Users" -Members $username
    Add-ADGroupMember -Identity "$Department-Users" -Members $username

    Write-Host "User created: $username in $ouPath"
}

New-ESNUser -FirstName $FirstName -LastName $LastName -Department $Department -Title $Title
