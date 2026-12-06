param([Parameter(Mandatory)][string]$Bundle,[Parameter(Mandatory)][string]$Version)
$ErrorActionPreference='Stop'
$native=Get-ChildItem -LiteralPath $Bundle -Filter 'Egebest*.exe'
if($native.Count -ne 1){throw 'Expected one EgeBEST native executable'}
foreach($file in @($native.FullName,(Join-Path $Bundle 'librustdesk.dll'))){
  $info=(Get-Item -LiteralPath $file).VersionInfo
  if($info.ProductName -notlike 'EgeBEST*' -or $info.ProductVersion -ne $Version -or $info.FileVersion -ne $Version){
    throw "Signing metadata mismatch: $([IO.Path]::GetFileName($file)); product=$($info.ProductName), version=$($info.ProductVersion)"
  }
}
Write-Output "EgeBEST owned payload metadata verified: $Version"
