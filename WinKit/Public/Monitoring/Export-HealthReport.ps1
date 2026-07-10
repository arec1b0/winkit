function Export-HealthReport {
    <#
    .SYNOPSIS
        Evaluates inventory against config thresholds, writes JSON report.
    .DESCRIPTION
        Status: OK | WARN | CRITICAL. Designed for scheduled runs —
        parse the JSON or check exit behavior from a wrapper script.
    .EXAMPLE
        Export-HealthReport -OutputPath C:\Reports
    #>
    [CmdletBinding()]
    param(
        [string]$ConfigPath,

        [string]$OutputPath = (Join-Path $env:LOCALAPPDATA 'WinKit\reports')
    )

    $config     = Get-KitConfig -Path $ConfigPath
    $thresholds = $config['thresholds']
    $inventory  = Get-SystemInventory

    $issues = [System.Collections.Generic.List[string]]::new()

    foreach ($disk in $inventory.Disks) {
        if ($disk.FreePercent -lt $thresholds.diskFreePercentCritical) {
            $issues.Add("CRITICAL: $($disk.Drive) free $($disk.FreePercent)%")
        }
        elseif ($disk.FreePercent -lt $thresholds.diskFreePercentWarn) {
            $issues.Add("WARN: $($disk.Drive) free $($disk.FreePercent)%")
        }
    }

    $memFreePercent = [math]::Round(100 * $inventory.MemoryFreeGB / $inventory.MemoryTotalGB, 1)
    if ($memFreePercent -lt $thresholds.memoryFreePercentWarn) {
        $issues.Add("WARN: memory free $memFreePercent%")
    }
    if ($inventory.PendingReboot) {
        $issues.Add('WARN: pending reboot')
    }

    $status = if ($issues -match '^CRITICAL') { 'CRITICAL' }
              elseif ($issues.Count -gt 0)    { 'WARN' }
              else                            { 'OK' }

    $report = [pscustomobject]@{
        Status    = $status
        Issues    = $issues
        Inventory = $inventory
    }

    if (-not (Test-Path -LiteralPath $OutputPath)) {
        New-Item -ItemType Directory -Path $OutputPath -Force | Out-Null
    }
    $file = Join-Path $OutputPath ('health-{0:yyyyMMdd-HHmmss}.json' -f (Get-Date))
    $report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $file -Encoding utf8

    Write-KitLog -Level $(if ($status -eq 'OK') { 'INFO' } else { 'WARN' }) `
        -Message "Health report: $status" -Data @{ file = $file; issues = @($issues) }

    $report
}
