@{
    RootModule = 'ADCSTemplate.psm1'
    ModuleVersion = '1.0.0'
    GUID = 'a3b9e8c7-6d5f-4e3a-b2c1-0d9e8f7a6b5c'
    Author = 'SCRAM Project'
    Description = 'PowerShell module for managing ADCS certificate templates'
    PowerShellVersion = '5.1'
    FunctionsToExport = @('Get-ADCSTemplate', 'New-ADCSTemplate', 'Remove-ADCSTemplate', 'Set-ADCSTemplateACL')
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
}
