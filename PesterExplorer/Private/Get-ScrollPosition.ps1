function Get-ScrollPosition {
    <#
    .SYNOPSIS
    Compute the scroll position for a list viewport that keeps a selected index visible.

    .DESCRIPTION
    Given the currently selected index, the viewport's previous scroll position, the
    total number of items in the list, and the viewport's height, this returns the
    scroll position that keeps the selected index inside the visible window while
    moving the window as little as possible (minimal-scroll / "keep item visible"
    behavior, matching how the preview pane's ScrollPosition is carried as state).

    This is a pure function with no rendering dependencies, so it is unit-testable
    in isolation. `Get-ListPanel` uses the same viewport-capacity formula when it
    slices `List` for display; both must stay in sync.

    .PARAMETER SelectedIndex
    The index of the currently selected item within the full list.

    .PARAMETER ScrollPosition
    The viewport's scroll position from the previous render.

    .PARAMETER ListCount
    The total number of items in the list.

    .PARAMETER ListHeight
    The height of the list viewport. When 0, or when the list fits entirely within
    it, no scrolling is needed and 0 is returned.

    .EXAMPLE
    Get-ScrollPosition -SelectedIndex 12 -ScrollPosition 0 -ListCount 30 -ListHeight 10

    Returns the scroll position needed to bring item 12 back into view.

    .NOTES
    This is meant to be called once per input tick by Show-PesterResult, after
    navigation updates the selected item - not duplicated per key handler.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [int]
        $SelectedIndex,
        [Parameter(Mandatory = $true)]
        [int]
        $ScrollPosition,
        [Parameter(Mandatory = $true)]
        [int]
        $ListCount,
        [Parameter(Mandatory = $true)]
        [int]
        $ListHeight
    )
    if ($ListHeight -le 0 -or $ListCount -le $ListHeight) {
        # Nothing to scroll: the whole list fits in the viewport.
        return 0
    }

    # Reserve 2 rows for the "more above"/"more below" indicators (so the
    # viewport's item capacity stays constant instead of flickering by one row
    # as indicators appear/disappear) and 2 more for the selected item's own
    # Padding 1, which renders as a blank row above and below it. Keep this in
    # sync with Get-ListPanel's identical capacity formula.
    $capacity = [Math]::Max($ListHeight - 4, 1)
    $maxScrollPosition = $ListCount - $capacity

    $newScrollPosition = if ($SelectedIndex -lt $ScrollPosition) {
        # Selection moved above the viewport: scroll up to meet it.
        $SelectedIndex
    } elseif ($SelectedIndex -ge ($ScrollPosition + $capacity)) {
        # Selection moved below the viewport: scroll down just enough to meet it.
        $SelectedIndex - $capacity + 1
    } else {
        # Selection is already visible: leave the viewport where it is.
        $ScrollPosition
    }

    [Math]::Max(0, [Math]::Min($newScrollPosition, $maxScrollPosition))
}
