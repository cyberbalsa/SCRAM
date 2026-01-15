# ADCSTemplate PowerShell Module
# Provides functions for managing ADCS certificate templates

function Get-ADCSTemplate {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$DisplayName,

        [Parameter(Mandatory = $false)]
        [string]$Server
    )

    $configNC = ([ADSI]"LDAP://RootDSE").configurationNamingContext
    $templatePath = "LDAP://CN=Certificate Templates,CN=Public Key Services,CN=Services,$configNC"

    try {
        $searcher = New-Object System.DirectoryServices.DirectorySearcher
        $searcher.SearchRoot = New-Object System.DirectoryServices.DirectoryEntry($templatePath)

        if ($DisplayName) {
            $searcher.Filter = "(&(objectClass=pKICertificateTemplate)(displayName=$DisplayName))"
        } else {
            $searcher.Filter = "(objectClass=pKICertificateTemplate)"
        }

        $results = $searcher.FindAll()

        foreach ($result in $results) {
            $entry = $result.GetDirectoryEntry()
            [PSCustomObject]@{
                Name = $entry.cn.Value
                DisplayName = $entry.displayName.Value
                DistinguishedName = $entry.distinguishedName.Value
                ObjectGUID = $entry.objectGUID.Value
            }
        }
    } catch {
        Write-Error "Failed to get certificate template: $_"
    }
}

function New-ADCSTemplate {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$DisplayName,

        [Parameter(Mandatory = $true)]
        [string]$JSON,

        [Parameter(Mandatory = $false)]
        [string]$Identity,

        [Parameter(Mandatory = $false)]
        [switch]$Publish,

        [Parameter(Mandatory = $false)]
        [string]$Server
    )

    $configNC = ([ADSI]"LDAP://RootDSE").configurationNamingContext
    $templatePath = "CN=Certificate Templates,CN=Public Key Services,CN=Services,$configNC"

    try {
        # Parse the JSON template definition
        $templateDef = $JSON | ConvertFrom-Json

        # Create the template in AD
        $templateContainer = [ADSI]"LDAP://$templatePath"
        $newTemplate = $templateContainer.Create("pKICertificateTemplate", "CN=$DisplayName")

        # Set basic properties
        $newTemplate.Put("displayName", $DisplayName)

        # Set template-specific properties from JSON
        if ($templateDef.flags) {
            $newTemplate.Put("flags", $templateDef.flags)
        }
        if ($templateDef.revision) {
            $newTemplate.Put("revision", $templateDef.revision)
        }
        if ($templateDef.'msPKI-Cert-Template-OID') {
            $newTemplate.Put("msPKI-Cert-Template-OID", $templateDef.'msPKI-Cert-Template-OID')
        }
        if ($templateDef.'msPKI-Certificate-Application-Policy') {
            $newTemplate.PutEx(2, "msPKI-Certificate-Application-Policy", @($templateDef.'msPKI-Certificate-Application-Policy'))
        }
        if ($templateDef.'msPKI-Certificate-Name-Flag') {
            $newTemplate.Put("msPKI-Certificate-Name-Flag", $templateDef.'msPKI-Certificate-Name-Flag')
        }
        if ($templateDef.'msPKI-Enrollment-Flag') {
            $newTemplate.Put("msPKI-Enrollment-Flag", $templateDef.'msPKI-Enrollment-Flag')
        }
        if ($templateDef.'msPKI-Minimal-Key-Size') {
            $newTemplate.Put("msPKI-Minimal-Key-Size", $templateDef.'msPKI-Minimal-Key-Size')
        }
        if ($templateDef.'msPKI-Private-Key-Flag') {
            $newTemplate.Put("msPKI-Private-Key-Flag", $templateDef.'msPKI-Private-Key-Flag')
        }
        if ($templateDef.'msPKI-RA-Signature') {
            $newTemplate.Put("msPKI-RA-Signature", $templateDef.'msPKI-RA-Signature')
        }
        if ($templateDef.'msPKI-Template-Minor-Revision') {
            $newTemplate.Put("msPKI-Template-Minor-Revision", $templateDef.'msPKI-Template-Minor-Revision')
        }
        if ($templateDef.'msPKI-Template-Schema-Version') {
            $newTemplate.Put("msPKI-Template-Schema-Version", $templateDef.'msPKI-Template-Schema-Version')
        }
        if ($templateDef.pKICriticalExtensions) {
            $newTemplate.PutEx(2, "pKICriticalExtensions", @($templateDef.pKICriticalExtensions))
        }
        if ($templateDef.pKIDefaultCSPs) {
            $newTemplate.PutEx(2, "pKIDefaultCSPs", @($templateDef.pKIDefaultCSPs))
        }
        if ($templateDef.pKIDefaultKeySpec) {
            $newTemplate.Put("pKIDefaultKeySpec", $templateDef.pKIDefaultKeySpec)
        }
        if ($templateDef.pKIExpirationPeriod) {
            $bytes = [System.Convert]::FromHexString($templateDef.pKIExpirationPeriod)
            $newTemplate.Put("pKIExpirationPeriod", $bytes)
        }
        if ($templateDef.pKIExtendedKeyUsage) {
            $newTemplate.PutEx(2, "pKIExtendedKeyUsage", @($templateDef.pKIExtendedKeyUsage))
        }
        if ($templateDef.pKIKeyUsage) {
            $bytes = [System.Convert]::FromHexString($templateDef.pKIKeyUsage)
            $newTemplate.Put("pKIKeyUsage", $bytes)
        }
        if ($templateDef.pKIMaxIssuingDepth) {
            $newTemplate.Put("pKIMaxIssuingDepth", $templateDef.pKIMaxIssuingDepth)
        }
        if ($templateDef.pKIOverlapPeriod) {
            $bytes = [System.Convert]::FromHexString($templateDef.pKIOverlapPeriod)
            $newTemplate.Put("pKIOverlapPeriod", $bytes)
        }

        $newTemplate.SetInfo()

        # Set enrollment permissions if Identity is specified
        if ($Identity) {
            Set-ADCSTemplateACL -DisplayName $DisplayName -Identity $Identity -Enroll
        }

        # Publish the template to all CAs if requested
        if ($Publish) {
            $caPath = "CN=Enrollment Services,CN=Public Key Services,CN=Services,$configNC"
            $caSearcher = New-Object System.DirectoryServices.DirectorySearcher
            $caSearcher.SearchRoot = New-Object System.DirectoryServices.DirectoryEntry("LDAP://$caPath")
            $caSearcher.Filter = "(objectClass=pKIEnrollmentService)"
            $cas = $caSearcher.FindAll()

            foreach ($ca in $cas) {
                $caEntry = $ca.GetDirectoryEntry()
                $templates = @($caEntry.certificateTemplates.Value)
                if ($templates -notcontains $DisplayName) {
                    $templates += $DisplayName
                    $caEntry.Put("certificateTemplates", $templates)
                    $caEntry.SetInfo()
                }
            }
        }

        Write-Output "Certificate template '$DisplayName' created successfully."

    } catch {
        Write-Error "Failed to create certificate template: $_"
        throw
    }
}

