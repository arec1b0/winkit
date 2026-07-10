function Invoke-SystemCleanup {
    <#
    .SYNOPSIS
        Cleans temp locations and (optionally) Docker resources. Supports -WhatIf.
    .EXAMPLE
        Invoke-SystemCleanup -WhatIf
    .EXAMPLE
        Invoke-SystemCleanup -OlderThanDays 7 -IncludeDocker -Confirm:$false
    .OUTPUTS
        PSCustomObject: Target, Candidates, FilesRemoved, FreedMB, Note
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [ValidateRange(0, 365)]
        [int]$OlderThanDays = 7,

        [switch]$IncludeDocker
    )

    $isElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
        ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isElevated) {
        Write-KitLog -Level WARN -Message 'Not elevated: WindowsTemp will be skipped or partial'
    }

    $cutoff  = (Get-Date).AddDays(-$OlderThanDays)
    $targets = @(
        @{ Name = 'UserTemp';    Path = $env:TEMP;          NeedsElevation = $false }
        @{ Name = 'WindowsTemp'; Path = 'C:\Windows\Temp';  NeedsElevation = $true }
    )

    $report = foreach ($target in $targets) {
        if (-not (Test-Path -LiteralPath $target.Path)) { continue }

        $note = if ($target.NeedsElevation -and -not $isElevated) { 'access limited: not elevated' } else { '' }

        # @() guarantees an array even when access is denied and nothing is returned
        $files = @(
            Get-ChildItem -LiteralPath $target.Path -File -Recurse -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.LastWriteTime -lt $cutoff }
        )

        if ($files.Count -eq 0) {
            [pscustomobject]@{
                Target       = $target.Name
                Candidates   = 0
                FilesRemoved = 0
                FreedMB      = 0
                Note         = $note
            }
            continue
        }

        $candidateBytes = 0
        foreach ($file in $files) { $candidateBytes += $file.Length }
        $candidateMB = [math]::Round($candidateBytes / 1MB, 1)

        $removed    = 0
        $freedBytes = 0
        $action = "Remove $($files.Count) files older than $OlderThanDays days (~$candidateMB MB)"

        if ($PSCmdlet.ShouldProcess($target.Path, $action)) {
            foreach ($file in $files) {
                try {
                    $length = $file.Length
                    Remove-Item -LiteralPath $file.FullName -Force -ErrorAction Stop
                    $removed++
                    $freedBytes += $length
                }
                catch {
                    # Locked files are expected in temp dirs -- log at DEBUG, move on.
                    Write-KitLog -Level DEBUG -Message 'Skipped locked file' `
                        -Data @{ path = $file.FullName }
                }
            }
        }

        [pscustomobject]@{
            Target       = $target.Name
            Candidates   = $files.Count
            FilesRemoved = $removed
            FreedMB      = [math]::Round($freedBytes / 1MB, 1)
            Note         = $note
        }
    }

    if ($IncludeDocker -and (Get-Command docker -ErrorAction SilentlyContinue)) {
        if ($PSCmdlet.ShouldProcess('Docker', 'docker system prune -f (dangling only)')) {
            $pruneOutput = docker system prune -f 2>&1 | Out-String
            Write-KitLog -Message 'Docker prune completed' -Data @{ output = $pruneOutput.Trim() }
        }
    }

    Write-KitLog -Message 'System cleanup finished' `
        -Data @{ report = @($report | ForEach-Object { "$($_.Target): removed $($_.FilesRemoved)/$($_.Candidates), $($_.FreedMB) MB" }) }

    $report
}