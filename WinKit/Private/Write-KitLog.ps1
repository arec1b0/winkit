function Write-KitLog {
    <#
    .SYNOPSIS
        Structured JSONL logging to %LOCALAPPDATA%\WinKit\logs.
    .NOTES
        Logging is audit infrastructure: it must fire even under -WhatIf,
        hence explicit -WhatIf:$false on filesystem calls below.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Message,

        [ValidateSet('DEBUG', 'INFO', 'WARN', 'ERROR')]
        [string]$Level = 'INFO',

        [hashtable]$Data
    )

    $entry = [ordered]@{
        ts      = (Get-Date).ToUniversalTime().ToString('o')
        level   = $Level
        message = $Message
        source  = (Get-PSCallStack)[1].Command
    }
    if ($Data) { $entry['data'] = $Data }

    $logDir = Join-Path $env:LOCALAPPDATA 'WinKit\logs'
    if (-not (Test-Path -LiteralPath $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force -WhatIf:$false | Out-Null
    }
    $logFile = Join-Path $logDir ('winkit-{0:yyyyMMdd}.jsonl' -f (Get-Date))

    ($entry | ConvertTo-Json -Compress -Depth 6) |
        Add-Content -LiteralPath $logFile -Encoding utf8 -WhatIf:$false

    switch ($Level) {
        'ERROR' { Write-Error -Message $Message -ErrorAction Continue }
        'WARN'  { Write-Warning -Message $Message }
        default { Write-Verbose -Message $Message }
    }
}