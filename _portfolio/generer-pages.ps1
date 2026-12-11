<#
  Portfolio — étape 2 : pages.
  Lit donnees.json (artistes, ordre, textes) et images.json (fichiers créés par generer-images.ps1),
  puis écrit : series/index.html (page d'entrée des séries), series/<série>/index.html (une page par artiste
  à partir de 4 photos), series/instantanes/index.html, et les images de partage (assets/seo).
  Aucune règle de style ni aucun script dans le HTML : compatible avec la politique de sécurité du site.

  Lancer (après generer-images.ps1) :
    powershell -NoProfile -ExecutionPolicy Bypass -File _portfolio\generer-pages.ps1
#>
param([string]$Site = (Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$utf8 = New-Object Text.UTF8Encoding($false)
$D = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'donnees.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$I = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'images.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$MODELE = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'modele.html'), [Text.Encoding]::UTF8)
$BASE = $D.site
$PERSON = "$BASE/a-propos.html#gabin"; $BUSINESS = "$BASE/contact.html#photographe"
$LICENSE = "$BASE/mentions-legales.html#propriete"

function Enc([string]$txt) { [Net.WebUtility]::HtmlEncode($txt) }
# Lettres accentuées (10/12/2026) : en Bebas Neue, tout en capitales, l'accent monte à 0,87 em au-dessus de la ligne de base ;
# un grand titre qui en contient reçoit un interligne plus grand (classes « --accent »), pour que l'accent ne touche pas la ligne du dessus.
function AvecAccent([string]$txt) { $txt -match '[À-ÖØ-öø-ÿ]' }
function ShortHash([string]$rel) { (Get-FileHash (Join-Path $Site $rel) -Algorithm SHA256).Hash.Substring(0, 12).ToLower() }
function Img($id) { $x = $I.$id; if (-not $x) { throw "Image absente du manifeste : $id" }; $x }
function RatioCode($x) {
  $r = $x.w / $x.h
  $codes = [ordered]@{ '57' = 0.714; '45' = 0.8; '23' = 0.667; '54' = 1.25; '75' = 1.4; '32' = 1.5; '169' = 1.778; '21' = 2.0 }
  ($codes.GetEnumerator() | Sort-Object { [math]::Abs($_.Value - $r) } | Select-Object -First 1).Key
}
function IsLandscape($x) { $x.w -gt $x.h * 1.05 }
function Src($x, [int]$target, [string]$P) {
  $ws = @($x.widths | ForEach-Object { [int]$_ })
  $pick = ($ws | Where-Object { $_ -le $target } | Sort-Object -Descending | Select-Object -First 1)
  if (-not $pick) { $pick = ($ws | Sort-Object | Select-Object -First 1) }
  "$P$($x.base)-$pick.webp"
}
function Largest($x) { "$($x.base)-$(@($x.widths | ForEach-Object { [int]$_ }) | Sort-Object -Descending | Select-Object -First 1).webp" }
function LargestW($x) { @($x.widths | ForEach-Object { [int]$_ }) | Sort-Object -Descending | Select-Object -First 1 }
function ImgTag($id, [string]$alt, [string]$sizes, [string]$P, [bool]$eager = $false, [string]$cls = '') { ImgTagX (Img $id) $alt $sizes $P $eager $cls }
# Même balise à partir d'une entrée de manifeste (utilisé aussi par les conventions, qui ont leur propre manifeste)
function ImgTagX($x, [string]$alt, [string]$sizes, [string]$P, [bool]$eager = $false, [string]$cls = '') {
  $srcset = (@($x.widths | ForEach-Object { [int]$_ }) | Sort-Object | ForEach-Object { "$P$($x.base)-$_.webp ${_}w" }) -join ', '
  $load = if ($eager) { 'loading="eager" fetchpriority="high"' } else { 'loading="lazy"' }
  $tone = if ($x.tone) { " data-tone=""$($x.tone)""" } else { '' }
  $c = if ($cls) { " class=""$cls""" } else { '' }
  "<img$c src=""$(Src $x 1024 $P)"" srcset=""$srcset"" sizes=""$sizes"" width=""$($x.w)"" height=""$($x.h)"" alt=""$(Enc $alt)"" $load decoding=""async""$tone>"
}
$LABELS = @{ site = 'Site officiel'; instagram = 'Instagram'; facebook = 'Facebook'; tiktok = 'TikTok'; youtube = 'YouTube'; spotify = 'Spotify'; apple = 'Apple Music'; deezer = 'Deezer'; soundcloud = 'SoundCloud' }
$SCHEMA_TYPE = @{ 'feu-chatterton' = 'MusicGroup'; 'electro-symphony' = 'PerformingGroup' }
function ContextLine($a) {
  $c = $a.contexte; if (-not $c) { return '' }
  (@($c.evenement, $c.lieu, $c.date) | Where-Object { $_ -and ($_ -ne $c.evenement -or $c.evenement -ne $a.nom) }) -join ' · '
}

