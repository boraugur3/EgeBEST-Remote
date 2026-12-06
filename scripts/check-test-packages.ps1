param([int]$BuildSequence=10)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$results=@()
foreach($entry in @(@('EgeBEST-Test-Destek.exe','customer','operator'),@('EgeBEST-Test-Teknisyen.exe','operator','customer'))){
  $file=Join-Path $root $entry[0]
  foreach($case in @(@($BuildSequence,$entry[1],0),@($BuildSequence,$entry[2],1),@(($BuildSequence+1),$entry[1],1))){
    $process=Start-Process -FilePath $file -ArgumentList @('--egebest-health-check',[string]$case[0],[string]$case[1]) -WindowStyle Hidden -PassThru
    if(!$process.WaitForExit(45000)){throw "Health check timed out: $($entry[0])"}
    if($process.ExitCode -ne $case[2]){throw "Unexpected role/build check result: $($entry[0])"}
  }
  $results += [pscustomobject]@{
    file=$entry[0];role=$entry[1];buildSequence=$BuildSequence
    sha256=(Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    bytes=(Get-Item -LiteralPath $file).Length
    authenticode=[string](Get-AuthenticodeSignature -LiteralPath $file).Status
    roleBuildChecks='passed';desktopAcceptance='not tested'
  }
}
$results | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $root 'artifacts/test-package-checks.json') -Encoding UTF8
$results | Format-Table file,role,buildSequence,authenticode,roleBuildChecks
