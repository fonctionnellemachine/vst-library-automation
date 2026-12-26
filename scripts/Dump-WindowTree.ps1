<#
.SYNOPSIS
    Dump the UI-Automation control tree of a window, recursively.

.DESCRIPTION
    Finds a top-level window by title and prints its full UI-Automation
    tree (control type, name, automation id, enabled state). Useful to see
    what a dialog actually contains before automating it, or to debug why
    a click target cannot be found.

.PARAMETER WindowTitle
    Title of the top-level window to inspect.

.PARAMETER MaxDepth
    Maximum recursion depth. Default: 6.

.EXAMPLE
    .\Dump-WindowTree.ps1 -WindowTitle 'Native Instruments Kontakt 8 - InstallAware Wizard'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$WindowTitle,
    [int]$MaxDepth = 6
)

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

$root = [System.Windows.Automation.AutomationElement]::RootElement
$cond = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::NameProperty, $WindowTitle)
$win = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $cond)
if (-not $win) { Write-Output "WINDOW NOT FOUND: $WindowTitle"; exit 1 }

function Dump($el, $depth) {
    if ($depth -gt $MaxDepth) { return }
    $pad = ' ' * ($depth * 2)
    try {
        $name = $el.Current.Name
        $ct = $el.Current.ControlType.ProgrammaticName
        $auto = $el.Current.AutomationId
        $en = $el.Current.IsEnabled
        Write-Output ("{0}{1} [{2}] id={3} enabled={4}" -f $pad, $ct, $name, $auto, $en)
    } catch {
        Write-Output "$pad<ERR>"
    }
    $walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
    $child = $walker.GetFirstChild($el)
    while ($null -ne $child) {
        Dump $child ($depth + 1)
        $child = $walker.GetNextSibling($child)
    }
}

Dump $win 0