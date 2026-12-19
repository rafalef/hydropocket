# HydroPocket - pilote groupe Francis - mesures sur le telephone de reference.
# Usage : brancher le Galaxy A36 (debogage USB active), puis dans le dossier du projet :
#   powershell -ExecutionPolicy Bypass -File mesurer.ps1
$ErrorActionPreference = "Stop"
$pkg = "com.raphfabre.hydropocket_pilote"
$apk = "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"
if (-not (Test-Path $apk)) { Write-Host "APK introuvable : lance d'abord la compilation (voir LISEZMOI)."; exit 1 }

$modele = (adb shell getprop ro.product.model).Trim()
$android = (adb shell getprop ro.build.version.release).Trim()
$tailleApk = [math]::Round((Get-Item $apk).Length / 1MB, 2)
Write-Host "Telephone : $modele (Android $android) - APK : $tailleApk Mo"

adb install -r $apk | Out-Null

# 1. Demarrage a froid : mediane de 10 lancements
$temps = @()
for ($i = 1; $i -le 10; $i++) {
  adb shell am force-stop $pkg | Out-Null
  Start-Sleep -Milliseconds 1200
  $sortie = adb shell am start -W -n "$pkg/.MainActivity"
  $ligne = $sortie | Select-String "TotalTime"
  if ($ligne) { $temps += [int](($ligne.ToString() -split ":")[1].Trim()) }
  Write-Host "  lancement $i : $($temps[-1]) ms"
}
$tri = $temps | Sort-Object
$mediane = $tri[[int][math]::Floor($tri.Count / 2)]

# 2. Parcours automatise : l'utilisateur appuie sur Mesurer
adb logcat -c
Write-Host ""
Write-Host "Sur le telephone, appuie sur le bouton Mesurer et attends la fenetre de resultats (environ 30 s)."
$resultat = $null
$limite = (Get-Date).AddMinutes(4)
while (-not $resultat -and (Get-Date) -lt $limite) {
  Start-Sleep -Seconds 2
  $resultat = adb logcat -d | Select-String "HYDROPOCKET_MESURE" | Select-Object -Last 1
}
if (-not $resultat) { Write-Host "Aucun resultat recu."; exit 1 }
$json = ($resultat.ToString() -split "HYDROPOCKET_MESURE ")[1] | ConvertFrom-Json

# 3. Memoire juste apres le parcours (PSS total, en Mo)
$mem = adb shell dumpsys meminfo $pkg
$pss = "?"
foreach ($l in $mem) {
  if ($l -match "TOTAL PSS:\s+(\d+)") { $pss = [math]::Round([int]$Matches[1] / 1024, 1); break }
  if ($l -match "^\s*TOTAL\s+(\d+)") { $pss = [math]::Round([int]$Matches[1] / 1024, 1); break }
}

$date = Get-Date -Format "yyyy-MM-dd HH:mm"
$rapport = @"
# Mesures - pilote groupe Francis

$date - $modele, Android $android

| Indicateur | Mesure | Cible |
| --- | --- | --- |
| Taille de l'APK (arm64) | $tailleApk Mo | < 50 Mo |
| Demarrage a froid (mediane de 10) | $mediane ms | < 1500 ms |
| Images rendues pendant le parcours | $($json.images) en $([math]::Round($json.duree_ms / 1000)) s ($($json.images_par_s) /s) | - |
| Images en retard a 60 Hz | $($json.retard_60hz_pct) % | < 1 % |
| Images en retard a 120 Hz | $($json.retard_120hz_pct) % | mesure seule |
| Construction p90 | $($json.build_p90_ms) ms | < 8 ms |
| Rendu p90 / p99 | $($json.raster_p90_ms) / $($json.raster_p99_ms) ms | < 16,7 ms |
| Cache d'images | $($json.cache_images_mo) Mo | < 64 Mo |
| Memoire totale (PSS) | $pss Mo | < 200 Mo |
"@
$rapport | Out-File -Encoding utf8 "rapport_mesures.md"
Write-Host ""
Write-Host $rapport
Write-Host "Rapport enregistre dans rapport_mesures.md"
