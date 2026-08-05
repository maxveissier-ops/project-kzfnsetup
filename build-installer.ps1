<#
  build-installer.ps1
  - Installe les dépendances (npm ci ou npm install)
  - Lance electron-builder pour créer l'installateur Windows (NSIS)
  - Recherche le .exe généré dans le dossier "dist" et l'exécute (optionnel)
  Usage:
    - ./build-installer.ps1            # build + run installer si trouvé
    - ./build-installer.ps1 -NoRun    # build seulement, ne lance pas l'installateur
#>

param(
  [switch]$NoRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Log($msg) { Write-Host "[kzfn-build] $msg" }

try {
  # Aller dans le dossier du script (la racine du projet si vous placez le script à la racine)
  if ($PSScriptRoot) { Set-Location $PSScriptRoot }

  Write-Log "Vérification de Node.js / npm..."
  if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    throw "Node.js n'est pas installé ou n'est pas dans le PATH. Installez Node.js (LTS) puis relancez le script."
  }
  if (-not (Get-Command npm -ErrorAction SilentlyContinue)) {
    throw "npm introuvable. Assurez-vous que Node.js et npm sont correctement installés."
  }

  # Installer dépendances
  if (Test-Path package-lock.json) {
    Write-Log "package-lock.json trouvé : npm ci (installation propre)..."
    npm ci
  } else {
    Write-Log "package-lock.json non trouvé : npm install..."
    npm install
  }

  # Construire l'installateur (NSIS)
  Write-Log "Lancement de electron-builder pour Windows (NSIS)..."
  # Utilise npx pour s'assurer d'utiliser la version locale si présente
  npx electron-builder --win --x64

  # Chercher l'installateur dans dist/
  $distDir = Join-Path (Get-Location) "dist"
  Write-Log "Recherche du fichier .exe dans '$distDir'..."
  if (-not (Test-Path $distDir)) {
    Write-Log "Dossier 'dist' introuvable. La build a peut-être échoué ou a sorti un autre répertoire."
    exit 1
  }

  $installer = Get-ChildItem -Path $distDir -Filter "*Setup*.exe" -Recurse -ErrorAction SilentlyContinue |
               Sort-Object LastWriteTime -Descending | Select-Object -First 1

  if (-not $installer) {
    # fallback: chercher tout .exe généré par electron-builder
    $installer = Get-ChildItem -Path $distDir -Filter "*.exe" -Recurse -ErrorAction SilentlyContinue |
                 Sort-Object LastWriteTime -Descending | Select-Object -First 1
  }

  if (-not $installer) {
    Write-Log "Aucun installateur .exe trouvé dans 'dist'. Regardez les logs de electron-builder pour comprendre l'erreur."
    exit 1
  }

  Write-Log "Installateur trouvé : $($installer.FullName)"

  if ($NoRun) {
    Write-Log "Option -NoRun fournie : build terminée, ne lance pas l'installateur."
    exit 0
  }

  Write-Log "Lancement de l'installateur..."
  # Démarrer le setup (ne pas bloquer, mais attendre la fin peut être utile)
  Start-Process -FilePath $installer.FullName -Wait

  Write-Log "Installateur terminé (ou fermé)."
  exit 0
}
catch {
  Write-Host ""
  Write-Host "ERREUR : $($_.Exception.Message)" -ForegroundColor Red
  Write-Host ""
  Write-Host "Détails complets :"
  Write-Host $_.ToString()
  exit 1
}
