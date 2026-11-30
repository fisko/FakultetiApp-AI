# deploy-app.ps1 — publikon aplikacionin .NET te Web App.
# Përdorimi:  .\scripts\deploy-app.ps1 -ResourceGroup rg-ai-emri -AppName app-ai-emri-xxxxx
# (emrat i merrni nga "terraform output")
#
# Pse nuk përdorim Compress-Archive? Në Windows PowerShell 5.1 ai i shkruan rrugët me "\" dhe Linux e prishë deploy-n.
# Këtu e ndërtojmë ZIP-in vetë, me "/" në rrugë.
param(
    [Parameter(Mandatory)] [string] $ResourceGroup,
    [Parameter(Mandatory)] [string] $AppName
)

$ErrorActionPreference = "Continue" # az shkruan paralajmërime te stderr; gabimet i kapim me $LASTEXITCODE
$rrenja = Split-Path $PSScriptRoot -Parent
$pub = Join-Path $env:TEMP "asistenti-pub"
$zip = Join-Path $env:TEMP "asistenti.zip"

if (Test-Path $pub) { Remove-Item $pub -Recurse -Force }
if (Test-Path $zip) { Remove-Item $zip -Force }

dotnet publish (Join-Path $rrenja "app") -c Release -o $pub
if ($LASTEXITCODE -ne 0) { throw "dotnet publish dështoi" }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$arkivi = [System.IO.Compression.ZipFile]::Open($zip, "Create")
try {
    Get-ChildItem $pub -Recurse -File | ForEach-Object {
        $rruga = $_.FullName.Substring($pub.Length + 1).Replace("\", "/")
        [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($arkivi, $_.FullName, $rruga)
    }
}
finally { $arkivi.Dispose() }

az webapp deploy -g $ResourceGroup -n $AppName --src-path $zip --type zip
if ($LASTEXITCODE -ne 0) { throw "az webapp deploy dështoi" }

Write-Host "U publikua: https://$AppName.azurewebsites.net" -ForegroundColor Green
