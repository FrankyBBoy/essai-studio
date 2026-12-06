# Exporte l'Android App Bundle (AAB) de publication, signé avec la clé d'importation.
# Les secrets ne sont jamais dans le dépôt : Godot les lit dans des variables d'environnement.
#
# Utilisation (PowerShell, depuis la racine du projet) :
#   .\tools\export_release.ps1
# Le mot de passe est demandé, ou lu dans -PasswordFile s'il est donné.
# La publication normale passe par GitHub Actions (docs/publication-automatique.md).
# Pour un envoi fait à la main, augmenter version/code dans le preset « Android Release ».
param(
    [string]$Keystore = "$env:USERPROFILE\dev\templategame-signing\templategame-upload.keystore",
    [string]$Alias = "templategame-upload",
    [string]$PasswordFile = "",
    [string]$Godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe",
    [string]$Output = "build/templategame-release.aab"
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

if (-not (Test-Path $Keystore)) { throw "Keystore introuvable : $Keystore" }
if (-not (Test-Path (Join-Path $root "google-services.json"))) { throw "google-services.json manquant à la racine du projet" }

if ($PasswordFile) {
    $password = (Get-Content -Raw $PasswordFile).Trim()
} else {
    $secure = Read-Host -AsSecureString "Mot de passe du keystore"
    $password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
}

$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $Keystore
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $Alias
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $password
# Sans démon Gradle : sinon il garde la sortie ouverte et Godot ne rend jamais la main.
$previousGradleOpts = $env:GRADLE_OPTS
$env:GRADLE_OPTS = "$previousGradleOpts -Dorg.gradle.daemon=false".Trim()
try {
    New-Item -ItemType Directory -Force -Path (Join-Path $root "build") | Out-Null
    & $Godot --headless --path $root --export-release "Android Release" $Output
    if ($LASTEXITCODE -ne 0) { throw "Échec de l'export (code $LASTEXITCODE)" }
} finally {
    Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -ErrorAction SilentlyContinue
    $env:GRADLE_OPTS = $previousGradleOpts
    # Par sécurité, arrête un démon Gradle resté d'un export précédent.
    $gradlew = Join-Path $root "android\build\gradlew.bat"
    if (Test-Path $gradlew) { & $gradlew --stop | Out-Null }
}
Write-Host "AAB prêt : $(Join-Path $root $Output)"