# --- Image de partage 1200 x 630 (recadrage centré, un peu au-dessus du milieu pour garder les visages) ---
function Make-Share($id, [string]$name) { $x = Img $id; Make-ShareFrom (Join-Path (Join-Path $D.source $x.dossier) $x.source) $name }
# Même recadrage à partir du chemin complet de l'original (utilisé aussi par les conventions)
function Make-ShareFrom([string]$src, [string]$name) {
  $out = Join-Path $Site "assets\seo\$name"
  if ((Test-Path $out) -and (Get-Item $out).LastWriteTime -gt (Get-Item $src).LastWriteTime) { return "assets/seo/$name" }
  $img = [System.Drawing.Image]::FromFile($src)
  $tw = 1200; $th = 630; $k = [math]::Max($tw / $img.Width, $th / $img.Height)
  $sw = $tw / $k; $sh = $th / $k
  $sx = ($img.Width - $sw) / 2; $sy = [math]::Max(0, [math]::Min($img.Height - $sh, ($img.Height - $sh) * 0.3))
  $bmp = New-Object System.Drawing.Bitmap $tw, $th
  $g = [System.Drawing.Graphics]::FromImage($bmp); $g.InterpolationMode = 'HighQualityBicubic'
  $g.DrawImage($img, (New-Object System.Drawing.Rectangle 0, 0, $tw, $th), [single]$sx, [single]$sy, [single]$sw, [single]$sh, [System.Drawing.GraphicsUnit]::Pixel)
  $enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
  $ep = New-Object System.Drawing.Imaging.EncoderParameters 1; $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality, [long]82)
  $bmp.Save($out, $enc, $ep); $g.Dispose(); $bmp.Dispose(); $img.Dispose()
  "assets/seo/$name"
}

