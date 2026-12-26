<#
.SYNOPSIS
    Drive an InstallAware-style Windows installer unattended.

.DESCRIPTION
    Launches an installer, watches its wizard window, and clicks Next/Finish
    as pages appear. Detects stalled pages by hashing the wizard's title
    band; when a page stalls twice it assumes an EULA-style checkbox is
    blocking progress and clicks the observed checkbox position. Useful for
    batch-installing audio software (Native Instruments and friends) that
    would otherwise sit and wait for a human.

.PARAMETER Exe
    Path to the installer executable.

.PARAMETER WorkDir
    Working directory for the installer process. Default: current directory.

.PARAMETER WindowPattern
    Regex matched against top-level window titles to find the wizard.
    Default: 'InstallAware Wizard'.

.PARAMETER MaxIterations
    Safety limit on polling loops. Default: 200 (about 10 minutes at 3s).

.PARAMETER PollSeconds
    Delay between polls. Default: 3.

.EXAMPLE
    .\Invoke-InstallerWizard.ps1 -Exe .\setup.exe
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Exe,
    [string]$WorkDir = (Get-Location).Path,
    [string]$WindowPattern = 'InstallAware Wizard',
    [int]$MaxIterations = 200,
    [int]$PollSeconds = 3
)

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class MKW {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@

function ClickAt($hwnd, $x, $y) {
    [MKW]::SetForegroundWindow($hwnd) | Out-Null
    Start-Sleep -Milliseconds 300
    [MKW]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 200
    [MKW]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 100
    [MKW]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
}

$root = [System.Windows.Automation.AutomationElement]::RootElement
$proc = Start-Process -FilePath $Exe -WorkingDirectory $WorkDir -PassThru
Write-Output "LAUNCHED pid=$($proc.Id)"

$prevHash = ''
$stall = 0
$done = $false
for ($i = 1; $i -le $MaxIterations -and -not $done; $i++) {
    Start-Sleep -Seconds $PollSeconds
    if ($proc.HasExited) {
        Write-Output "iter $i PROC EXITED code=$($proc.ExitCode)"
        $done = $true
        break
    }
    $win = $null
    foreach ($w in $root.FindAll([System.Windows.Automation.TreeScope]::Children,
            [System.Windows.Automation.Condition]::TrueCondition)) {
        if ($w.Current.Name -match $WindowPattern) { $win = $w; break }
    }
    if (-not $win) { Write-Output "iter $i no wizard window"; continue }

    $hwnd = [IntPtr]($win.Current.NativeWindowHandle)
    $rr = $win.Current.BoundingRectangle

    # Hash the title band to detect page changes
    $bw = [int]$rr.Width; $bh = 90
    $bmp = New-Object System.Drawing.Bitmap $bw, $bh
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen([int]$rr.X, [int]$rr.Y, 0, 0, (New-Object System.Drawing.Size $bw, $bh))
    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    $hash = [System.BitConverter]::ToString(
        (New-Object Security.Cryptography.MD5CryptoServiceProvider).ComputeHash($ms.ToArray()))
    $g.Dispose(); $bmp.Dispose(); $ms.Dispose()
    if ($hash -eq $prevHash) { $stall++ } else { $stall = 0 }
    $prevHash = $hash

    # Find Finish / Next buttons
    $fin = $null; $next = $null
    foreach ($c in $win.FindAll([System.Windows.Automation.TreeScope]::Children,
            [System.Windows.Automation.Condition]::TrueCondition)) {
        if ($c.Current.Name -match 'Finish') { $fin = $c }
        if ($c.Current.Name -match 'Next') { $next = $c }
    }
    if ($fin) {
        $r = $fin.Current.BoundingRectangle
        ClickAt $hwnd ([int]($r.X + $r.Width / 2)) ([int]($r.Y + $r.Height / 2))
        Write-Output "iter $i clicked FINISH"
        Start-Sleep -Seconds 5
        $done = $true
        break
    }
    if ($next) {
        $r = $next.Current.BoundingRectangle
        ClickAt $hwnd ([int]($r.X + $r.Width / 2)) ([int]($r.Y + $r.Height / 2))
        Write-Output "iter $i clicked Next (stall=$stall)"
    } else {
        Write-Output "iter $i no Next/Finish (stall=$stall)"
    }
    if ($stall -ge 2) {
        # Probably blocked on an EULA checkbox: click the observed position
        # (6.2% across, 80% down the window - adjust if your wizard differs).
        ClickAt $hwnd ([int]($rr.X + 0.062 * $rr.Width)) ([int]($rr.Y + 0.80 * $rr.Height))
        Write-Output "iter $i clicked CHECKBOX position"
        $stall = 0
    }
}
if (-not $done) { Write-Output "LOOP END without finish; proc alive=$(-not $proc.HasExited)" }