@{
    RootModule        = 'WinKit.psm1'
    ModuleVersion     = '0.1.0'
    GUID              = 'b3f1c2a4-7d5e-4e8b-9c1a-2f6d8e4a1b3c'
    Author            = 'Daniil Krizhanovskyi'
    Description       = 'Modular Windows automation toolkit: dev environment, maintenance, monitoring.'
    PowerShellVersion = '7.4'
    FunctionsToExport = @(
        'Test-DevEnvironment',
        'Update-DevTools',
        'Invoke-SystemCleanup',
        'Get-SystemInventory',
        'Export-HealthReport'
    )
    CmdletsToExport   = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('Windows', 'Automation', 'DevOps', 'Monitoring')
            ProjectUri = 'https://github.com/dkrizhanovskyi/winkit'
        }
    }
}
