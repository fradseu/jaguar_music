<#
.SYNOPSIS
  Gera o APK assinado no PC e publica a Release no GitHub, sem usar o GitHub Actions.

.EXAMPLE
  .\scripts\release.ps1 -Versao 1.0.2
  .\scripts\release.ps1 -Versao 1.0.3 -Notas "Correções na playlist"

.NOTES
  Requisitos (uma vez só):
  - Flutter 3.44.2 e Android SDK instalados (Android Studio)
  - android\key.properties apontando para o seu .jks (veja o README)
  - GitHub CLI: winget install GitHub.cli ; depois: gh auth login
#>
param(
  [Parameter(Mandatory = $true)][string]$Versao,
  [string]$Notas = ""
)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)

if ($Versao -notmatch '^\d+\.\d+\.\d+$') { throw "Use o formato 1.2.3" }
if (-not (Test-Path "android\key.properties")) {
  throw "Falta android\key.properties (assinatura fixa). Veja o README."
}

# versionCode sempre crescente: data/hora UTC (yyMMddHH), mesmo esquema do Actions
$build = [int]((Get-Date).ToUniversalTime().ToString("yyMMddHH"))
$tag = "v$Versao"
$apk = "jaguar_music-$tag.apk"

Write-Host "==> Testes" -ForegroundColor Cyan
flutter pub get
flutter analyze --no-fatal-infos
flutter test

Write-Host "==> Build $tag (build $build)" -ForegroundColor Cyan
flutter build apk --release --build-name=$Versao --build-number=$build
Copy-Item "build\app\outputs\flutter-apk\app-release.apk" $apk -Force

Write-Host "==> Publicando Release $tag" -ForegroundColor Cyan
git tag $tag
git push origin $tag
if ($Notas) {
  gh release create $tag $apk --title $tag --notes $Notas
} else {
  gh release create $tag $apk --title $tag --generate-notes
}

$url = "https://github.com/fradseu/jaguar_music/releases/download/$tag/$apk"
Write-Host "`nPronto! Link direto do APK:`n$url" -ForegroundColor Green
