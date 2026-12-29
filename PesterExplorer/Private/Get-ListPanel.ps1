function Get-ListPanel {
    <#
    .SYNOPSIS
    Create a list panel for displaying items in a TUI.

    .DESCRIPTION
    This function generates a list panel that displays items in a TUI (Text User
    Interface) using Spectre.Console. It formats the items based on whether they
    are selected or not, and handles special cases like parent directories.

    .PARAMETER List
    An array of strings to display in the list. Each item can be a file path,
    a test name, or a special item like '..' for parent directories.

    .PARAMETER SelectedItem
    The item that is currently selected in the list. This will be highlighted
    differently from unselected items.

    .PARAMETER SelectedPane
    Indicates which pane is currently selected. Affects the border color of the panel.

    .PARAMETER ListScrollPosition
    The scroll position of the list viewport, as computed by Get-ScrollPosition.
    Ignored unless the list is taller than ListHeight.

    .PARAMETER ListHeight
    The height of the list viewport. When the list has more items than this,
    only the items within the viewport (around ListScrollPosition) are shown,
    with "..." / "...more" indicators for hidden items above/below.

    .EXAMPLE
    Get-ListPanel -List @('file1.txt', 'file2.txt', '..') -SelectedItem 'file1.txt'

    This example creates a list panel with three items, highlighting 'file1.txt'
    as the selected item.

    .EXAMPLE
    Get-ListPanel -List $longList -SelectedItem 'item5' -ListScrollPosition 2 -ListHeight 10

    This example creates a list panel showing only the items visible in a 10-row
    viewport starting at scroll position 2.
    .NOTES
    This is meant to be called by the main TUI function: Show-PesterResult
    #>
    [CmdletBinding()]
    param (
        [array]
        $List,
        [string]
        $SelectedItem,
        [string]$SelectedPane = "list",
        [int]$ListScrollPosition = 0,
        [int]$ListHeight = 0
    )
    $paneColor = if($SelectedPane -ne "list") {
        # If the selected pane is not preview, return an empty panel
        "blue"
    } else {
        "white"
    }
    $unselectedStyle = @{
        RootColor      = [Spectre.Console.Color]::Grey
        SeparatorColor = [Spectre.Console.Color]::Grey
        StemColor      = [Spectre.Console.Color]::Grey
        LeafColor      = [Spectre.Console.Color]::White
    }
    # Keep this viewport-capacity formula in sync with Get-ScrollPosition.
    # Reserve 2 rows for the "..."/"...more" indicators and 2 more for the
    # selected item's own Padding 1 (it renders with a blank row above and
    # below), since the selected item is always somewhere in the viewport.
    $isScrollable = $ListHeight -gt 0 -and $List.Count -gt $ListHeight
    $visibleList = if ($isScrollable) {
        $capacity = [Math]::Max($ListHeight - 4, 1)
        $startIndex = [Math]::Max(0, [Math]::Min($ListScrollPosition, $List.Count - $capacity))
        $endIndex = [Math]::Min($startIndex + $capacity - 1, $List.Count - 1)
        $List[$startIndex..$endIndex]
    } else {
        $List
    }
    # Force an array: piping a single-item list through ForEach-Object returns
    # a bare object, and += below would then try to invoke that object's own
    # (nonexistent) addition operator instead of appending to a collection.
    $results = @($visibleList | ForEach-Object {
        $name = $_
        if($name -eq '..') {
            # This is a parent item, so we show it as a folder
            if ($name -eq $SelectedItem) {
                Write-SpectreHost ":up_arrow: [Turquoise2]$name[/]" -PassThru |
                    Format-SpectrePadded -Padding 1
            } else {
                Write-SpectreHost "$name" -PassThru |
                    Format-SpectrePadded -Padding 0
            }
        }
        elseif(Test-Path $name){
            $relativePath = [System.IO.Path]::GetRelativePath(
                (Get-Location).Path,
                $name
            )
            if ($name -eq $SelectedItem) {
                Format-SpectreTextPath -Path $relativePath |
                    Format-SpectrePadded -Padding 1
            } else {
                $formatSpectreTextPathSplat = @{
                    Path = $relativePath
                    PathStyle = $unselectedStyle
                }
                Format-SpectreTextPath @formatSpectreTextPathSplat |
                    Format-SpectrePadded -Padding 0
            }
        }
        else {
            if ($name -eq $SelectedItem) {
                $writeSpectreHostSplat = @{
                    PassThru = $true
                    Message = ":right_arrow: [Turquoise2]$name[/]"
                }
                Write-SpectreHost @writeSpectreHostSplat |
                    Format-SpectrePadded -Padding 1
            } else {
                Write-SpectreHost $name -PassThru |
                    Format-SpectrePadded -Padding 0
            }
        }
    })
    if ($isScrollable) {
        if ($startIndex -gt 0) {
            $results = @("[grey]...[/]" | Write-SpectreHost -PassThru | Format-SpectrePadded -Padding 0) + $results
        }
        if ($endIndex -lt ($List.Count - 1)) {
            $results += "[grey]...more[/]" | Write-SpectreHost -PassThru | Format-SpectrePadded -Padding 0
        }
    }
    $results |
        Format-SpectreRows |
        Format-SpectrePanel -Header "[white]List[/]" -Expand -Color $paneColor
}
