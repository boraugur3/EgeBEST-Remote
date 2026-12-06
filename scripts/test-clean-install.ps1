param([string]$ScriptRoot=$PSScriptRoot)
$ErrorActionPreference='Stop'
$source=Join-Path $ScriptRoot '../src/platform/windows/egebest_install.ps1'
$tokens=$null;$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile($source,[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors | Out-String)}
# Load only pure file helpers; never execute the installer against this computer.
foreach($function in $ast.FindAll({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst]},$false)){. ([scriptblock]::Create($function.Extent.Text))}
$fixture=Join-Path ([IO.Path]::GetTempPath()) ('egebest-clean-test-'+[guid]::NewGuid().ToString('N'))
$null=New-Item -ItemType Directory -Path $fixture
try {
  $install=Join-Path $fixture 'install';$outside=Join-Path $fixture 'neighbor'
  $null=New-Item -ItemType Directory -Path $install,$outside,(Join-Path $install 'old')
  Set-Content -LiteralPath (Join-Path $install 'new.dll') 'current'
  Set-Content -LiteralPath (Join-Path $install 'old/stale.dll') 'obsolete'
  Set-Content -LiteralPath (Join-Path $outside 'customer.txt') 'preserve'
  PrunePayload $install @('new.dll')
  if(!(Test-Path -LiteralPath (Join-Path $install 'new.dll')) -or (Test-Path -LiteralPath (Join-Path $install 'old'))){throw 'Payload cleanup failed'}
  $rejected=$false
  try {RemoveOwned $outside @((Full $install))} catch {$rejected=$true}
  if(!$rejected -or !(Test-Path -LiteralPath (Join-Path $outside 'customer.txt'))){throw 'Neighbor protection failed'}
  $link=Join-Path $install 'linked'
  $null=New-Item -ItemType Junction -Path $link -Target $outside
  $rejected=$false
  try {PrunePayload $install @('new.dll')} catch {$rejected=$true}
  if(!$rejected){throw 'Junction protection failed'}
  [IO.Directory]::Delete($link)
  RemoveOwned $install @((Full $install))
  if((Test-Path -LiteralPath $install) -or !(Test-Path -LiteralPath (Join-Path $outside 'customer.txt'))){throw 'Owned cleanup failed'}
  'PASS: obsolete payload removal, neighbor preservation, junction refusal.'
} finally {
  if((Full $fixture).StartsWith((Full ([IO.Path]::GetTempPath()))+'\egebest-clean-test-',[StringComparison]::OrdinalIgnoreCase)){
    $link=Join-Path $fixture 'install/linked'
    if(Test-Path -LiteralPath $link){[IO.Directory]::Delete($link)}
    Remove-Item -LiteralPath $fixture -Recurse -Force
  }
}
