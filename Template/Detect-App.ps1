#requires -Version 5.1
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
try{
    . (Join-Path $PSScriptRoot 'JsonDeployment.ps1')
    $config=Read-JsonDeployment (Join-Path $PSScriptRoot 'app.json')
    $rules=Get-JsonValue $config 'detection' @()
    if(-not $rules.Count){exit 1}
    foreach($rule in $rules){if(-not (Test-JsonRule $rule (Get-JsonValue $config.app 'context' 'system'))){exit 1}}
    Write-Output ('Detected: '+$config.app.name+' '+$config.app.version);exit 0
}catch{exit 1}
