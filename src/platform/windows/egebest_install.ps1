param([Parameter(Mandatory=$true)][string]$PlanFile,[ValidateSet('Prepare','Verify')][string]$Phase)
$ErrorActionPreference='Stop'
function Full([string]$path) { [IO.Path]::GetFullPath($path).TrimEnd('\') }
function Under([string]$path,[string]$root) { (Full $path).StartsWith((Full $root)+'\',[StringComparison]::OrdinalIgnoreCase) }
function NoLinks([string]$path) {
  if(!(Test-Path -LiteralPath $path)){return}
  $item=Get-Item -LiteralPath $path -Force
  $ancestor=$item
  while($ancestor){if($ancestor.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked cleanup path refused'};$ancestor=$ancestor.Parent}
  if($item.PSIsContainer){foreach($child in Get-ChildItem -LiteralPath $path -Force){NoLinks $child.FullName}}
}
function RemoveOwned([string]$path,[string[]]$allowed) {
  $resolved=Full $path
  if($allowed -notcontains $resolved){throw 'Cleanup target is outside the approved application paths'}
  NoLinks $resolved
  if(Test-Path -LiteralPath $resolved){Remove-Item -LiteralPath $resolved -Recurse -Force}
}
function PrunePayload([string]$root,[string[]]$keep) {
  NoLinks $root
  foreach($file in Get-ChildItem -LiteralPath $root -File -Recurse -Force){
    if(!(Under $file.FullName $root)){throw 'Payload path escaped install folder'}
    $relative=$file.FullName.Substring((Full $root).Length+1).Replace('\','/')
    if($keep -notcontains $relative){Remove-Item -LiteralPath $file.FullName -Force}
  }
  Get-ChildItem -LiteralPath $root -Directory -Recurse -Force | Sort-Object {$_.FullName.Length} -Descending | ForEach-Object {
    if(!(Get-ChildItem -LiteralPath $_.FullName -Force)){Remove-Item -LiteralPath $_.FullName -Force}
  }
}
$cfg=Get-Content -LiteralPath $PlanFile -Raw | ConvertFrom-Json
$programFiles=[Environment]::GetFolderPath('ProgramFiles')
$windows=[Environment]::GetFolderPath('Windows')
$customerNames=@('EgebestRemote','EgebestRemoteTest')
$operatorNames=@('EgebestTechnician','EgebestTechnicianTest')
if(($customerNames+$operatorNames) -notcontains $cfg.app){throw 'Unexpected EgeBEST application'}
$install=Full (Join-Path $programFiles $cfg.app)
if((Full $cfg.install) -ne $install -or (Full $cfg.exe) -ne (Join-Path $install ($cfg.app+'.exe'))){throw 'Nonstandard install location refused'}
if(Under $cfg.source $install){throw 'Run the downloaded full installer, not the installed application'}
$files=@($cfg.files)
foreach($file in $files){
  if(!$file -or $file -match '(^/|\\|:|(^|/)\.\.?(/|$))' -or !(Under (Join-Path $install $file) $install)){throw 'Invalid package file path'}
}
foreach($required in @(($cfg.app+'.exe'),'librustdesk.dll','data/app.so','egebest-payload.json')){if($files -notcontains $required){throw 'Incomplete full package'}}
NoLinks $install
if($Phase -eq 'Prepare') {
  if(!$cfg.reset){exit 0}
  if($customerNames -notcontains $cfg.app){throw 'Fresh customer reset cannot remove technician installations'}
  $sid=[string]$cfg.userSid
  if($sid -notmatch '^S-1-[0-9-]+$'){throw 'Invalid installer user identity'}
  $profile=(Get-ItemProperty -LiteralPath ('Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\'+$sid)).ProfileImagePath
  if(!$profile -or $profile.Contains('%') -or ![IO.Path]::IsPathRooted($profile)){throw 'Cannot resolve the current user profile safely'}
  $roots=@()
  foreach($app in $customerNames){
    $roots+=Full (Join-Path $programFiles $app)
    foreach($base in @((Join-Path $profile 'AppData\Roaming'),(Join-Path $windows 'System32\config\systemprofile\AppData\Roaming'),(Join-Path $windows 'ServiceProfiles\LocalService\AppData\Roaming'))){$roots+=Full (Join-Path $base $app)}
    $cache=Full (Join-Path (Join-Path $profile 'AppData\Local') $app.ToLowerInvariant())
    if(!(Under $cfg.source $cache)){$roots+=$cache}
  }
  # Validate every target before the first service stop or deletion.
  foreach($root in $roots){NoLinks $root;if(Under $cfg.source $root){throw 'Installer source is inside an old application folder'}}
  foreach($app in $customerNames){
    $registry='Registry::HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Uninstall\'+$app
    if(Test-Path -LiteralPath $registry){
      $location=(Get-ItemProperty -LiteralPath $registry).InstallLocation
      if($location -and (Full $location) -ne (Full (Join-Path $programFiles $app))){throw 'Nonstandard legacy install location refused'}
    }
    $service=Get-CimInstance Win32_Service -Filter ('Name='''+$app+'''')
    if($service){
      $expected=[regex]::Escape((Join-Path (Join-Path $programFiles $app) ($app+'.exe')))
      if($service.PathName -notmatch ('^"?'+$expected+'"?\s+--service\s*$')){throw 'Service points outside the expected application'}
    }
  }
  foreach($app in $customerNames){
    $service=Get-Service -Name $app -ErrorAction SilentlyContinue
    if($service){if($service.Status -ne 'Stopped'){Stop-Service -Name $app -Force};$service.Dispose(); & (Join-Path $windows 'System32\sc.exe') delete $app | Out-Null;if($LASTEXITCODE -ne 0){throw 'Could not remove old customer service'}}
  }
  foreach($process in Get-Process){
    if($process.Path -and ($roots | Where-Object {Under $process.Path $_})){Stop-Process -Id $process.Id -Force}
  }
  foreach($root in $roots){RemoveOwned $root $roots}
  foreach($app in $customerNames){
    foreach($key in @(('Registry::HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Uninstall\'+$app),('Registry::HKEY_CLASSES_ROOT\'+$app.ToLowerInvariant()),('Registry::HKEY_CLASSES_ROOT\.'+$app.ToLowerInvariant()))){if(Test-Path -LiteralPath $key){Remove-Item -LiteralPath $key -Recurse -Force}}
    foreach($base in @([Environment]::GetFolderPath('CommonDesktopDirectory'),[Environment]::GetFolderPath('DesktopDirectory'),[Environment]::GetFolderPath('CommonStartup'))){
      foreach($name in @(($app+'.lnk'),($app+' Tray.lnk'))){$shortcut=Full (Join-Path $base $name);RemoveOwned $shortcut @($shortcut)}
    }
    $menu=Full (Join-Path ([Environment]::GetFolderPath('CommonPrograms')) $app);RemoveOwned $menu @($menu)
  }
  exit 0
}
$check=Start-Process -FilePath $cfg.exe -ArgumentList @('--egebest-health-check',[string]$cfg.sequence,[string]$cfg.role) -WindowStyle Hidden -PassThru
if(!$check.WaitForExit(30000) -or $check.ExitCode -ne 0){throw 'Installed executable health check failed'}
$service=Get-Service -Name $cfg.app -ErrorAction Stop
$service.WaitForStatus('Running',[TimeSpan]::FromSeconds(30))
PrunePayload $install ($files+@('Uninstall '+$cfg.app+'.lnk'))
'EgeBEST install verified: current payload only; service running.'
