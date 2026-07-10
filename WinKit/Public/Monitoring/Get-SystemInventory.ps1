function Get-SystemInventory {
    <#
    .SYNOPSIS
        Snapshot of OS, CPU, memory, disks, top processes, pending reboot.
    .OUTPUTS
        PSCustomObject
    #>
    [CmdletBinding()]
    param()

    $os  = Get-CimInstance Win32_OperatingSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1

    $disks = Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
        [pscustomobject]@{
            Drive       = $_.DeviceID
            SizeGB      = [math]::Round($_.Size / 1GB, 1)
            FreeGB      = [math]::Round($_.FreeSpace / 1GB, 1)
            FreePercent = if ($_.Size) { [math]::Round(100 * $_.FreeSpace / $_.Size, 1) } else { 0 }
        }
    }

    $topProcesses = Get-Process |
        Sort-Object WorkingSet64 -Descending |
        Select-Object -First 5 Name,
            @{ N = 'MemoryMB'; E = { [math]::Round($_.WorkingSet64 / 1MB, 0) } }

    $rebootKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
    )
    $pendingReboot = [bool]($rebootKeys | Where-Object { Test-Path -LiteralPath $_ })

    $inventory = [pscustomobject]@{
        Timestamp     = (Get-Date).ToUniversalTime().ToString('o')
        Hostname      = $env:COMPUTERNAME
        OS            = $os.Caption
        OSBuild       = $os.BuildNumber
        UptimeHours   = [math]::Round(((Get-Date) - $os.LastBootUpTime).TotalHours, 1)
        CPU           = $cpu.Name
        MemoryTotalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
        MemoryFreeGB  = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
        Disks         = $disks
        TopProcesses  = $topProcesses
        PendingReboot = $pendingReboot
    }

    Write-KitLog -Message 'Inventory collected' -Data @{ hostname = $inventory.Hostname }
    $inventory
}
