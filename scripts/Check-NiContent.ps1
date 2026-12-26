<#
.SYNOPSIS
    Verify extracted Native Instruments library content before/after install.

.DESCRIPTION
    Counts the .nicnt registration files under an extracted Kontakt/Native
    Instruments library and reports the size of every top-level library
    directory. Catches half-extracted ISOs and missing content before the
    installer or the plugin complains.

.PARAMETER RootPath
    Root of the extracted library (e.g. the Kontakt ISO data directory).

.EXAMPLE
    .\Check-NiContent.ps1 -RootPath 'D:\extract\KontaktIso\data\OFFLINE'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$RootPath
)

$nicnts = Get-ChildItem -LiteralPath $RootPath -Recurse -Filter *.nicnt -ErrorAction SilentlyContinue
Write-Output ("Nicnt count: " + $nicnts.Count)
$nicnts | ForEach-Object { Write-Output ("{0}  {1}" -f $_.FullName, $_.Length) }

Write-Output '--- top-level dirs with sizes ---'
Get-ChildItem -LiteralPath $RootPath -Directory | ForEach-Object {
    $sz = (Get-ChildItem -LiteralPath $_.FullName -Recurse -File -ErrorAction SilentlyContinue |
        Measure-Object Length -Sum).Sum
    Write-Output ("{0}  {1} MB" -f $_.Name, [math]::Round($sz / 1MB, 1))
}