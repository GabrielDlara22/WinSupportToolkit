@{
    RootModule        = 'WinSupportToolkit.psm1'
    ModuleVersion     = '0.1.0'
    GUID              = '3f6c2a1e-8b4d-4e7a-9c15-2d8f0b6a7e31'
    Author            = 'GabrielDlara22'
    Description       = 'Kit de ferramentas PowerShell para suporte técnico Windows: diagnóstico, otimização e correção de problemas comuns.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
        'Get-HealthReport'
        'Optimize-PC'
        'Repair-Camera'
        'Reset-WindowsUpdate'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('Windows', 'Suporte', 'HelpDesk', 'Diagnostico', 'Otimizacao')
            ProjectUri = 'https://github.com/GabrielDlara22/WinSupportToolkit'
            LicenseUri = 'https://github.com/GabrielDlara22/WinSupportToolkit/blob/main/LICENSE'
        }
    }
}
