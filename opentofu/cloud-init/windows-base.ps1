#ps1_sysnative

# Enable WinRM for Ansible
Write-Host "Configuring WinRM..."

# Set network to private
$networkProfile = Get-NetConnectionProfile
Set-NetConnectionProfile -Name $networkProfile.Name -NetworkCategory Private

# Enable WinRM
Enable-PSRemoting -Force -SkipNetworkProfileCheck

# Configure WinRM listener
winrm quickconfig -q
winrm set winrm/config/service '@{AllowUnencrypted="true"}'
winrm set winrm/config/service/auth '@{Basic="true"}'
winrm set winrm/config/winrs '@{MaxMemoryPerShellMB="1024"}'

# Create HTTPS listener with self-signed cert
$hostname = hostname
$cert = New-SelfSignedCertificate -DnsName $hostname -CertStoreLocation Cert:\LocalMachine\My
winrm create winrm/config/Listener?Address=*+Transport=HTTPS "@{Hostname=`"$hostname`";CertificateThumbprint=`"$($cert.Thumbprint)`"}"

# Configure firewall
netsh advfirewall firewall add rule name="WinRM HTTP" dir=in action=allow protocol=TCP localport=5985
netsh advfirewall firewall add rule name="WinRM HTTPS" dir=in action=allow protocol=TCP localport=5986

# Enable CredSSP
Enable-WSManCredSSP -Role Server -Force

# Set LocalAccountTokenFilterPolicy for Ansible
Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name 'LocalAccountTokenFilterPolicy' -Value 1 -Type DWord

# Set admin password
$adminPassword = ConvertTo-SecureString "${admin_password}" -AsPlainText -Force
Get-LocalUser -Name "Administrator" | Set-LocalUser -Password $adminPassword
Get-LocalUser -Name "Administrator" | Enable-LocalUser

# Restart WinRM service
Restart-Service WinRM

Write-Host "WinRM configuration complete."
