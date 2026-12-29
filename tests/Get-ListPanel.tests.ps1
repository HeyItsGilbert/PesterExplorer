Describe 'Get-ListPanel' {
    BeforeAll {
        . (Join-Path $PSScriptRoot 'Helpers.ps1')
        $manifest = Import-PowerShellDataFile -Path $env:BHPSModuleManifest
        $outputDir = Join-Path -Path $env:BHProjectPath -ChildPath 'Output'
        $outputModDir = Join-Path -Path $outputDir -ChildPath $env:BHProjectName
        $outputModVerDir = Join-Path -Path $outputModDir -ChildPath $manifest.ModuleVersion
        $outputModVerManifest = Join-Path -Path $outputModVerDir -ChildPath "$($env:BHProjectName).psd1"

        # Get module commands
        # Remove all versions of the module from the session. Pester can't handle multiple versions.
        Get-Module $env:BHProjectName | Remove-Module -Force -ErrorAction Ignore
        Import-Module -Name $outputModVerManifest -Verbose:$false -ErrorAction Stop

        InModuleScope $env:BHProjectName {
            $script:shortList = @('Test1', 'Test2', 'Test3')
            $script:longList = 1..30 | ForEach-Object { "Test$_" }
        }
    }

    It 'should return a Spectre.Console.Panel object' {
        InModuleScope $env:BHProjectName {
            $panel = Get-ListPanel -List $script:shortList -SelectedItem 'Test1'
            $panel.GetType().ToString() | Should -BeExactly 'Spectre.Console.Panel'
        }
    }

    Context 'Without a viewport (ListHeight 0, or the list already fits)' {
        It 'shows every item when ListHeight is 0' {
            InModuleScope $env:BHProjectName {
                $panel = Get-ListPanel -List $script:longList -SelectedItem 'Test1' -ListHeight 0
                $text = global:Get-RenderedText -Panel $panel
                $text | Should -BeLike '*Test30*'
                $text | Should -Not -BeLike '*...*'
            }
        }

        It 'shows every item, with no scroll indicators, when the list fits within ListHeight' {
            InModuleScope $env:BHProjectName {
                $panel = Get-ListPanel -List $script:shortList -SelectedItem 'Test1' -ListHeight 10
                $text = global:Get-RenderedText -Panel $panel
                $text | Should -BeLike '*Test3*'
                $text | Should -Not -BeLike '*...*'
            }
        }
    }

    Context 'With a viewport (ListHeight > 0 and the list is longer)' {
        It 'shows only a "...more" indicator at the top of the list' {
            InModuleScope $env:BHProjectName {
                $panel = Get-ListPanel -List $script:longList -SelectedItem 'Test1' -ListScrollPosition 0 -ListHeight 10
                $text = global:Get-RenderedText -Panel $panel
                $text | Should -BeLike '*Test1*'
                $text | Should -Not -BeLike '*Test30*'
                $text | Should -BeLike '*...more*'
            }
        }

        It 'shows a "..." indicator above and a "...more" indicator below when scrolled into the middle' {
            InModuleScope $env:BHProjectName {
                $panel = Get-ListPanel -List $script:longList -SelectedItem 'Test15' -ListScrollPosition 10 -ListHeight 10
                $lines = (global:Get-RenderedText -Panel $panel) -split "`n" | ForEach-Object { $_.Trim() }
                $lines | Should -Contain '...'
                $lines | Should -Contain '...more'
                $lines | Should -Not -Contain 'Test1'
                $lines | Should -Not -Contain 'Test30'
            }
        }

        It 'shows only a leading "..." indicator at the bottom of the list' {
            InModuleScope $env:BHProjectName {
                $panel = Get-ListPanel -List $script:longList -SelectedItem 'Test30' -ListScrollPosition 24 -ListHeight 10
                $lines = (global:Get-RenderedText -Panel $panel) -split "`n" | ForEach-Object { $_.Trim() }
                $lines | Should -Contain '...'
                ($lines -join "`n") | Should -BeLike '*Test30*'
                $lines | Should -Not -Contain '...more'
                $lines | Should -Not -Contain 'Test1'
            }
        }

        It 'keeps the viewport within bounds even if ListScrollPosition is out of range' {
            InModuleScope $env:BHProjectName {
                { Get-ListPanel -List $script:longList -SelectedItem 'Test1' -ListScrollPosition 9999 -ListHeight 10 } |
                    Should -Not -Throw
            }
        }

        It 'does not fail when the viewport capacity is reduced to a single item' {
            InModuleScope $env:BHProjectName {
                # ListHeight 5 -> capacity 1: the visible slice, and the formatted
                # $results built from it, are then a single (non-array) item. At
                # the top of the list only the "...more" indicator applies, so
                # nothing upstream coerces $results to an array first - this is
                # exactly the case that breaks appending via '+=' without an
                # explicit @() coercion.
                $panel = Get-ListPanel -List $script:longList -SelectedItem 'Test1' -ListScrollPosition 0 -ListHeight 5
                $lines = (global:Get-RenderedText -Panel $panel) -split "`n" | ForEach-Object { $_.Trim() }
                $lines | Should -Not -Contain '...'
                $lines | Should -Contain '...more'
            }
        }
    }
}
