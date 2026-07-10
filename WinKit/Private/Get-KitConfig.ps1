function Get-KitConfig {
    <#
    .SYNOPSIS
        Loads winkit.json config. Search order: -Path, $env:WINKIT_CONFIG, repo default.
    #>
    [CmdletBinding()]
    param(
        [string]$Path
    )

    $candidates = @(
        $Path
        $env:WINKIT_CONFIG
        (Join-Path $PSScriptRoot '..\..\config\winkit.json')
    ) | Where-Object { $_ }

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            try {
                return Get-Content -LiteralPath $candidate -Raw | ConvertFrom-Json -AsHashtable
            }
            catch {
                throw "Config at '$candidate' is not valid JSON: $_"
            }
        }
    }
    throw 'No winkit.json found. Set WINKIT_CONFIG or pass -Path.'
}
