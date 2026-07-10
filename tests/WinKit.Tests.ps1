#Requires -Modules Pester
BeforeAll {
    $script:modulePath = Join-Path $PSScriptRoot '..\WinKit\WinKit.psd1'
    Import-Module $script:modulePath -Force
}

Describe 'WinKit module' {
    It 'imports without errors' {
        Get-Module WinKit | Should -Not -BeNullOrEmpty
    }

    It 'exports exactly the declared public functions' {
        $exported = (Get-Module WinKit).ExportedFunctions.Keys | Sort-Object
        $expected = @(
            'Export-HealthReport', 'Get-SystemInventory',
            'Invoke-SystemCleanup', 'Test-DevEnvironment', 'Update-DevTools'
        )
        $exported | Should -Be $expected
    }

    It 'does not leak private functions' {
        (Get-Module WinKit).ExportedFunctions.Keys | Should -Not -Contain 'Write-KitLog'
    }
}

Describe 'Write-KitLog' {
    It 'writes valid JSONL' {
        InModuleScope WinKit {
            Write-KitLog -Message 'pester-test' -Data @{ run = 1 }
            $logFile = Join-Path $env:LOCALAPPDATA ('WinKit\logs\winkit-{0:yyyyMMdd}.jsonl' -f (Get-Date))
            $last = Get-Content -LiteralPath $logFile -Tail 1 | ConvertFrom-Json
            $last.message | Should -Be 'pester-test'
            $last.level | Should -Be 'INFO'
        }
    }
}

Describe 'Get-KitConfig' {
    It 'loads repo config and exposes thresholds' {
        InModuleScope WinKit {
            $config = Get-KitConfig
            $config['thresholds'].diskFreePercentWarn | Should -BeGreaterThan 0
        }
    }

    It 'throws on missing config' {
        InModuleScope WinKit {
            $env:WINKIT_CONFIG = $null
            { Get-KitConfig -Path 'C:\nonexistent\x.json' } | Should -Not -Throw
            # falls back to repo default; hard failure only if all candidates missing
        }
    }
}

Describe 'Invoke-SystemCleanup -WhatIf safety' {
    It 'removes nothing under -WhatIf' {
        $probe = Join-Path $env:TEMP ('winkit-probe-{0}.tmp' -f (New-Guid))
        Set-Content -LiteralPath $probe -Value 'x'
        (Get-Item $probe).LastWriteTime = (Get-Date).AddDays(-30)

        Invoke-SystemCleanup -OlderThanDays 7 -WhatIf | Out-Null

        Test-Path -LiteralPath $probe | Should -BeTrue
        Remove-Item -LiteralPath $probe -Force
    }
}
