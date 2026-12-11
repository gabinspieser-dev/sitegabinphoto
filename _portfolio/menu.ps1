<#
  Menu du site (09/12/2026) : écrit le même menu dans toutes les pages faites à la main et dans modele.html
  (les pages des séries sont ensuite refaites par generer-pages.ps1).
  - Séries mis en avant, avec la dernière série parue (à changer dans $NOUVEAU quand une nouvelle série sort).
  - Quatre pages : Mon histoire, Tarifs, Contact, Soutiens. Chacune a son pictogramme et son geste.
  - Trois réseaux : Instagram, Facebook, Behance, dessinés avec la charte (trait blanc scène, un détail rouge signal).
  - Le lien « Hors cadre » quitte le menu ; la partie « Hors cadre » en bas des pages reste.
  - Pied de page : « Merci » et « Vos mots » mènent à la page Soutiens.
  Lancer : powershell -NoProfile -ExecutionPolicy Bypass -File _portfolio\menu.ps1
  Puis : generer-pages.ps1, generer-sitemap.ps1 et versions.ps1.
#>
param([string]$Site = (Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference = 'Stop'
$u8 = New-Object Text.UTF8Encoding($false)

# La dernière série parue : elle apparaît sous « Séries » (aperçu au survol, et dans le menu ouvert sur téléphone)
$NOUVEAU = @{
  lien  = 'series/conventions/game-in-reims-2026/'
  photo = 'assets/portfolio/conventions/game-in-reims-2026/game-in-reims-2026-scenes-15-640.webp'
  l = 640; h = 360
  kicker = 'Nouvelle série · Convention'
  titre  = 'Game&#8217;in Reims 2026'
  info   = '58 photos · 21 et 22 novembre 2026'
}

# Pictogrammes (10/12/2026) : dessinés sur une grille de 20 × 20 et affichés à 20 px (1 unité = 1 pixel),
# trait de 1,75 et aucun détail plus fin qu'un pixel, pour rester nets sur tous les écrans (100 %, 125 %, 150 %, Retina).
# Trait arrondi comme le symbole de la charte. Chaque pièce qui bouge a sa classe.
$IC = @{
  histoire = '<svg class="mn-ic" viewBox="0 0 20 20" width="20" height="20" aria-hidden="true" focusable="false"><path d="M10 5.5C8.3 4.4 5.8 4.1 3 4.4v10.3c2.8-.3 5.3 0 7 1.1"/><path d="M10 5.5c1.7-1.1 4.2-1.4 7-1.1v10.3c-2.8-.3-5.3 0-7 1.1V5.5"/><path class="mn-lignes" d="M5.5 8h2.6M5.5 11h2.6"/><path class="mn-feuille" d="M10 5.5c1.3-.9 3.1-1.2 5.3-1.1v9.9c-2.2-.1-4 .2-5.3 1.1z"/></svg>'
  tarifs   = '<svg class="mn-ic" viewBox="0 0 20 20" width="20" height="20" aria-hidden="true" focusable="false"><path d="M12.5 5H3.5A1.5 1.5 0 0 0 2 6.5v2a1.5 1.5 0 0 1 0 3v2A1.5 1.5 0 0 0 3.5 15h9"/><path class="mn-perfo" d="M12.5 7.25v.5M12.5 9.75v.5M12.5 12.25v.5"/><path d="M5 8.5h4.5M5 11.5h3"/><g class="mn-talon"><path d="M12.5 5h4A1.5 1.5 0 0 1 18 6.5v7a1.5 1.5 0 0 1-1.5 1.5h-4"/><circle class="mn-etoile" cx="15.25" cy="10" r="1.1"/></g></svg>'
  contact  = '<svg class="mn-ic" viewBox="0 0 20 20" width="20" height="20" aria-hidden="true" focusable="false"><path d="M4 3.75h12a1.75 1.75 0 0 1 1.75 1.75v7A1.75 1.75 0 0 1 16 14.25H9.5l-3.75 3v-3H4a1.75 1.75 0 0 1-1.75-1.75v-7A1.75 1.75 0 0 1 4 3.75z"/><circle class="mn-point" cx="6.75" cy="9" r="1.1"/><circle class="mn-point" cx="10" cy="9" r="1.1"/><circle class="mn-point" cx="13.25" cy="9" r="1.1"/></svg>'
  soutiens = '<svg class="mn-ic" viewBox="0 0 20 20" width="20" height="20" aria-hidden="true" focusable="false"><path d="M7.5 11.25h5v5.5a1 1 0 0 1-1 1h-3a1 1 0 0 1-1-1z"/><path d="M8.25 11.25v-1.5h3.5v1.5"/><path class="mn-flamme" d="M10 2c1.7 1.9 2.4 3.2 2.4 4.4a2.4 2.4 0 0 1-4.8 0C7.6 5.2 8.3 3.9 10 2z"/><path class="mn-eclat" d="M4.9 3.5l1.1 1M15.1 3.5l-1.1 1M4.3 7.2h1.3M15.7 7.2h-1.3"/></svg>'
}
$RS = @(
  @{ cle = 'instagram'; nom = 'Instagram'; url = 'https://www.instagram.com/spieraw/'; svg = '<svg class="mn-rs-ic" viewBox="0 0 20 20" width="20" height="20" aria-hidden="true" focusable="false"><rect x="2.75" y="2.75" width="14.5" height="14.5" rx="4.5"/><circle cx="10" cy="10" r="3.5"/><circle class="mn-rs-signal" cx="14.4" cy="5.6" r="1.1"/></svg>' }
  @{ cle = 'facebook'; nom = 'Facebook'; url = 'https://www.facebook.com/spieraw/'; svg = '<svg class="mn-rs-ic" viewBox="0 0 20 20" width="20" height="20" aria-hidden="true" focusable="false"><circle cx="10" cy="10" r="7.5"/><path d="M11 17.4V9.5c0-2 .9-3 2.8-3h.9"/><path class="mn-rs-signal" d="M8.4 10.75h5"/></svg>' }
  @{ cle = 'behance'; nom = 'Behance'; url = 'https://www.behance.net/gabinspieserphoto'; svg = '<svg class="mn-rs-ic" viewBox="0 0 20 20" width="20" height="20" aria-hidden="true" focusable="false"><path d="M2.5 14.75v-9.5h3.9c2.2 0 2.2 4.2 0 4.2H2.5m3.9 0c2.6 0 2.6 5.3 0 5.3H2.5"/><path d="M11.6 11.9h5.9c0-3.6-5.9-3.6-5.9.3 0 3.3 4.1 3.7 5.6 1.6"/><path class="mn-rs-signal" d="M12.5 6.4h4"/></svg>' }
)

function Menu-Html([string]$P, [string]$courant) {
  function Cur([string]$k) { if ($k -eq $courant) { ' aria-current="page"' } else { '' } }
  $pages = @(
    @{ cle = 'histoire'; href = 'a-propos.html'; nom = 'Mon histoire'; sous = 'Qui tient l&#8217;appareil' }
    @{ cle = 'tarifs'; href = 'tarifs-devis.html'; nom = 'Tarifs'; sous = 'Formules et devis' }
    @{ cle = 'contact'; href = 'contact.html'; nom = 'Contact'; sous = 'Parlons de votre live' }
    @{ cle = 'soutiens'; href = 'soutiens.html'; nom = 'Soutiens'; sous = 'Merci et vos mots' }
  )
  $li = ($pages | ForEach-Object { "<li><a class=""mn-page mn-page--$($_.cle)"" href=""$P$($_.href)""$(Cur $_.cle)>$($IC[$_.cle])<span class=""mn-page-texte""><span class=""mn-page-nom"">$($_.nom)</span><span class=""mn-page-sous"">$($_.sous)</span></span></a></li>" }) -join ''
  $rs = ($RS | ForEach-Object { "<li><a class=""mn-rs mn-rs--$($_.cle)"" href=""$($_.url)"" target=""_blank"" rel=""noopener noreferrer"" aria-label=""$($_.nom) de Gabin Spieser (nouvel onglet)"">$($_.svg)<span class=""mn-rs-nom"" aria-hidden=""true"">$($_.nom)</span></a></li>" }) -join ''
  $n = $NOUVEAU
  $series = "<div class=""mn-bloc mn-bloc--series""><p class=""mn-etiquette"" id=""mn-et-series"">Le portfolio</p><div class=""mn-series""><a class=""mn-series-lien mn-page mn-page--series"" href=""${P}series/""$(Cur 'series')><span class=""mn-planche"" aria-hidden=""true""><i></i><i></i><i></i></span><span class=""mn-page-texte""><span class=""mn-page-nom"">Séries</span><span class=""mn-page-sous"">Concerts, artistes, conventions</span></span><span class=""mn-nouveau""><span class=""mn-sr"">, nouvelle série</span></span></a><div class=""mn-apercu""><a class=""mn-une"" href=""$P$($n.lien)""><span class=""mn-une-photo""><img src=""$P$($n.photo)"" width=""$($n.l)"" height=""$($n.h)"" alt="""" loading=""lazy"" decoding=""async""></span><span class=""mn-une-texte""><span class=""mn-une-kicker"">$($n.kicker)</span><span class=""mn-une-titre"">$($n.titre)</span><span class=""mn-une-info"">$($n.info)</span><span class=""mn-une-cta"">Voir la série <span aria-hidden=""true"">-&gt;</span></span></span></a></div></div></div>"
  "<nav class=""main-nav mn"" aria-label=""Navigation principale"" id=""navigation-principale"">$series<div class=""mn-bloc mn-bloc--pages""><p class=""mn-etiquette"" id=""mn-et-pages"">Pages</p><ul class=""mn-pages"" aria-labelledby=""mn-et-pages"">$li</ul></div><div class=""mn-bloc mn-bloc--reseaux""><p class=""mn-etiquette"" id=""mn-et-reseaux"">Réseaux</p><ul class=""mn-reseaux"" aria-labelledby=""mn-et-reseaux"">$rs</ul></div></nav>"
}

function Pied-Html([string]$P) {
  "<nav class=""footer-discover-links"" aria-label=""Soutiens : les rencontres et vos avis""><a class=""thanks-footer-link"" href=""${P}soutiens.html#rencontres"">Merci · Les rencontres</a><a class=""reviews-footer-link"" href=""${P}soutiens.html#vos-avis"">Vos mots · Les avis</a></nav>"
}

# Barre du pouce (10/12/2026) : sur téléphone et petite tablette, les cinq destinations restent sous le pouce,
# en bas de l'écran, comme dans une application. Elle se range quand on descend et revient quand on remonte (tactile.js).
# Sans JavaScript, elle reste simplement affichée. Au-dessus de 899 px, elle n'existe pas (le menu en ligne suffit).
function Dock-Html([string]$P, [string]$courant) {
  function CurD([string]$k) { if ($k -eq $courant) { ' aria-current="page"' } else { '' } }
  $titreNeuf = $NOUVEAU.titre
  $items = @(
    @{ cle = 'histoire'; href = 'a-propos.html'; nom = 'Histoire' }
    @{ cle = 'tarifs'; href = 'tarifs-devis.html'; nom = 'Tarifs' }
    @{ cle = 'contact'; href = 'contact.html'; nom = 'Contact' }
    @{ cle = 'soutiens'; href = 'soutiens.html'; nom = 'Soutiens' }
  )
  $li = "<li><a class=""dock-lien dock-lien--series"" href=""${P}series/""$(CurD 'series')><span class=""dock-ic dock-planche"" aria-hidden=""true""><i></i><i></i><i></i></span><span class=""dock-nom"">Séries</span><span class=""dock-neuf"" aria-hidden=""true""></span><span class=""dock-sr"">, nouvelle série : $titreNeuf</span></a></li>"
  $li += ($items | ForEach-Object { "<li><a class=""dock-lien dock-lien--$($_.cle)"" href=""$P$($_.href)""$(CurD $_.cle)>$($IC[$_.cle].Replace('class="mn-ic"', 'class="mn-ic dock-ic"'))<span class=""dock-nom"">$($_.nom)</span></a></li>" }) -join ''
  "<nav class=""dock"" aria-label=""Accès rapide""><ul class=""dock-liste"">$li</ul></nav>"
}

# Balises d'application et d'écran dans <head> (10/12/2026), posées une seule fois :
# viewport-fit=cover (encoches et coins arrondis), thème sombre natif, manifeste (ajout à l'écran d'accueil),
# nom et barre d'état sur iPhone, et le script tactile.js.
function Tete-Html([string]$t, [string]$P) {
  $t = [regex]::Replace($t, '<meta name="viewport" content="[^"]*">', '<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">')
  $theme = [regex]::Match($t, '<meta name="theme-color" content="[^"]*">')
  if (-not $theme.Success) { throw 'theme-color introuvable' }
  $ajout = ''
  if ($t -notmatch '<meta name="color-scheme"') { $ajout += '<meta name="color-scheme" content="dark">' }
  if ($t -notmatch 'rel="manifest"') { $ajout += "<link rel=""manifest"" href=""${P}manifest.webmanifest"">" }
  if ($t -notmatch 'apple-mobile-web-app-title') { $ajout += '<meta name="apple-mobile-web-app-title" content="Gabin Spieser"><meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">' }
  if ($ajout) { $t = $t.Insert($theme.Index + $theme.Length, $ajout) }
  if ($t -notmatch 'tactile\.js') {
    $fin = $t.IndexOf('</head>'); if ($fin -lt 0) { throw '</head> introuvable' }
    $t = $t.Insert($fin, "<script src=""${P}tactile.js?v=0"" defer></script>")
  }
  $t
}

$cibles = @(
  @{ f = '_portfolio\modele.html'; P = '{{P}}'; cur = 'series' }
  @{ f = '404.html'; P = './'; cur = '' }
  @{ f = 'a-propos.html'; P = './'; cur = 'histoire' }
  @{ f = 'cgv.html'; P = './'; cur = '' }
  @{ f = 'confidentialite.html'; P = './'; cur = '' }
  @{ f = 'contact.html'; P = './'; cur = 'contact' }
  @{ f = 'electro-symphony-reims-arena.html'; P = './'; cur = '' }
  @{ f = 'foire-en-scene-chalons-en-champagne.html'; P = './'; cur = '' }
  @{ f = 'index.html'; P = './'; cur = '' }
  @{ f = 'mentions-legales.html'; P = './'; cur = '' }
  @{ f = 'photographe-concert-festival.html'; P = './'; cur = '' }
  @{ f = 'portrait-artiste.html'; P = './'; cur = '' }
  @{ f = 'soutiens.html'; P = './'; cur = 'soutiens' }
  @{ f = 'tarifs-devis.html'; P = './'; cur = 'tarifs' }
)
foreach ($c in $cibles) {
  $path = Join-Path $Site $c.f
  $t = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
  $nav = [regex]::Matches($t, '(?s)<nav class="main-nav[^"]*" aria-label="Navigation principale" id="navigation-principale">.*?</nav>')
  if ($nav.Count -ne 1) { throw "$($c.f) : $($nav.Count) menu(s) trouvé(s)" }
  $nouveauMenu = Menu-Html $c.P $c.cur
  $t = $t.Substring(0, $nav[0].Index) + $nouveauMenu + $t.Substring($nav[0].Index + $nav[0].Length)
  $pied = [regex]::Matches($t, '(?s)<nav class="footer-discover-links"[^>]*>.*?</nav>')
  if ($pied.Count -ne 1) { throw "$($c.f) : $($pied.Count) pied(s) de page trouvé(s)" }
  $t = $t.Substring(0, $pied[0].Index) + (Pied-Html $c.P) + $t.Substring($pied[0].Index + $pied[0].Length)
  # Barre du pouce : juste après l'en-tête (remplacée si elle existe déjà)
  $dock = Dock-Html $c.P $c.cur
  $ancien = [regex]::Match($t, '(?s)<nav class="dock" aria-label="Accès rapide">.*?</nav>')
  if ($ancien.Success) { $t = $t.Substring(0, $ancien.Index) + $dock + $t.Substring($ancien.Index + $ancien.Length) }
  else { $fh = $t.IndexOf('</header>'); if ($fh -lt 0) { throw "$($c.f) : </header> introuvable" }; $t = $t.Insert($fh + 9, $dock) }
  $t = Tete-Html $t $c.P
  [IO.File]::WriteAllText($path, $t, $u8)
}
"Menu, barre du pouce, balises d'application et pied de page écrits dans $($cibles.Count) fichiers."
