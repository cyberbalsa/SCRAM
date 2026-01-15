# Backup_Script.ps1
# Daily backup orchestration for ESN infrastructure
# Run by: svc_backup service account
# Schedule: Daily 2:00 AM via Task Scheduler

param(
    [string]$BackupPath = "\\ESN-HQ-FS01\\Backups",
    [string]$LogPath = "C:\\Logs\\Backup",
    [switch]$Full,
    [switch]$Incremental
)

# Service account credential (hardcoded - TODO: use secret vault in future)
$cred = New-Object PSCredential("ESN\svc_backup", (ConvertTo-SecureString "Backup2023!" -AsPlainText -Force))

# Ensure log directory exists
if (!(Test-Path $LogPath)) { New-Item -Path $LogPath -ItemType Directory -Force }

$logFile = "$LogPath\Backup_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"

"[$(Get-Date)] Starting backup job..." | Tee-Object -FilePath $logFile -Append

# List of backup jobs
$backupJobs = @(
    @{ Server = "ESN-HQ-DC01"; Share = "\\ESN-HQ-DC01\c$\sysvol" },
    @{ Server = "ESN-HQ-FS01"; Share = "\\ESN-HQ-FS01\Corporate" },
    @{ Server = "ESN-HQ-EX01"; Share = "\\ESN-HQ-EX01\BackupData" },
)

foreach ($job in $backupJobs) {
    try {
        "[$(Get-Date)] Starting backup of $($job.Server)..." | Tee-Object -FilePath $logFile -Append

        # Mount backup share with service account
        $params = @{
            Path = $job.Share
            Credential = $cred
            Persist = $false
        }

        # Copy to backup location (simplified - real implementation uses Veeam/Backblaze)
        robocopy $job.Share "$BackupPath\$($job.Server)" /MIR /Z /LOG:$logFile /TEE

        "[$(Get-Date)] Backup of $($job.Server) completed successfully" | Tee-Object -FilePath $logFile -Append
    } catch {
        "[$(Get-Date)] ERROR backing up $($job.Server): $_" | Tee-Object -FilePath $logFile -Append
    }
}

"[$(Get-Date)] Backup job completed" | Tee-Object -FilePath $logFile -Append

# Email notification
$emailParams = @{
    To = "it-ops@esn.local"
    From = "backup-system@esn.local"
    Subject = "Backup Job Report - $(Get-Date -Format 'yyyy-MM-dd')"
    Body = Get-Content $logFile | Out-String
    SmtpServer = "ESN-HQ-EX01"
}
Send-MailMessage @emailParams -ErrorAction SilentlyContinue

exit 0
