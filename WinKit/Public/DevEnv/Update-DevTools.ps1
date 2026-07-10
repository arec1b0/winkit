function Update-DevTools {
    <#
    .SYNOPSIS
        Upgrades pinned dev tools via winget. Supports -WhatIf.
    .EXAMPLE
        Update-DevTools -WhatIf
    .NOTES
        Only packages listed in config 'wingetPackages' are touched --
        no blind 'winget upgrade --all'.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '',
        Justification = 'Operates on a pinned set of tools by design')]
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    param(
        [string]$ConfigPath
    )

    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw 'winget not found. Install App Installer from Microsoft Store.'
    }

    $config   = Get-KitConfig -Path $ConfigPath
    $packages = $config['wingetPackages']
    if (-not $packages) { throw "Config missing 'wingetPackages' array." }

    foreach ($pkg in $packages) {
        if ($PSCmdlet.ShouldProcess($pkg, 'winget upgrade')) {
            Write-KitLog -Message 'Upgrading package' -Data @{ package = $pkg }
            winget upgrade --id $pkg --exact --silent `
                --accept-source-agreements --accept-package-agreements
            if ($LASTEXITCODE -notin 0, -1978335189) {
                # -1978335189 = APPINSTALLER_CLI_ERROR_UPDATE_NOT_APPLICABLE (already latest)
                Write-KitLog -Level ERROR -Message 'winget upgrade failed' `
                    -Data @{ package = $pkg; exitCode = $LASTEXITCODE }
            }
        }
    }
}