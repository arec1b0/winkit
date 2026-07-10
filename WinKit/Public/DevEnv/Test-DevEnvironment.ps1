function Test-DevEnvironment {
    <#
    .SYNOPSIS
        Verifies dev toolchain availability and versions against config.
    .EXAMPLE
        Test-DevEnvironment | Format-Table
    .OUTPUTS
        PSCustomObject: Tool, Found, Version, Path
    #>
    [CmdletBinding()]
    param(
        [string]$ConfigPath
    )

    $config = Get-KitConfig -Path $ConfigPath
    $tools  = $config['devTools']
    if (-not $tools) { throw "Config missing 'devTools' array." }

    $results = foreach ($tool in $tools) {
        $cmd = Get-Command -Name $tool.command -ErrorAction SilentlyContinue
        $version = $null
        if ($cmd -and $tool.versionArgs) {
            try {
                $raw = & $tool.command @($tool.versionArgs) 2>&1 | Select-Object -First 1
                $version = "$raw".Trim()
            }
            catch { $version = 'error reading version' }
        }
        [pscustomobject]@{
            Tool    = $tool.name
            Found   = [bool]$cmd
            Version = $version
            Path    = $cmd.Source
        }
    }

    $missing = @($results | Where-Object { -not $_.Found })
    if ($missing.Count -gt 0) {
        Write-KitLog -Level WARN -Message 'Dev environment check: missing tools' `
            -Data @{ missing = $missing.Tool }
    }
    else {
        Write-KitLog -Message 'Dev environment check: all tools present'
    }

    $results
}
