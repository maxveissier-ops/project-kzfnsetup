# build_setup_zip.ps1
# Crée setup_kzfn.zip contenant setup_kzfn.nsi et create_kzfn.ps1 à la racine du dépôt
param(
  [string]$Out = "setup_kzfn.zip"
)

$files = @("setup_kzfn.nsi", "create_kzfn.ps1")

$current = Get-Location
foreach ($f in $files) {
  if (!(Test-Path (Join-Path $current $f))) {
    Write-Error "Fichier manquant: $f — placez-vous à la racine du dépôt ou ajustez le chemin."
    exit 1
  }
}

if (Test-Path $Out) {
  Remove-Item $Out -Force
}

try {
  Compress-Archive -Path $files -DestinationPath $Out -Force
  Write-Host "Archive créée : $Out"
} catch {
  Write-Error "Erreur lors de la création de l'archive : $_"
  exit 1
}