# --- Bloc SEO de la page (canonique, partage, données structurées) ---
function Seo($url, $title, $desc, $shareRel, $shareAlt, $graph) {
  $ld = [ordered]@{ '@context' = 'https://schema.org'; '@graph' = $graph } | ConvertTo-Json -Depth 12
  @"
<link rel="canonical" href="$url">
<meta name="robots" content="index,follow,max-image-preview:large">
<meta property="og:type" content="website"><meta property="og:site_name" content="Gabin Spieser"><meta property="og:locale" content="fr_FR">
<meta property="og:title" content="$(Enc $title)"><meta property="og:description" content="$(Enc $desc)"><meta property="og:url" content="$url">
<meta property="og:image" content="$BASE/$shareRel"><meta property="og:image:type" content="image/jpeg"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630"><meta property="og:image:alt" content="$(Enc $shareAlt)">
<meta name="twitter:card" content="summary_large_image"><meta name="twitter:title" content="$(Enc $title)"><meta name="twitter:description" content="$(Enc $desc)"><meta name="twitter:image" content="$BASE/$shareRel"><meta name="twitter:image:alt" content="$(Enc $shareAlt)">
<script type="application/ld+json">
$ld
</script>
"@
}
function Common-Graph() {
  @(
    [ordered]@{ '@type' = 'WebSite'; '@id' = "$BASE/#site"; url = "$BASE/"; name = 'Gabin Spieser'; inLanguage = 'fr'; publisher = @{ '@id' = $BUSINESS } },
    [ordered]@{ '@type' = 'Person'; '@id' = $PERSON; name = 'Gabin Spieser'; url = "$BASE/a-propos.html"; jobTitle = "Photographe de concerts et d’artistes"; sameAs = @('https://www.instagram.com/spieraw/', 'https://www.facebook.com/spieraw/', 'https://www.behance.net/gabinspieserphoto') }
  )
}
function ImageNode($id, $pageUrl, $num, $name, $caption, $alt, $place) {
  $x = Img $id
  $n = [ordered]@{ '@type' = @('ImageObject', 'Photograph'); '@id' = "$pageUrl#photo-$('{0:00}' -f $num)"; contentUrl = "$BASE/$(Largest $x)"; thumbnailUrl = "$BASE/$($x.base)-640.webp"
    name = $name; caption = $caption; description = $alt; width = (LargestW $x); height = [int][math]::Round((LargestW $x) * $x.h / $x.w)
    creator = @{ '@id' = $PERSON }; creditText = 'Gabin Spieser'; copyrightNotice = '© Gabin Spieser. Tous droits réservés.'; license = $LICENSE; acquireLicensePage = $LICENSE }
  if ($place) { $n.contentLocation = [ordered]@{ '@type' = 'Place'; name = $place } }
  $n
}

# --- Assemblage d'une page à partir du modèle ---
function Page([string]$P, [string]$title, [string]$desc, [string]$body, [string]$seo, [string]$main, [string]$css, [string]$js) {
  $h = $MODELE.Replace('{{TITLE}}', (Enc $title)).Replace('{{DESCRIPTION}}', (Enc $desc)).Replace('{{BODY}}', $body)
  $h = $h.Replace('{{SEO}}', $seo).Replace('{{CSS}}', $css).Replace('{{JS}}', $js)
  $h = $h.Replace('{{V_AMB_CSS}}', (ShortHash 'assets\css\ambiance.css')).Replace('{{V_AMB_JS}}', (ShortHash 'ambiance.js'))
  $h = $h.Replace('{{MAIN}}', $main)
  $h.Replace('{{P}}', $P)
}
$JS_SERIE = { param($P) "<script src=""${P}series.js?v=$(ShortHash 'series.js')"" defer></script>" }

function Links-List($liens) {
  if (-not $liens -or @($liens).Count -eq 0) { return '' }
  $items = ($liens | ForEach-Object { "<li><a href=""$(Enc $_.url)"" target=""_blank"" rel=""noopener noreferrer"">$($LABELS[$_.type]) <span aria-hidden=""true"">Ouvrir →</span><span class=""caption-sr-only""> (nouvel onglet)</span></a></li>" }) -join ''
  "<ul class=""serie-liens"">$items</ul>"
}

