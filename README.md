# Deploy applications with PSADT and JSON

**One reusable template: keep the scripts unchanged and update only the JSON and installer files.**

The engine uses PSAppDeployToolkit to run the steps defined in `app.json`: installation, prerequisites, application closure, configuration and uninstallation. It runs on Windows with PowerShell 5.1. PSADT is included in the ZIP.

The `Template` folder holds the readable source of the JSON engine (everything except the PSADT toolkit itself). The ZIP is the complete package, ready to use.

## Prepare an application

Extract the ZIP to a short path, such as `C:\Packages`. Copy the complete template folder for each new application and retain the toolkit’s folder structure.

Place the installers in `Files`, then edit `app.json`. The `examples` folder contains MSI, EXE and multi-step workflow profiles.

Here is a minimal 7-Zip example:

```json
{
  "schemaVersion": 2,
  "app": {
    "name": "7-Zip",
    "publisher": "Igor Pavlov",
    "version": "25.01",
    "architecture": "x64",
    "context": "system"
  },
  "deployMode": "Silent",
  "closeProcesses": [],
  "install": [
    { "type": "msi", "file": "7zip.msi", "arguments": "/qn /norestart" }
  ],
  "uninstall": [
    { "type": "msi", "file": "7zip.msi", "arguments": "/qn /norestart" }
  ],
  "detection": [
    { "type": "file", "path": "%ProgramFiles%\\7-Zip\\7z.exe", "minVersion": "25.01" }
  ]
}
```

This profile expects `Files\7zip.msi`. Set the version to match your installer. Windows paths use double backslashes (`\\`) inside JSON strings.

## Choose deployment behavior

`deployMode` controls the **PSADT interface**. `Silent` hides dialogs; `Interactive` allows dialogs when a user session is available. Change this setting in JSON without changing the launch command.

The installer’s arguments control **its own interface**. Use `/qn /norestart` for an MSI, or the vendor’s documented silent switches for an EXE. Running PSADT silently does not automatically make an EXE installer silent.

To close applications, set a list such as `"closeProcesses": ["chrome", "notepad++"]`, without `.exe`. An empty list closes nothing. In Silent mode, listed processes may be closed without user confirmation.

## Add deployment steps

The `install`, `uninstall` and optional `repair` lists run in their declared order. Installation can combine multiple MSI/EXE files, MST transforms and MSP patches.

Use `prerequisites` for local dependency installers and their `detect` rules. An already detected dependency is skipped. If detection fails after installing a prerequisite, the application deployment stops.

The `beforeInstall` and `afterInstall` lists can create or modify files, set registry values and manage services. Equivalent lists are available for Uninstall and Repair. An optional `when` condition determines whether a step runs.

## Validate and run

Open PowerShell in the application folder:

```powershell
# Validate JSON without deploying anything.
.\Invoke-AppDeployToolkit.ps1 -ValidateOnly

# Verify required files and display the plan without executing it.
.\Invoke-AppDeployToolkit.ps1 -DeploymentType Install -Preview

# Perform an actual installation or uninstallation.
.\Invoke-AppDeployToolkit.exe -DeploymentType Install
.\Invoke-AppDeployToolkit.exe -DeploymentType Uninstall
```

The `system` context requires elevation. The `user` context uses the account launching the process; it does not automatically switch to another user. PSADT manages logging. A failure stops subsequent steps without automatically undoing earlier successful steps.

## Use the package in Intune

Generate detection from the JSON:

```powershell
.\Export-IntuneDetection.ps1
```

This creates a standalone `Intune-Detection.ps1` for Intune’s custom detection setting. After changing detection rules, export to a new file; the exporter protects existing output:

```powershell
.\Export-IntuneDetection.ps1 -OutputPath .\Intune-Detection-v2.ps1
```

Package the complete application folder with Microsoft’s Win32 Content Prep Tool, then upload the `.intunewin` file to Intune. Use the installation and uninstallation commands shown above. Match Intune’s installation behavior to the JSON’s System/User context and select 64-bit detection execution for x64 file and registry rules.

The wrapper does not download installers or publish to Intune. Use approved files and validate application behavior in your test group. The `publisher` field is display metadata; it does not verify the installer’s signing certificate.

