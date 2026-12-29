Describe 'Get-ScrollPosition' {
    BeforeAll {
        # Pure function, no Spectre.Console dependency: dot-source directly
        # instead of building/importing the whole module.
        . (Join-Path $PSScriptRoot '../PesterExplorer/Private/Get-ScrollPosition.ps1')
    }

    Context 'When the list fits entirely within the viewport' {
        It 'returns 0 when ListHeight is 0' {
            Get-ScrollPosition -SelectedIndex 3 -ScrollPosition 0 -ListCount 5 -ListHeight 0 |
                Should -Be 0
        }

        It 'returns 0 when ListCount is not greater than ListHeight' {
            Get-ScrollPosition -SelectedIndex 4 -ScrollPosition 2 -ListCount 5 -ListHeight 5 |
                Should -Be 0
        }
    }

    Context 'When the list needs to scroll' {
        It 'keeps the viewport unchanged when the selection is already visible' {
            # ListHeight 10 -> capacity 8; viewport [2..9] contains index 5
            Get-ScrollPosition -SelectedIndex 5 -ScrollPosition 2 -ListCount 30 -ListHeight 10 |
                Should -Be 2
        }

        It 'scrolls down just enough to bring a lower selection into view' {
            # capacity 6; viewport [0..5], selecting index 9 must scroll to 4
            Get-ScrollPosition -SelectedIndex 9 -ScrollPosition 0 -ListCount 30 -ListHeight 10 |
                Should -Be 4
        }

        It 'scrolls up just enough to bring a higher selection into view' {
            Get-ScrollPosition -SelectedIndex 4 -ScrollPosition 10 -ListCount 30 -ListHeight 10 |
                Should -Be 4
        }

        It 'clamps to 0 when the selection is the first item' {
            Get-ScrollPosition -SelectedIndex 0 -ScrollPosition 5 -ListCount 30 -ListHeight 10 |
                Should -Be 0
        }

        It 'clamps to the maximum scroll position when the selection is the last item' {
            # capacity 6; max scroll = 30 - 6 = 24
            Get-ScrollPosition -SelectedIndex 29 -ScrollPosition 0 -ListCount 30 -ListHeight 10 |
                Should -Be 24
        }

        It 'ignores an out-of-bounds previous ScrollPosition and scrolls to the selection instead' {
            # Selection 15 is below the bogus 999 scroll position, so the viewport
            # scrolls up to meet it rather than staying pinned out of bounds.
            Get-ScrollPosition -SelectedIndex 15 -ScrollPosition 999 -ListCount 30 -ListHeight 10 |
                Should -Be 15
        }

        It 'uses a minimum capacity of 1 for very small viewports' {
            Get-ScrollPosition -SelectedIndex 2 -ScrollPosition 0 -ListCount 5 -ListHeight 2 |
                Should -Be 2
        }
    }
}