function Remove-ADCSTemplate {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$DisplayName,

        [Parameter(Mandatory = $false)]
        [string]$Server
    )

    $configNC = ([ADSI]"LDAP://RootDSE").configurationNamingContext
    $templatePath = "LDAP://CN=Certificate Templates,CN=Public Key Services,CN=Services,$configNC"

    try {
        $template = Get-ADCSTemplate -DisplayName $DisplayName
        if ($template) {
            $entry = [ADSI]"LDAP://$($template.DistinguishedName)"
            $entry.DeleteTree()
            Write-Output "Certificate template '$DisplayName' removed successfully."
        } else {
            Write-Warning "Certificate template '$DisplayName' not found."
        }
    } catch {
        Write-Error "Failed to remove certificate template: $_"
    }
}

function Set-ADCSTemplateACL {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$DisplayName,

        [Parameter(Mandatory = $true)]
        [string]$Identity,

        [Parameter(Mandatory = $false)]
        [switch]$Enroll,

        [Parameter(Mandatory = $false)]
        [switch]$AutoEnroll,

        [Parameter(Mandatory = $false)]
        [string]$Server
    )

    $configNC = ([ADSI]"LDAP://RootDSE").configurationNamingContext

    try {
        $template = Get-ADCSTemplate -DisplayName $DisplayName
        if (-not $template) {
            throw "Certificate template '$DisplayName' not found."
        }

        $entry = [ADSI]"LDAP://$($template.DistinguishedName)"
        $acl = $entry.ObjectSecurity

        # Certificate-Enrollment extended right GUID
        $enrollGuid = [Guid]"0e10c968-78fb-11d2-90d4-00c04f79dc55"
        # Certificate-AutoEnrollment extended right GUID
        $autoEnrollGuid = [Guid]"a05b8cc2-17bc-4802-a710-e7c15ab866a2"

        $account = New-Object System.Security.Principal.NTAccount($Identity)

        if ($Enroll) {
            $ace = New-Object System.DirectoryServices.ActiveDirectoryAccessRule(
                $account,
                [System.DirectoryServices.ActiveDirectoryRights]::ExtendedRight,
                [System.Security.AccessControl.AccessControlType]::Allow,
                $enrollGuid
            )
            $acl.AddAccessRule($ace)
        }

        if ($AutoEnroll) {
            $ace = New-Object System.DirectoryServices.ActiveDirectoryAccessRule(
                $account,
                [System.DirectoryServices.ActiveDirectoryRights]::ExtendedRight,
                [System.Security.AccessControl.AccessControlType]::Allow,
                $autoEnrollGuid
            )
            $acl.AddAccessRule($ace)
        }

        $entry.ObjectSecurity = $acl
        $entry.CommitChanges()

        Write-Output "ACL updated for template '$DisplayName'."

    } catch {
        Write-Error "Failed to set template ACL: $_"
    }
}

Export-ModuleMember -Function Get-ADCSTemplate, New-ADCSTemplate, Remove-ADCSTemplate, Set-ADCSTemplateACL
