# vst-library-automation

PowerShell tools for keeping a **large offline VST / audio-software library**
healthy on Windows: Native Instruments (Kontakt), u-he, Ableton and friends —
acquired from ISOs and installers, installed unattended, and kept working when
Windows Defender decides otherwise.

Built by a non-professional developer who runs a big music-production setup
and got tired of re-clicking the same wizards and re-downloading the same
quarantined files. Published under the MIT license.

## Why

An offline audio library has failure modes that no mainstream tool addresses:
half-extracted ISOs, missing `.nicnt` content, installers with undocumented
silent flags, and Defender eating keygen-era files weeks after install. These
scripts cover exactly that ground.

## Tools

| Script | What it does |
| --- | --- |
| `scripts/Check-NiContent.ps1` | Verifies extracted Native Instruments content: counts `.nicnt` registration files and reports the size of every top-level library directory. Catches half-extracted ISOs before the plugin complains. |
| `scripts/Find-InstallerFlags.ps1` | Greps a setup executable's strings for silent/repair/uninstall/install-dir flags, so click-through wizards become one-liners. |
| `scripts/Get-DefenderQuarantine.ps1` | Lists Defender detections matching a pattern (keygen/appdoze style), shows known threats, and reports whether `Restore-MpThreat` is available to put quarantined files back. |
| `scripts/Dump-WindowTree.ps1` | Dumps the UI-Automation control tree of any window so you can see what a dialog really contains before automating it. |
| `scripts/Invoke-InstallerWizard.ps1` | Drives InstallAware-style installers unattended: Next/Finish clicks, page-change detection by hashing the wizard title band, EULA-checkbox fallback when a page stalls. |

## Requirements

- Windows 10/11
- Windows PowerShell 5.1+ (no module installation required)

## Quick start

```powershell
# Did the Kontakt ISO extract completely?
.\scripts\Check-NiContent.ps1 -RootPath 'D:\extract\KontaktIso\data\OFFLINE'

# What silent flags hide inside this setup?
.\scripts\Find-InstallerFlags.ps1 -Path '.\Kontakt 8 Setup PC.exe'

# Did Defender eat my installer?
.\scripts\Get-DefenderQuarantine.ps1

# Install a big audio library while you make coffee
.\scripts\Invoke-InstallerWizard.ps1 -Exe '.\Kontakt 8 Setup PC.exe'
```

Every script supports `Get-Help <script>` for its parameters.

## Roadmap

- [ ] Refactor shared helpers (window finding, hashing, string scanning) into a module
- [ ] Parameter validation and stricter error handling
- [ ] Pester tests for the pure-logic parts
- [ ] Changelog and versioned releases
- [ ] Library inventory report (installed products, versions, content sizes)

## Status

Actively maintained by a single non-professional developer who uses these
scripts weekly. Issues and pull requests welcome — especially reports from
different installer generations and Windows builds.

## License

[MIT](LICENSE) © 2026 fonctionnellemachine