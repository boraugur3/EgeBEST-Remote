$ErrorActionPreference='Stop'
$source=Join-Path $PSScriptRoot '../src/platform/windows/egebest_transaction.ps1'
$tokens=$null;$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile((Resolve-Path $source),[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors | Out-String)}
foreach($name in @('Full','Under','NoLinks','CopyTree')){
 $definition=$ast.Find({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name},$true)
 if(!$definition){throw "Missing helper: $name"}
 . ([scriptblock]::Create($definition.Extent.Text))
}
$testRoot=Join-Path ([IO.Path]::GetTempPath()) ('egebest-rollback-test-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot | Out-Null
try {
 $installed=Join-Path $testRoot 'installed';$backup=Join-Path $testRoot 'backup'
 New-Item -ItemType Directory -Path $installed,$backup | Out-Null
 Set-Content -LiteralPath (Join-Path $installed 'app.exe') -Value 'known-good'
 New-Item -ItemType Directory -Path (Join-Path $installed 'data') | Out-Null
 Set-Content -LiteralPath (Join-Path $installed 'data/settings.txt') -Value 'keep-settings'
 CopyTree $installed $backup
 Set-Content -LiteralPath (Join-Path $installed 'app.exe') -Value 'broken-new-version'
 Set-Content -LiteralPath (Join-Path $installed 'data/settings.txt') -Value 'broken-settings'
 CopyTree $backup $installed
 if((Get-Content -LiteralPath (Join-Path $installed 'app.exe')).Trim() -ne 'known-good'){throw 'Restore failed'}
 if((Get-Content -LiteralPath (Join-Path $installed 'data/settings.txt')).Trim() -ne 'keep-settings'){throw 'Nested backup failed'}
 if(!(Under $installed $testRoot) -or (Under ($testRoot+'-outside') $testRoot)){throw 'Path boundary failed'}
 Write-Output 'PASS: transaction syntax, backup/restore, nested files and path boundaries. Installer/UAC/power-loss acceptance remains separate.'
} finally {
 $absolute=[IO.Path]::GetFullPath($testRoot)
 if(!(Under $absolute ([IO.Path]::GetTempPath())) -or [IO.Path]::GetFileName($absolute) -notlike 'egebest-rollback-test-*'){throw 'Unsafe cleanup'}
 Remove-Item -LiteralPath $absolute -Recurse -Force
}
