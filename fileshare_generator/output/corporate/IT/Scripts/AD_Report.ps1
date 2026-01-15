# AD Health and Status Report
# Author: Robert Martinez
# Purpose: Generate daily AD health statistics
# Last Modified: 2024-10-15

param(
    [switch]$SendEmail,
    [string]$EmailTo = "itmgr@esn.local"
)

# Function to get AD health status
function Get-ADHealthStatus {
    $dcCount = @(Get-ADDomainController -Filter * | Measure-Object).Count
    $userCount = @(Get-ADUser -Filter * | Measure-Object).Count
    $computerCount = @(Get-ADComputer -Filter * | Measure-Object).Count
    $groupCount = @(Get-ADGroup -Filter * | Measure-Object).Count

    return @{
        DomainControllers = $dcCount
        Users = $userCount
        Computers = $computerCount
        Groups = $groupCount
        ReplicationStatus = (Get-ADReplicationStatus -EnumerationServer localhost -ErrorAction SilentlyContinue)
    }
}

# Get replication partners and status
$replicationStatus = Get-ADReplicationStatus -EnumerationServer localhost
Write-Host "AD Health Report - $(Get-Date)"
Write-Host "======================================="

$health = Get-ADHealthStatus
$health | ForEach-Object {
    Write-Host "Domain Controllers: $($_.DomainControllers)"
    Write-Host "Total Users: $($_.Users)"
    Write-Host "Total Computers: $($_.Computers)"
    Write-Host "Total Groups: $($_.Groups)"
}

# Check replication
$replicationStatus | ForEach-Object {
    Write-Host "Replication Partner: $($_.Partner) - Status: $($_.OperationSuccess)"
}

# DANGEROUS: This script references actual ESN.LOCAL domain structure
# Replication partners include DC servers in both HQ and OT forests
