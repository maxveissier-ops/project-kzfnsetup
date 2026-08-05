# decode_setup_zip.ps1
# Télécharge les fichiers setup_kzfn.nsi et create_kzfn.ps1 depuis le repo et crée setup_kzfn.zip
param(
  [string]$Out = "setup_kzfn.zip",
  [string]$RepoOwner = "maxveissier-ops",
  [string]$RepoName = "project-kzfnsetup",
  [string]$Branch = "main"
)

$files = @("setup_kzfn.nsi", "create_kzfn.ps1")
$work = Join-Path -Path $env:TEMP -ChildPath ("kzfn_setup_" + (Get-Random))
New-Item -ItemType Directory -Path $work -Force | Out-Null

Write-Host "Téléchargement des fichiers dans $work ..."

foreach ($f in $files) {
  $url = "https://raw.githubusercontent.com/$RepoOwner/$RepoName/$Branch/$f"
  $outPath = Join-Path $work $f
  try {
    Write-Host "Téléchargement $f depuis $url"
    Invoke-WebRequest -Uri $url -OutFile $outPath -UseBasicParsing -ErrorAction Stop
  } catch {
    Write-Error "Erreur lors du téléchargement de $f : $_"
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
    exit 1
  }
}

# Crée le zip
$dest = Join-Path (Get-Location) $Out
if (Test-Path $dest) { Remove-Item $dest -Force }

try {
  Compress-Archive -Path (Join-Path $work "*") -DestinationPath $dest -Force
  Write-Host "Archive créée : $dest"
} catch {
  Write-Error "Erreur lors de la création de l'archive : $_"
  Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
  exit 1
}

# Nettoyage
Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
Write-Host "Fini."
