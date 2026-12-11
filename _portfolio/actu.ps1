<#
  Accueil (09/12/2026) : la section « L'actu » sous la grande photo, pour la dernière série parue.
  Aujourd'hui : Game'in Reims 2026, dans l'univers de la série (arcade + Japon, comme sa page), avec un bandeau
  en diagonale (la charte l'autorise pour une annonce d'événement, moins de 15 % de la surface).
  Les textes et les photos viennent de conventions.json et images-conventions.json : rien n'est inventé ici.
  Le bloc est écrit dans index.html entre <!-- BEGIN ACTU --> et <!-- END ACTU --> (ajoutés la première fois
  juste après la légende de la grande photo), et la feuille assets/css/actu.css est reliée dans <head>.
  Lancer : powershell -NoProfile -ExecutionPolicy Bypass -File _portfolio\actu.ps1   puis versions.ps1.
#>
param([string]$Site = (Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference = 'Stop'
$u8 = New-Object Text.UTF8Encoding($false)

# Ce qui est mis à l'affiche (à changer à la prochaine série)
$ACTU = @{ conv = 'game-in-reims-2026'; une = 'SCENE/GIR-9'; cartes = @('SCENE/GIR-34', 'SCENE/STARRYSKY/GIR-59') }

function Enc([string]$s) { [Net.WebUtility]::HtmlEncode($s) }
$CJ = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'conventions.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$IJ = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'images-conventions.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$conv = @($CJ.conventions | Where-Object { $_.slug -eq $ACTU.conv })[0]
if (-not $conv) { throw "Convention introuvable : $($ACTU.conv)" }
$photo = @{}; foreach ($p in $conv.photos) { $photo[$p.id] = $p }
function Img([string]$id, [string]$sizes, [string]$cls, [bool]$alt) {
  $im = $IJ."$($conv.slug)/$id"; if (-not $im) { throw "Photo non publiée : $id" }
  $ws = @($im.widths | ForEach-Object { [int]$_ } | Sort-Object)
  $src = ($ws | ForEach-Object { "./$($im.base)-$_.webp $($_)w" }) -join ', '
  $m = [int]($ws | Where-Object { $_ -ge 1024 } | Select-Object -First 1); if (-not $m) { $m = $ws[-1] }
  $a = if ($alt) { Enc $photo[$id].alt } else { '' }
  "<img class=""$cls"" src=""./$($im.base)-$m.webp"" srcset=""$src"" sizes=""$sizes"" width=""$($im.w)"" height=""$($im.h)"" alt=""$a"" loading=""lazy"" decoding=""async"">"
}

$nb = 0; foreach ($p in $conv.photos) { if ($IJ."$($conv.slug)/$($p.id)") { $nb++ } }
$jours = @($conv.jours | ForEach-Object { [datetime]::ParseExact($_, 'yyyy-MM-dd', $null) })
$fr = [Globalization.CultureInfo]'fr-FR'
$dates = if ($jours.Count -ge 2 -and $jours[0].Month -eq $jours[-1].Month) { "$($jours[0].Day) et $($jours[-1].Day) $($jours[-1].ToString('MMMM yyyy', $fr))" } else { ($jours | ForEach-Object { $_.ToString('d MMMM yyyy', $fr) }) -join ' · ' }
$titre = "$($conv.nom) <span>$($conv.edition)</span>"
$href = "./series/conventions/$($conv.slug)/"
$bandeTxt = "<span>Nouvelle série</span><span class=""actu-etoile"">★</span><span>$(Enc $conv.nom) $($conv.edition)</span><span class=""actu-etoile"">★</span>"
$bande = ($bandeTxt * 6)

$bloc = @"
<!-- BEGIN ACTU (généré par _portfolio/actu.ps1 : ne pas modifier à la main) -->
<section class="home-actu" aria-labelledby="actu-titre"><p class="actu-bande" aria-hidden="true"><span class="actu-bande-int">$bande</span></p><div class="actu-grille"><div class="actu-texte"><p class="actu-kicker"><span class="actu-neuf">Nouveau</span><span>L’actu · Hors-série Conventions</span></p><p class="actu-ja" lang="ja" aria-hidden="true">コンベンション</p><h2 class="actu-titre" id="actu-titre">$titre</h2><p class="actu-accroche">$(Enc $conv.accroche)</p><ul class="actu-stats"><li><b>$nb</b> photos</li><li><b>$($jours.Count)</b> jours</li><li><b>$($conv.numero_edition)<sup>e</sup></b> édition</li></ul><p class="actu-infos">$dates · $(Enc $conv.lieu), $(Enc $conv.ville)</p><div class="actu-actions"><a class="actu-cta" href="$href"><span class="actu-cta-icone" aria-hidden="true"></span>Voir la série <span class="actu-cta-fleche" aria-hidden="true">-&gt;</span></a><a class="actu-lien" href="./series/conventions/">Toutes les conventions</a></div></div><a class="actu-photos" href="$href" tabindex="-1" aria-hidden="true"><span class="actu-cadre actu-cadre--une">$(Img $ACTU.une '(max-width: 900px) 92vw, 52vw' 'actu-img' $false)<span class="actu-coins"></span></span><span class="actu-cadre actu-cadre--carte actu-cadre--a">$(Img $ACTU.cartes[0] '(max-width: 900px) 34vw, 15vw' 'actu-img' $false)<span class="actu-carte-leg">$(Enc $photo[$ACTU.cartes[0]].legende)</span></span><span class="actu-cadre actu-cadre--carte actu-cadre--b">$(Img $ACTU.cartes[1] '(max-width: 900px) 34vw, 15vw' 'actu-img' $false)<span class="actu-carte-leg">$(Enc $photo[$ACTU.cartes[1]].legende)</span></span></a></div></section>
<!-- END ACTU -->
"@

$f = Join-Path $Site 'index.html'
$h = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
$m = [regex]::Match($h, '(?s)<!-- BEGIN ACTU.*?<!-- END ACTU -->\r?\n?')
if ($m.Success) { $h = $h.Substring(0, $m.Index) + $bloc + $h.Substring($m.Index + $m.Length) }
else {
  $c = [regex]::Matches($h, '(?s)<div class="live-hero-caption">.*?</div>\r?\n?')
  if ($c.Count -ne 1) { throw "Légende de la grande photo : $($c.Count) trouvée(s)" }
  $fin = $c[0].Index + $c[0].Length
  $h = $h.Substring(0, $fin) + $bloc + $h.Substring($fin)
}
if ($h -notmatch 'assets/css/actu\.css') {
  $l = [regex]::Match($h, '<link rel="stylesheet" href="\./assets/css/ambiance\.css\?v=[0-9a-f]+">')
  if (-not $l.Success) { throw 'Lien vers ambiance.css introuvable' }
  $h = $h.Insert($l.Index + $l.Length, '<link rel="stylesheet" href="./assets/css/actu.css?v=0">')
}
[IO.File]::WriteAllText($f, $h, $u8)
"Section actu écrite dans index.html : $($conv.nom) $($conv.edition), $nb photos, $dates."
# Finitions typographiques sur la page (10/12/2026)
& (Join-Path $PSScriptRoot 'finitions.ps1') -Site $Site -Pages @($f) | Out-Null
