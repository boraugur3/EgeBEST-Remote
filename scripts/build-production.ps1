param(
 [ValidateSet('customer','operator')][string]$Role='customer',
 [ValidateRange(18,9999)][int]$BuildSequence=18,
 [string]$ToolsRoot=$env:EGEBEST_BUILD_TOOLS,
 [switch]$SkipCargo,
 [switch]$Portable
)
$ErrorActionPreference='Stop'
if(!$ToolsRoot -or !(Test-Path -LiteralPath (Join-Path $ToolsRoot 'flutter/bin/flutter.bat'))){throw 'Provide the existing build tools directory with -ToolsRoot'}
$root=Split-Path $PSScriptRoot -Parent
$public=Get-Content (Join-Path $root 'config/production-public.json') -Raw | ConvertFrom-Json
$env:EGEBEST_BUILD_TOOLS=[IO.Path]::GetFullPath($ToolsRoot)
$env:EGEBEST_TEST_BUILD='0'
$env:EGEBEST_PORTABLE=if($Portable){'1'}else{'0'}
if($Portable -and $Role -ne 'customer'){throw 'Portable build is customer-only'}
$env:EGEBEST_CLEAN_INSTALL='0'
$env:EGEBEST_BUILD_SEQUENCE=[string]$BuildSequence
$env:EGEBEST_ADMISSION_URL='https://u.egebest.com:963/admission/v1'
$env:EGEBEST_CONTROL_URL='https://u.egebest.com:963/control/api/device/'
$env:EGEBEST_RELEASE_URL=if($Role -eq 'operator'){'https://u.egebest.com:963/releases/operator/stable.json'}else{'https://u.egebest.com:963/releases/stable.json'}
if($Portable){$env:EGEBEST_RELEASE_URL='https://u.egebest.com:963/releases/portable/stable.json'}
$env:EGEBEST_ADMISSION_PUBLIC_KEY=$public.admissionPublicKey
$env:EGEBEST_RELEASE_PUBLIC_KEY=$public.releasePublicKey
$env:EGEBEST_AUTO_UPDATE='1'
$python=(Get-Command python -ErrorAction Stop).Source
$extra=@('--egebest-admission')
if($Role -eq 'operator'){$extra+='--operator'}
if($SkipCargo){$extra+='--skip-cargo'}
Push-Location $root
try{
 & $python -X utf8 scripts/build-egebest.py @extra
 if($LASTEXITCODE -ne 0){throw 'Client build failed; MSI was not produced'}
 if($Portable){return}
 & $python -X utf8 scripts/build-production-msi.py --role $Role --version "1.5.$BuildSequence" --output-name "production-msi-$Role$BuildSequence"
 if($LASTEXITCODE -ne 0){throw 'MSI build failed'}
}finally{Pop-Location}
