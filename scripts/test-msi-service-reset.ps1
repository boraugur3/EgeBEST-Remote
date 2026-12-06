param([Parameter(Mandatory=$true)][string]$Package,[Parameter(Mandatory=$true)][string]$Report)
$ErrorActionPreference='Stop'
$exe=Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'EgebestRemoteTest\EgebestRemoteTest.exe'
$service=Get-Service -Name EgebestRemoteTest -ErrorAction SilentlyContinue
if($service){Stop-Service -Name EgebestRemoteTest -Force}
foreach($process in Get-Process){if($process.Path -and $process.Path -eq $exe){Stop-Process -Id $process.Id -Force}}
$paths=@(
 (Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'EgebestRemoteTest\config\EgebestRemoteTest2.toml'),
 (Join-Path ([Environment]::GetFolderPath('Windows')) 'ServiceProfiles\LocalService\AppData\Roaming\EgebestRemoteTest\config\EgebestRemoteTest2.toml')
)
function Stopped([string]$path){
  if(!(Test-Path -LiteralPath $path)){return $false}
  return [bool]((Get-Content -LiteralPath $path -Raw) -match '(?m)^\s*stop-service\s*=\s*[\x22\x27]Y[\x22\x27]')
}
foreach($path in $paths){
  $null=New-Item -ItemType Directory -Path (Split-Path $path -Parent) -Force
  $content=if(Test-Path -LiteralPath $path){Get-Content -LiteralPath $path -Raw}else{'[options]'}
  if($content -match '(?m)^\s*stop-service\s*='){$content=[regex]::Replace($content,'(?m)^\s*stop-service\s*=.*$',"stop-service = 'Y'")}
  elseif($content -match '(?m)^\[options\]\s*$'){$content=[regex]::Replace($content,'(?m)^\[options\]\s*$',"[options]`r`nstop-service = 'Y'")}
  else{$content+="`r`n[options]`r`nstop-service = 'Y'`r`n"}
  [IO.File]::WriteAllText($path,$content,[Text.UTF8Encoding]::new($false))
  if(!(Stopped $path)){throw 'Test precondition not established'}
}
@{phase='seeded';userStop=$true;serviceStop=$true}|ConvertTo-Json|Set-Content -LiteralPath $Report
$log=$Report+'.msi.log'
$arguments='/i "'+$Package+'" /qb /norestart /L*v "'+$log+'"'
$installer=Start-Process -FilePath (Join-Path $env:WINDIR 'System32\msiexec.exe') -ArgumentList $arguments -PassThru -Wait
if($installer.ExitCode -notin @(0,3010)){throw ('MSI failed: '+$installer.ExitCode)}
$service=Get-Service -Name EgebestRemoteTest
$service.WaitForStatus('Running',[TimeSpan]::FromSeconds(30))
$userStop=Stopped $paths[0];$serviceStop=Stopped $paths[1]
@{phase='installed';exitCode=$installer.ExitCode;userStop=$userStop;serviceStop=$serviceStop;serviceStatus=[string]$service.Status}|ConvertTo-Json|Set-Content -LiteralPath $Report
# The user process refreshes its configuration from the service when opened.
# Record the intermediate user flag; UI-ready and the post-open user flag must
# be verified separately before accepting the package.
if($serviceStop){throw 'Service stop flag survived installation'}
