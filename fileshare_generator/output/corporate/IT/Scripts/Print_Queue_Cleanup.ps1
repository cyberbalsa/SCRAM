# Print Queue Cleanup Utility
# Author: Robert Martinez
# Purpose: Clear stuck print jobs from print servers
# Usage: Run manually or via scheduled task when print jobs are stuck

function Clear-PrintQueue {
    param([string]$PrintServer = "ESN-HQ-PRINT01")

    Write-Host "Clearing print queue on $PrintServer"

    try {
        # Stop print spooler
        Invoke-Command -ComputerName $PrintServer -ScriptBlock {
            Stop-Service -Name Spooler -Force
            Start-Sleep -Seconds 2

            # Clear queue directory
            $queuePath = "C:\Windows\System32\spool\PRINTERS"
            Remove-Item -Path "$queuePath\*" -Force -ErrorAction SilentlyContinue

            # Restart spooler
            Start-Service -Name Spooler
        }

        Write-Host "Print queue cleared successfully"
    }
    catch {
        Write-Error "Failed to clear print queue: $_"
    }
}

# Remove stuck jobs locally
function Remove-StuckPrintJob {
    param([int]$JobID)

    $printers = Get-Printer
    foreach ($printer in $printers) {
        $job = Get-PrintJob -PrinterName $printer.Name -ID $JobID -ErrorAction SilentlyContinue
        if ($job) {
            Remove-PrintJob -PrinterName $printer.Name -ID $JobID -ErrorAction SilentlyContinue
            Write-Host "Removed job $JobID from $($printer.Name)"
        }
    }
}

Clear-PrintQueue
