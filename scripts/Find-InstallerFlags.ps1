<#
.SYNOPSIS
    Discover silent/repair/uninstall flags inside a Windows setup executable.

.DESCRIPTION
    Reads the binary of an installer executable and greps its ASCII strings
    for command-line flags (silent install, install dir, content dest,
    repair, uninstall...). Many audio-software setups hide undocumented
    flags that turn a click-through wizard into a one-liner.

.PARAMETER Path
    Path to the setup executable.

.PARAMETER Patterns
    Strings to look for. Defaults cover the common InstallAware flags.

.EXAMPLE
    .\Find-InstallerFlags.ps1 -Path '.\Kontakt 8 Setup PC.exe'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Path,
    [string[]]$Patterns = @(
        'CMDLINE', 'SILENT', '/silent', '/s ', 'INSTALLDIR',
        'CONTENTDEST', 'REPAIR', 'UNINSTALL', 'MAINTENANCE', 'LOGGED'
    )
)

$bytes = [System.IO.File]::ReadAllBytes($Path)
$text = [System.Text.Encoding]::ASCII.GetString($bytes)

foreach ($p in $Patterns) {
    $idx = 0; $count = 0
    while ($idx -lt $text.Length -and $count -lt 3) {
        $found = $text.IndexOf($p, $idx)
        if ($found -lt 0) { break }
        $start = [Math]::Max(0, $found - 60)
        $len = [Math]::Min(200, $text.Length - $start)
        $snippet = ($text.Substring($start, $len) -replace '[^\x20-\x7E]', '.')
        Write-Output ("[{0}] @{1} : {2}" -f $p, $found, $snippet)
        $idx = $found + $p.Length
        $count++
    }
}