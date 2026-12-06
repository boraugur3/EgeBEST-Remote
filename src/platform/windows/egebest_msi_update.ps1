param([Parameter(Mandatory=$true)][string]$ConfigFile)
$ErrorActionPreference='Stop'
$cfg=Get-Content -LiteralPath $ConfigFile -Raw | ConvertFrom-Json
$expected=if($cfg.role -eq 'operator'){'5C092704-D910-5AAC-AF71-2ED7D2DD9D3F'}elseif($cfg.role -eq 'customer'){'5A93FAEC-3B6F-5E11-9E90-5DE13B909AA7'}else{throw 'Invalid role'}
if($cfg.upgradeCode -ne $expected){throw 'Wrong MSI family'}
$root=[IO.Path]::GetFullPath($cfg.install).TrimEnd('\')
$programRoot=[IO.Path]::GetFullPath($env:ProgramFiles).TrimEnd('\')+'\'
$exe=[IO.Path]::GetFullPath($cfg.exe)
if(!$root.StartsWith($programRoot,[StringComparison]::OrdinalIgnoreCase) -or !$exe.StartsWith($root+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Invalid installation path'}
foreach($path in @($root,$cfg.package,$ConfigFile)){
 $cursor=Get-Item -LiteralPath $path -Force
 while($cursor){if($cursor.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked update path refused'};$cursor=$cursor.Parent}
}
if((Get-FileHash -LiteralPath $cfg.package -Algorithm SHA256).Hash -ne $cfg.sha256){throw 'MSI hash mismatch'}
# Protected staging is owned by administrators/SYSTEM; do not install from a user-writable download directory.
$installer=New-Object -ComObject WindowsInstaller.Installer
$database=$installer.OpenDatabase([string]$cfg.package,0)
function Property([string]$name){
 $query='SELECT `Value` FROM `Property` WHERE `Property` = '+[char]39+$name+[char]39
 $view=$database.OpenView($query);$view.Execute();$row=$view.Fetch()
 if(!$row){throw 'Missing MSI property'}
 $value=$row.StringData(1);$view.Close();return $value
}
if((Property 'UpgradeCode').Trim('{}') -ne $expected -or (Property 'ProductVersion') -ne $cfg.version){throw 'MSI identity/version mismatch'}
$database=$null;$installer=$null
$log=[IO.Path]::ChangeExtension($ConfigFile,'msi.log')
$args='/i "'+$cfg.package+'" /qn /norestart REBOOT=ReallySuppress /L*v "'+$log+'"'
$process=Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\msiexec.exe') -ArgumentList $args -PassThru -WindowStyle Hidden
if(!$process.WaitForExit(600000)){throw 'MSI still running; no concurrent rollback attempted'}
if($process.ExitCode -notin @(0,3010)){throw ('MSI failed with code '+$process.ExitCode+'; see protected installer log')}
if((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ne $cfg.exeSha256){throw 'Installed executable hash mismatch'}
$health=Start-Process -FilePath $exe -ArgumentList @('--egebest-health-check',[string]$cfg.sequence,[string]$cfg.role) -WindowStyle Hidden -PassThru
if(!$health.WaitForExit(30000) -or $health.ExitCode -ne 0){throw 'Installed role/build health check failed'}
exit 0
