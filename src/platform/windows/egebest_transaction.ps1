param([Parameter(Mandatory=$true)][string]$ConfigFile)
$ErrorActionPreference = 'Stop'
$cfg = Get-Content -LiteralPath $ConfigFile -Raw | ConvertFrom-Json
function Full([string]$value) { [IO.Path]::GetFullPath($value).TrimEnd('\') }
function Under([string]$child,[string]$parent) { (Full $child).StartsWith((Full $parent)+'\',[StringComparison]::OrdinalIgnoreCase) }
function NoLinks([string]$root) {
  $item=Get-Item -LiteralPath $root -Force
  if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked update path refused'}
  if($item.PSIsContainer){foreach($child in Get-ChildItem -LiteralPath $root -Force){NoLinks $child.FullName}}
}
function CopyTree([string]$source,[string]$target) {
  NoLinks $source
  NoLinks $target
  foreach($item in Get-ChildItem -LiteralPath $source -Force){Copy-Item -LiteralPath $item.FullName -Destination $target -Recurse -Force}
}
$install=Full $cfg.install
$backup=Full $cfg.backup
$exe=Full $cfg.exe
$package=Full $cfg.package
if(!(Under $install $env:ProgramFiles) -and !(${env:ProgramFiles(x86)} -and (Under $install ${env:ProgramFiles(x86)}))){throw 'Install root must be under Program Files'}
if(!(Under $exe $install) -or !(Under $backup (Join-Path $env:SystemRoot 'Temp')) -or [IO.Path]::GetFileName($backup) -notmatch '^rustdesk-install-[a-f0-9]{32}\.rollback$'){throw 'Invalid transaction paths'}
foreach($path in @($install,$backup)){
  $cursor=Get-Item -LiteralPath $path -Force
  while($cursor){if($cursor.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked parent refused'};$cursor=$cursor.Parent}
}
NoLinks $install; NoLinks $backup; NoLinks $package
if((Get-ChildItem -LiteralPath $backup -Force).Count -ne 0){throw 'Backup must be empty'}
if((Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash -ne $cfg.sha256){throw 'Package changed'}
$runner=Join-Path $backup 'update.exe'
Copy-Item -LiteralPath $package -Destination $runner
$package=$runner
$signature=Get-AuthenticodeSignature -LiteralPath $package
if($signature.Status -ne 'Valid' -or $cfg.publishers -notcontains $signature.SignerCertificate.Thumbprint){throw 'Publisher rejected'}
$preflight=Start-Process -FilePath $package -ArgumentList @('--egebest-health-check',[string]$cfg.sequence,[string]$cfg.role) -WindowStyle Hidden -PassThru
if(!$preflight.WaitForExit(30000) -or $preflight.ExitCode -ne 0){throw 'Package role/build check failed'}
$journal=Join-Path $backup 'transaction.json'
$files=Join-Path $backup 'files'
New-Item -ItemType Directory -Path $files | Out-Null
CopyTree $install $files
$cfg | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $journal -Encoding UTF8
$service=Get-Service -Name $cfg.app -ErrorAction SilentlyContinue
$wasRunning=$service -and $service.Status -eq 'Running'
$registry='Registry::'+$cfg.registry
$previousRegistry=Get-ItemProperty -LiteralPath $registry
try {
  $process=Start-Process -FilePath $package -ArgumentList '--egebest-update' -WindowStyle Hidden -PassThru
  if(!$process.WaitForExit(180000)){throw 'Updater timeout; recovery files retained'}
  if($process.ExitCode -ne 0){throw 'Installer reported failure'}
  $check=Start-Process -FilePath $exe -ArgumentList @('--egebest-health-check',[string]$cfg.sequence,[string]$cfg.role) -WindowStyle Hidden -PassThru
  if(!$check.WaitForExit(30000)){throw 'Health check timeout'}
  if($check.ExitCode -ne 0){throw 'New build health check failed'}
  if($wasRunning){Start-Service -Name $cfg.app; (Get-Service -Name $cfg.app).WaitForStatus('Running',[TimeSpan]::FromSeconds(30))}
  # Only this generated, resolved transaction directory is removed.
  Remove-Item -LiteralPath $backup -Recurse -Force
  exit 0
} catch {
  $failure=$_.Exception.Message
  # Never restore while an installer is still mutating files.
  if($process -and !$process.HasExited){$failure | Set-Content -LiteralPath (Join-Path $backup 'failure.txt');exit 2}
  try {
    if($service){Stop-Service -Name $cfg.app -Force -ErrorAction SilentlyContinue}
    foreach($running in Get-Process -ErrorAction SilentlyContinue){
      try { if($running.Path -and (Under $running.Path $install)){Stop-Process -Id $running.Id -Force -ErrorAction Stop} } catch { }
    }
    CopyTree $files $install
    foreach($name in @('DisplayVersion','Version','BuildDate','VersionMajor','VersionMinor','VersionBuild','EstimatedSize')){
      if($null -ne $previousRegistry.$name){Set-ItemProperty -LiteralPath $registry -Name $name -Value $previousRegistry.$name}
    }
    if($wasRunning){Start-Service -Name $cfg.app}
    $failure | Set-Content -LiteralPath (Join-Path $backup 'rolled-back.txt')
  } catch { $_.Exception.Message | Set-Content -LiteralPath (Join-Path $backup 'recovery-required.txt') }
  exit 1
}
