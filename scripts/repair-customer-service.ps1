param([switch]$InspectOnly)
$ErrorActionPreference='Stop'
$app='EgebestRemoteTest'
$folder=Join-Path $env:ProgramFiles $app
$exe=Join-Path $folder ($app+'.exe')
$report=Join-Path ([Environment]::GetFolderPath('Desktop')) 'EgeBEST-Onarim.txt'
function Note([string]$message) { $message | Tee-Object -FilePath $report -Append }
'EgeBEST customer test service repair - build 10' | Set-Content -LiteralPath $report -Encoding UTF8
try {
  $expected=@{
    'EgebestRemoteTest.exe'='CA73B771F9B00B6D5C9A48E942B3C57FE5FA3FDCEDCB916169D7F123D7741031'
    'librustdesk.dll'='3709DA6A7125ADA396ADBDB95D1F7B8E7F2A08298678FFC5C3AE3A759F8AD67E'
    'data\app.so'='FF1C320FB1FBFF055D8B9CDBD4DF12FA57D5BFB8ABE09D53BE172FC82F053734'
  }
  foreach($name in $expected.Keys) {
    if((Get-FileHash -LiteralPath (Join-Path $folder $name) -Algorithm SHA256).Hash -ne $expected[$name]) {throw ('Unexpected application file: '+$name)}
  }
  Note 'Application files match the verified customer test build.'
  $service=Get-Service -Name $app -ErrorAction SilentlyContinue
  Note ('Service before: '+$(if($service){[string]$service.Status}else{'Missing'}))
  if($InspectOnly) {Note 'Inspection only; no service changes.';exit 0}
  if(!$service -or $service.Status -ne 'Running') {
    Note 'Starting the application service installer. Answer the Windows administrator prompt.'
    $process=Start-Process -FilePath $exe -ArgumentList '--install-service' -PassThru
    if(!$process.WaitForExit(180000)){throw 'Installer still running; do not start another repair. Send this report.'}
    $deadline=(Get-Date).AddSeconds(30)
    do {
      $service=Get-Service -Name $app -ErrorAction SilentlyContinue
      if($service -and $service.Status -eq 'Running'){break}
      Start-Sleep -Seconds 1
    } while((Get-Date) -lt $deadline)
  }
  if(!$service -or $service.Status -ne 'Running'){throw 'Customer service did not start. Send EgeBEST-Onarim.txt; do not change Windows security settings.'}
  Note 'Service after: Running'
  Start-Process -FilePath $exe
  Note 'Customer window opened. Verify that the ID and temporary password appear.'
} catch {
  Note ('FAILED: '+$_.Exception.Message)
  $log=Join-Path $env:APPDATA ($app+'\log\install-service\'+$app+'_rCURRENT.log')
  if(Test-Path -LiteralPath $log) {
    Get-Content -LiteralPath $log -Tail 60 | Select-String -Pattern 'Failed|Installer handoff|exit code|cancel' | Select-Object -Last 8 | ForEach-Object {Note $_.Line}
  }
  exit 1
}
