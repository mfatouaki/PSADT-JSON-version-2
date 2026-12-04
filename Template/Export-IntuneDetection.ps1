#requires -Version 5.1
[CmdletBinding()]
param([string]$OutputPath=(Join-Path $PSScriptRoot 'Intune-Detection.ps1'))
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'JsonDeployment.ps1')
$config=Read-JsonDeployment (Join-Path $PSScriptRoot 'app.json')
$rules=Get-JsonValue $config 'detection' @()
if(-not $rules.Count){throw 'Add at least one detection rule to app.json before exporting.'}
$data=[ordered]@{name=$config.app.name;context=(Get-JsonValue $config.app 'context' 'system');rules=$rules}|ConvertTo-Json -Depth 15
$scriptText="# Generated from app.json. Standalone Intune detection; no toolkit required.`r`n`$ErrorActionPreference='Stop'`r`n"
foreach($name in @('Get-JsonValue','Assert-JsonLocalPath','Expand-JsonLocalPath','Convert-JsonVersion','Test-JsonRule')){
    $scriptText+='function '+$name+' {'+"`r`n"+(Get-Command $name -CommandType Function).Definition+"`r`n}`r`n"
}
$scriptText+="`$DetectionJson=@'`r`n"+$data+"`r`n'@`r`n"
$scriptText+=@'
try {
    $detection=$DetectionJson|ConvertFrom-Json
    foreach($rule in $detection.rules){if(-not (Test-JsonRule $rule $detection.context)){exit 1}}
    Write-Output ('Detected: '+$detection.name);exit 0
}catch{exit 1}
'@
$tokens=$null;$errors=$null;$null=[Management.Automation.Language.Parser]::ParseInput($scriptText,[ref]$tokens,[ref]$errors)
if($errors.Count){throw 'Generated detection script failed syntax validation.'}
$output=[IO.Path]::GetFullPath($OutputPath)
if(Test-Path -LiteralPath $output){throw 'Detection output exists. Choose a new path to preserve it.'}
[IO.File]::WriteAllText($output,$scriptText,[Text.UTF8Encoding]::new($true))
Write-Output ('Intune detection exported: '+$output)
