<#
.SYNOPSIS
    List and restore Windows Defender false positives on audio installers.

.DESCRIPTION
    Large offline audio-software libraries (keygen-era installers, cracked
    VSTs, repacks) frequently trip Defender. This script lists the matching
    detections, shows known threats, and reports whether Restore-MpThreat
    is available so quarantined files can be put back instead of re-downloaded.

.PARAMETER Pattern
    Regex matched against detection resources. Default targets keygen/appdoze
    style detections.

.EXAMPLE
    .\Get-DefenderQuarantine.ps1
    .\Get-DefenderQuarantine.ps1 -Pattern 'Kontakt|u-he'
#>
[CmdletBinding()]
param(
    [string]$Pattern = 'Keygen|keygen|A-verifier|appdoze|AppDoze'
)

Write-Host "=== Defender detections matching: $Pattern ===" -ForegroundColor Cyan
Get-MpThreatDetection -ErrorAction SilentlyContinue |
    Where-Object { ($_.Resources -join ' ') -match $Pattern } |
    ForEach-Object {
        Write-Host ("{0} | ThreatID={1} | {2}" -f
            $_.InitialDetectionTime, $_.ThreatID, ($_.Resources -join ' | '))
    }

Write-Host '=== Known threats (Get-MpThreat) ===' -ForegroundColor Cyan
Get-MpThreat -ErrorAction SilentlyContinue | ForEach-Object {
    Write-Host ("ThreatID={0} Name={1} Sev={2}" -f $_.ThreatID, $_.ThreatName, $_.SeverityID)
}

Write-Host '=== Restore available ===' -ForegroundColor Cyan
Write-Host ("Restore-MpThreat: " + [bool](Get-Command Restore-MpThreat -ErrorAction SilentlyContinue))
Write-Host 'To put a file back: Restore-MpThreat -ThreatIDs <id>'