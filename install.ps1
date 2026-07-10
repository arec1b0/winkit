#Requires -Version 7.4
<#
.SYNOPSIS
    Symlinks WinKit into the user module path for `Import-Module WinKit`.
#>
[CmdletBinding(SupportsShouldProcess)]
param()

$source = Join-Path $PSScriptRoot 'WinKit'
$target = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\Modules\WinKit'

if (Test-Path -LiteralPath $target) {
    Write-Warning "Already installed at $target — remove it first to reinstall."
    return
}

if ($PSCmdlet.ShouldProcess($target, "Link module from $source")) {
    New-Item -ItemType Directory -Path (Split-Path $target) -Force | Out-Null
    New-Item -ItemType SymbolicLink -Path $target -Target $source | Out-Null
    Write-Host "Installed. Run: Import-Module WinKit; Get-Command -Module WinKit"
}
