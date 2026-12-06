param([ValidateSet('customer','operator')][string]$Role='customer',[int]$BuildSequence=20)
$ErrorActionPreference='Stop'
if($BuildSequence -lt 20 -or $BuildSequence -gt 65535){throw 'Invalid build sequence'}
$root=Split-Path $PSScriptRoot -Parent
$public=Get-Content (Join-Path $root 'config/production-public.json') -Raw | ConvertFrom-Json
$env:EGEBEST_BUILD_SEQUENCE=[string]$BuildSequence
$env:EGEBEST_PORTABLE=if($Role -eq 'customer'){'1'}else{'0'}
$env:EGEBEST_TEST_BUILD='0'
$env:EGEBEST_CLEAN_INSTALL='0'
$env:EGEBEST_ADMISSION_URL=$public.admissionUrl
$env:EGEBEST_ADMISSION_PUBLIC_KEY=$public.admissionPublicKey
$env:EGEBEST_CONTROL_URL=$public.controlUrl
$env:EGEBEST_RELEASE_PUBLIC_KEY=$public.releasePublicKey
$env:EGEBEST_RELEASE_URL=if($Role -eq 'customer'){$public.customerReleaseUrl}else{$public.operatorReleaseUrl}
$env:EGEBEST_AUTO_UPDATE='1'
$extra=@('--egebest-admission')
if($Role -eq 'operator'){$extra+='--operator'}
Push-Location $root
try{
 python -X utf8 scripts/build-egebest.py @extra
 if($LASTEXITCODE -ne 0){throw 'Candidate build failed'}
}finally{Pop-Location}
