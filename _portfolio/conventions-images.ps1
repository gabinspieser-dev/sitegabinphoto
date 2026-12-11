<#
  Conventions — étape 1 : images.
  Lit conventions.json et crée les tailles WebP de chaque photo à partir des originaux (jamais modifiés) :
  640, 1024, 1600 px de large (+ 2400 pour les paysages), comme les séries de concerts.
  Fichiers : assets/portfolio/conventions/<convention>/<convention>-<catégorie>-NN-<largeur>.webp
  Manifeste : _portfolio/images-conventions.json (séparé de images.json : les séries de concerts ne changent pas).
  Il garde aussi les couleurs de chaque photo (bords, moyenne, dominante) : le fond et les accents de la page en viennent.
  Relancer après avoir ajouté, déplacé ou retiré des photos : seules les images nouvelles ou déplacées sont refaites,
  et les anciens fichiers qui ne servent plus sont supprimés (dans le dossier des conventions seulement).

  Lancer :
    powershell -NoProfile -ExecutionPolicy Bypass -File _portfolio\conventions-images.ps1
#>
param(
  [string]$Site = (Split-Path $PSScriptRoot -Parent),
  [string]$Cwebp = 'C:\Users\gabin.spieser\Documents\Maintenance\outils\libwebp\libwebp-1.6.0-windows-x64\bin\cwebp.exe'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
. (Join-Path $PSScriptRoot 'conventions-commun.ps1')
$CV = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'conventions.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
if (-not (Test-Path $Cwebp)) { throw "cwebp introuvable : $Cwebp" }

$manifestPath = Join-Path $PSScriptRoot 'images-conventions.json'
$old = @{}; $manifestDate = [datetime]::MinValue
if (Test-Path $manifestPath) {
  ([IO.File]::ReadAllText($manifestPath, [Text.Encoding]::UTF8) | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $old[$_.Name] = $_.Value }
  $manifestDate = (Get-Item $manifestPath).LastWriteTime
}
$manifest = [ordered]@{}
$done = 0; $made = 0; $removed = 0; $nbCouleurs = 0
foreach ($conv in $CV.conventions) {
  $racine = Join-Path $CV.source $conv.dossier
  $dir = Join-Path $Site "assets\portfolio\conventions\$($conv.slug)"
  New-Item -ItemType Directory -Force $dir | Out-Null
  $utiles = @{}
  $rangees = Get-CvRangees $CV $conv
  foreach ($r in $rangees) {
    $id = $r.p.id
    $folder = Join-Path $racine ((Split-Path ($id -replace '/', '\') -Parent))
    $leaf = Split-Path ($id -replace '/', '\') -Leaf
    $src = Get-ChildItem -LiteralPath $folder -File | Where-Object { $_.BaseName -eq $leaf -and $_.Extension -match '^\.(jpe?g)$' } | Select-Object -First 1
    if (-not $src) { throw "Original introuvable : $racine\$($id -replace '/', '\')" }
    $img = [System.Drawing.Image]::FromFile($src.FullName)
    $W = $img.Width; $H = $img.Height
    $o = 1; try { $o = [BitConverter]::ToUInt16($img.GetPropertyItem(0x0112).Value, 0) } catch {}
    $img.Dispose()
    if ($o -ne 1) { Write-Warning "$id : photo marquée « tournée » dans ses données (orientation $o). Enregistrez-la droite avant de l'ajouter." }
    $base = '{0}-{1}-{2:00}' -f $conv.slug, $r.cle, $r.n
    $baseRel = "assets/portfolio/conventions/$($conv.slug)/$base"
    $key = "$($conv.slug)/$id"
    $cands = @(640, 1024, 1600); if ($W -gt $H * 1.05) { $cands += 2400 }
    $widthsList = @($cands | Where-Object { $_ -le $W })
    if ($W -lt 1600 -and ($widthsList -notcontains $W)) { $widthsList += $W }
    # Une photo qui change de place change de nom : on refait ses fichiers (un ancien fichier du même nom peut contenir une autre photo)
    $moved = (-not $old.ContainsKey($key)) -or ($old[$key].base -ne $baseRel) -or ($old[$key].source -ne $id)
    foreach ($wd in $widthsList) {
      $out = Join-Path $dir "$base-$wd.webp"
      $utiles[(Split-Path $out -Leaf)] = $true
      if (-not $moved -and (Test-Path $out) -and (Get-Item $out).LastWriteTime -gt $src.LastWriteTime) { continue }
      $q = if ($wd -ge 1600) { 78 } else { 80 }
      & $Cwebp -quiet -q $q -m 5 -mt -metadata none -resize $wd 0 $src.FullName -o $out
      if ($LASTEXITCODE -ne 0) { throw "cwebp a échoué : $out" }
      $made++
    }
    # Couleurs de la photo (fond de page et accents) : recalculées seulement pour une photo nouvelle ou retouchée
    $ancien = if ($old.ContainsKey($key)) { $old[$key] } else { $null }
    $coul = if ($ancien -and $ancien.couleurs -and $ancien.source -eq $id -and $manifestDate -gt $src.LastWriteTime) { $ancien.couleurs } else { $nbCouleurs++; Get-CvCouleurs $src.FullName }
    $manifest[$key] = [ordered]@{ slug = $conv.slug; cle = $r.cle; n = $r.n; base = $baseRel; widths = @($widthsList | Sort-Object); w = $W; h = $H; source = $id; couleurs = $coul }
    $done++
    if ($done % 10 -eq 0) { Write-Host "$done photos" }
  }
  # Fichiers devenus inutiles (photo retirée ou déplacée) : seulement des .webp générés, dans ce dossier
  foreach ($f in Get-ChildItem -LiteralPath $dir -File -Filter *.webp) {
    if (-not $utiles.ContainsKey($f.Name)) { Remove-Item -LiteralPath $f.FullName; $removed++ }
  }
}
[IO.File]::WriteAllText($manifestPath, ($manifest | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding($false)))
"Terminé : $done photos, $made fichiers WebP créés, $removed anciens fichiers supprimés, $nbCouleurs photos analysées (couleurs). Manifeste : $manifestPath"
$sz = (Get-ChildItem (Join-Path $Site 'assets\portfolio\conventions') -Recurse -File | Measure-Object Length -Sum)
"Dossier assets/portfolio/conventions : {0} fichiers, {1:N1} Mo" -f $sz.Count, ($sz.Sum / 1MB)
