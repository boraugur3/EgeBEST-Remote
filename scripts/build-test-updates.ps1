param([ValidateSet('both','customer','operator')][string]$Role='both',[switch]$SkipCargo,[int]$BuildSequence=10,[switch]$CleanInstall)
$ErrorActionPreference='Stop'
$env:EGEBEST_TEST_BUILD='1'
$env:EGEBEST_BUILD_SEQUENCE=[string]$BuildSequence
$env:EGEBEST_CLEAN_INSTALL=if($CleanInstall){'1'}else{'0'}
$env:EGEBEST_ADMISSION_URL='https://remote-test.egebest.com:963/admission/v1'
$publicFolder=Join-Path $env:LOCALAPPDATA 'EgebestBuild/remote-test-secrets'
$env:EGEBEST_ADMISSION_PUBLIC_KEY=(Get-Content (Join-Path $publicFolder 'admission-public-key.txt') -Raw).Trim()
$env:EGEBEST_CONTROL_URL='https://remote-test.egebest.com:963/control/api/device/'
$env:EGEBEST_RELEASE_PUBLIC_KEY=(Get-Content (Join-Path $publicFolder 'release-public-key.txt') -Raw).Trim()
$env:EGEBEST_AUTO_UPDATE='1'
Remove-Item Env:EGEBEST_ADMISSION_ALLOW_LOCAL_HTTP -ErrorAction SilentlyContinue
Remove-Item Env:EGEBEST_OPERATOR -ErrorAction SilentlyContinue
$python=Join-Path $env:LOCALAPPDATA 'Programs/Python/Python312/python.exe'
Push-Location (Join-Path $PSScriptRoot '..')
try {
 [string[]]$extra=if($SkipCargo){'--skip-cargo'}else{@()}
 if($Role -in @('both','customer')){
 $env:EGEBEST_RELEASE_URL='https://remote-test.egebest.com:963/releases/stable.json'
 & $python scripts/build-egebest.py --egebest-admission @extra *> (Join-Path $env:TEMP 'egebest-customer-update-build.log')
 if($LASTEXITCODE){throw 'Customer build failed; see temporary build log'}
 Write-Output 'Customer test package built.'
 }
 if($Role -in @('both','operator')){
 $env:EGEBEST_RELEASE_URL='https://remote-test.egebest.com:963/releases/operator/stable.json'
 & $python scripts/build-egebest.py --operator --egebest-admission @extra *> (Join-Path $env:TEMP 'egebest-operator-update-build.log')
 if($LASTEXITCODE){throw 'Technician build failed; see temporary build log'}
 Write-Output 'Technician test package built.'
 }
} finally {Pop-Location}
