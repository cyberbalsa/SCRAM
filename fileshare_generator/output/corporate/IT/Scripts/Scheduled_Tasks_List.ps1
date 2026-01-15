# Scheduled Tasks Inventory
# Author: Robert Martinez
# Purpose: Document all scheduled tasks across infrastructure
# Note: Used for compliance and audit tracking

[CmdletBinding()]
param(
    [string[]]$Servers = @("ESN-HQ-DC01", "ESN-HQ-FS01", "ESN-SF-DC01")
)

function Get-ScheduledTasksInventory {
    param([string[]]$ComputerNames)

    $results = @()

    foreach ($computer in $ComputerNames) {
        try {
            $tasks = Invoke-Command -ComputerName $computer -ScriptBlock {
                Get-ScheduledTask | Where-Object { $_.State -eq "Ready" }
            }

            foreach ($task in $tasks) {
                $results += @{
                    Computer = $computer
                    TaskName = $task.TaskName
                    Path = $task.TaskPath
                    State = $task.State
                    LastRunTime = $task.LastRunTime
                    NextRunTime = $task.NextRunTime
                    Author = $task.Author
                }
            }
        }
        catch {
            Write-Warning "Could not connect to $computer"
        }
    }

    return $results
}

$tasks = Get-ScheduledTasksInventory -ComputerNames $Servers
$tasks | Format-Table -AutoSize | Out-String | Write-Host

# Export to file for documentation
$tasks | Export-Csv -Path "C:\temp\ScheduledTasks_$(Get-Date -Format yyyyMMdd).csv" -NoTypeInformation