# --- Ordre de la page Séries : du plus récent au plus ancien (09/12/2026, dates-series.json) ---
# Les séries datées passent devant, de la plus récente à la plus ancienne ; les autres gardent leur ordre, après.
# Les entractes restent après le même nombre de couvertures ; « @conventions » (le hors-série) prend sa place à sa date.
$DATES = $null
$fDates = Join-Path $PSScriptRoot 'dates-series.json'
if (Test-Path $fDates) {
  $DATES = [IO.File]::ReadAllText($fDates, [Text.Encoding]::UTF8) | ConvertFrom-Json
  $orig = @($D.ordre_index)
  $cov = @($orig | Where-Object { $_ -notlike '@respiration:*' -and $_ -notlike '@fermeture:*' -and $_ -ne '@conventions' })
  $resp = New-Object System.Collections.Generic.List[object]; $n = 0
  foreach ($e in $orig) { if ($e -like '@respiration:*') { $resp.Add(@($n, $e)) } elseif ($e -notlike '@fermeture:*' -and $e -ne '@conventions') { $n++ } }
  $DateDe = { param($tok) $sl = if ($tok -eq '@ina') { 'ina-forsman' } elseif ($tok -eq '@conventions') { 'conventions' } else { $tok }; $x = $DATES.$sl; if ($x -and $x.tri) { [string]$x.tri } else { '' } }
  $k = 0
  $tri = @($cov | ForEach-Object { [pscustomobject]@{ t = $_; d = (& $DateDe $_); i = $k++ } } |
      Sort-Object -Property @{ Expression = { if ($_.d) { 0 } else { 1 } } }, @{ Expression = { $_.d }; Descending = $true }, @{ Expression = { $_.i } })
  $neuf = New-Object System.Collections.Generic.List[string]; $n = 0
  $dConv = & $DateDe '@conventions'; $convPlace = -not $dConv
  foreach ($c in $tri) {
    if (-not $convPlace -and (-not $c.d -or $c.d -lt $dConv)) { $neuf.Add('@conventions'); $convPlace = $true }
    $neuf.Add($c.t); $n++
    foreach ($r in $resp) { if ($r[0] -eq $n) { $neuf.Add($r[1]) } }
  }
  if (-not $convPlace) { $neuf.Add('@conventions') }
  foreach ($e in $orig) { if ($e -like '@fermeture:*') { $neuf.Add($e) } }
  $D.ordre_index = $neuf.ToArray()
}
# --- Ordre des séries (pour « Série suivante ») ---
$seriesOrder = @($D.ordre_index | Where-Object { $_ -notlike '@*' -or $_ -eq '@ina' } | ForEach-Object { if ($_ -eq '@ina') { 'ina-forsman' } else { $_ } })
$bySlug = @{}; foreach ($a in $D.artistes) { $bySlug[$a.slug] = $a }
function CoverId($a) { if ($a.slug -eq 'instantanes') { return 'GAB09552-2' }; (PhotoIds $a)[0] }

# Toutes les séries sont construites en scènes (scenes.ps1, depuis le 25/11/2026)
. (Join-Path $PSScriptRoot 'scenes.ps1')
# Univers Conventions (conventions.ps1, 09/12/2026) : chargé dès ici, car les cartes « Les autres séries » de chaque série
# mènent aussi aux conventions, et la page Séries (kiosque) affiche leur bandeau.
. (Join-Path $PSScriptRoot 'conventions.ps1')

# ======================= Pages des séries =======================
$written = New-Object System.Collections.Generic.List[string]
foreach ($a in $D.artistes) {
  if (-not $a.scenes) { throw "La série $($a.slug) n'a pas de scènes dans donnees.json (l'ancien format en chapitres a été retiré le 10/12/2026)." }
  Build-ScenePage $a
}

# ======================= Instantanés : le carnet de fosse (instantanes.ps1) =======================
$S = $D.instantanes
$nb = 0; foreach ($ia in $S.artistes) { $nb += @($ia.ordre).Count }
. (Join-Path $PSScriptRoot 'instantanes.ps1')
Build-InstantanesPage $S

# ======================= Page d'entrée des séries : le kiosque (kiosque.ps1) =======================
. (Join-Path $PSScriptRoot 'kiosque.ps1')
Build-Kiosque
Build-Conventions
"Pages écrites :"; $written | ForEach-Object { "  $_" }
# Finitions typographiques (10/12/2026) : noms composés insécables, ponctuation française, espaces avant <br> (finitions.ps1)
& (Join-Path $PSScriptRoot 'finitions.ps1') -Site $Site
