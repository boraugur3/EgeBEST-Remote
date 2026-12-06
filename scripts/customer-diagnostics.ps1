$ErrorActionPreference = 'Continue'
'EgeBEST customer diagnostics (read only)'
Get-Date -Format o
'SERVICES'
Get-CimInstance Win32_Service -Filter 'Name=''EgebestRemoteTest'' OR Name=''EgebestRemote''' | Select-Object Name,State,StartMode,PathName | Format-List
Get-CimInstance Win32_Service -Filter 'Name=''EgebestDestek''' | Select-Object Name,State,StartMode,PathName | Format-List
'PROCESSES (no arguments or passwords)'
$processes = Get-CimInstance Win32_Process | Where-Object {$_.Name -match '^EgebestRemote(Test)?\.exe$'}
$processes | Select-Object Name,ProcessId,ParentProcessId,ExecutablePath | Format-List
'PROCESS ROLES (only known flags, no complete command lines)'
$processes | Select-Object ProcessId,@{Name='Role';Expression={if($_.CommandLine -match '--service\b'){'service'}elseif($_.CommandLine -match '--server\b'){'server'}elseif($_.CommandLine -match '--tray\b'){'tray'}else{'UI/other'}}} | Format-Table
'SERVICE STOP FLAG ONLY (configuration contents are not included)'
$profiles=@($env:APPDATA,(Join-Path $env:WINDIR 'System32\config\systemprofile\AppData\Roaming'),(Join-Path $env:WINDIR 'ServiceProfiles\LocalService\AppData\Roaming'))
foreach($profile in $profiles){
  $configFolder=Join-Path $profile 'EgebestRemoteTest\config'
  if(Test-Path -LiteralPath $configFolder){
    foreach($file in Get-ChildItem -LiteralPath $configFolder -Filter '*.toml' -File){
      $flag=Get-Content -LiteralPath $file.FullName | Select-String -Pattern '^\s*stop-service\s*='
      if($flag){[pscustomobject]@{File=$file.Name;Profile=$profile;StopServiceEnabled=[bool]($flag.Line -match '=\s*[\x22\x27]Y[\x22\x27]')} | Format-List}
    }
  }
}
'INSTALLED AND RUNNING FILE HASHES'
$folders = @((Join-Path $env:ProgramFiles 'EgebestRemoteTest'),(Join-Path $env:ProgramFiles 'EgebestRemote'))
$folders += @($processes | Where-Object {$_.ExecutablePath} | ForEach-Object {Split-Path -Parent $_.ExecutablePath})
foreach($folder in ($folders | Select-Object -Unique)) {
  foreach($name in @('EgebestRemoteTest.exe','EgebestRemote.exe','librustdesk.dll','data\app.so')) {
    $path = Join-Path $folder $name
    if(Test-Path -LiteralPath $path -PathType Leaf) {
      Get-Item -LiteralPath $path | Select-Object FullName,Length,LastWriteTime | Format-List
      Get-FileHash -LiteralPath $path -Algorithm SHA256 | Format-List
    }
  }
}
'TEST SERVER HTTPS HEALTH (TLS verification enabled)'
& curl.exe --fail --silent --show-error --max-time 15 'https://remote-test.egebest.com:963/healthz'
'SELECTED LOCAL IPC ERRORS ONLY'
foreach($app in @('EgebestRemoteTest','EgebestRemote')) {
  $folder = Join-Path $env:APPDATA ($app+'\log')
  if(Test-Path -LiteralPath $folder) {
    Get-ChildItem -LiteralPath $folder -Filter '*CURRENT.log' -File -Recurse | ForEach-Object {
      $matches = Get-Content -LiteralPath $_.FullName -Tail 200 | Select-String -Pattern 'ipc connection closed|Failed to start ipc|Rejected unauthorized connection on.*IPC|EgeBEST admission disconnected|Installer handoff failed'
      if($matches) { $_.FullName; $matches | Select-Object -Last 12 | ForEach-Object {$_.Line} }
    }
  }
}
'END - Only the service-stop boolean was collected from configuration; no credentials, private keys or support passwords.'
