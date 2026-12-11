<#
  Univers « Conventions » (09/12/2026, refonte « magazine » le même jour). Chargé par generer-pages.ps1, après les séries de concerts.
  Une convention = une série, sur un ou plusieurs jours, en 4 catégories fixes (Scènes, Cosplays, Stand, Invité).
  Même mécanique que les séries d'artistes : la page est une suite de « scènes » construite par Build-ScenePage
  (scenes.ps1). Les scènes propres aux conventions sont des blocs préparés ici :
    couverture  la une d'un magazine de convention (grande photo, titre, « pass » avec dates et lieu, « à la une ») ;
    sommaire    l'écran « choix du niveau » : la présentation, une ligne par chapitre et un aperçu qui change au survol ;
    carton      le titre de chapitre, avec le décor de sa catégorie (projecteurs, trame manga, écran d'arcade, fenêtre de jeu de rôle) ;
    affiche     l'affiche d'un groupe mis en avant (ex. un groupe sur scène), avec son propre thème (ciel étoilé…).
  Chaque scène reçoit un thème (data-theme) : celui de sa catégorie, ou celui de l'affiche pour les photos de son groupe.
  Le fond de chaque scène reprend les couleurs de ses photos, comme pour un artiste.
  Données : conventions.json (textes, jours, sélection) et images-conventions.json (créé par conventions-images.ps1).

  Pages écrites :
    series/conventions/index.html                  la liste des conventions
    series/conventions/<convention>/index.html     une page par convention
    assets/css/series/<convention>-couleurs.css    les couleurs de ses scènes (le site interdit les styles dans le HTML)
  Une convention peut aussi avoir son propre thème, comme un artiste : assets/css/series/<convention>.css (facultatif).
  Script : conventions.js (entrées de chapitre, inclinaison des photos sous la souris, sommaire). Sans lui, tout reste lisible.
  Fonctions aussi utilisées par kiosque.ps1 : Cv-Bandeau, Cv-BandeauCss, Cv-SommaireLi (le lien depuis la page Séries).

  Ajouter une convention, sans toucher au code des pages :
    1. importer-convention.ps1 -Slug <nom-annee> -Dossier <dossier des photos> [-Textes <fichier.tsv>]
    2. compléter son en-tête dans conventions.json (nom, lieu, jours, couverture, textes, liens) ;
       "scenes" (la sélection) est facultatif : sans lui, la page a sa couverture, son sommaire, et chaque catégorie
       montre toutes ses photos ; "publier": false sur une photo la garde hors de la page ;
    3. conventions-images.ps1, puis generer-pages.ps1, generer-sitemap.ps1 et versions.ps1.

  Attention (PowerShell ne distingue pas majuscules et minuscules) : ne jamais nommer une variable $cv, $cvi, $fr,
  $i, $d, $s, $p, $coul ou $site ici : elles masqueraient $CV, $CVI, $FR, $I, $D, $S, $P, $COUL ou $Site du générateur.
#>
. (Join-Path $PSScriptRoot 'conventions-commun.ps1')
$CV = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'conventions.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$CVI = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'images-conventions.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$FR = [Globalization.CultureInfo]::GetCultureInfo('fr-FR')
# Ce que montre le hors-série (bandeau du kiosque, carte « Les autres séries »)
$CV_SOUS_TITRE = 'Scènes, cosplays, stands, invités'
# Tailles d'affichage des photos des blocs (ajoutées aux tailles des scènes, sans changer celles des artistes)
$SC_SIZES['cv-couv'] = '(max-width: 999px) 100vw, 64vw'
$SC_SIZES['cv-affiche'] = '(max-width: 900px) 100vw, 64vw'
$SC_SIZES['cv-invites'] = '(max-width: 700px) 46vw, (max-width: 1100px) 30vw, 22vw'

function CvImg($conv, [string]$id) { $x = $CVI."$($conv.slug)/$id"; if (-not $x) { throw "Image absente de images-conventions.json : $($conv.slug)/$id (lancer conventions-images.ps1)" }; $x }
function CvOriginal($conv, [string]$id) {
  $rel = $id -replace '/', '\'
  $dossier = Join-Path (Join-Path $CV.source $conv.dossier) (Split-Path $rel -Parent)
  $f = Get-ChildItem -LiteralPath $dossier -File | Where-Object { $_.BaseName -eq (Split-Path $rel -Leaf) -and $_.Extension -match '^\.(jpe?g)$' } | Select-Object -First 1
  if (-not $f) { throw "Original introuvable : $dossier\$(Split-Path $rel -Leaf)" }
  $f.FullName
}
function CvPhoto($conv, [string]$id) { $ph = @($conv.photos | Where-Object { $_.id -eq $id })[0]; if (-not $ph) { throw "Photo inconnue dans $($conv.slug) : $id" }; $ph }
function CvTitre($conv) { "$($conv.nom) $($conv.edition)".Trim() }
function CvLieu($conv) { (@($conv.lieu, $conv.ville) | Where-Object { $_ }) -join ', ' }
function CvEdition($conv) { if ($conv.numero_edition) { "$($conv.numero_edition)e édition" } else { '' } }
# Nombre de photos montrées (une photo "publier": false reste dans conventions.json mais n'est pas dans la page)
function CvNbPubliees($conv) { @($conv.photos | Where-Object { $_.publier -ne $false }).Count }
# Identifiant d'une photo dans les pages : « convention/CATÉGORIE/fichier » (deux conventions peuvent avoir le même nom de fichier)
function CvCle($conv, [string]$id) { "$($conv.slug)/$id" }

# --- Dates en français : « 21 et 22 novembre 2026 », « du 30 novembre au 2 décembre 2026 »… ---
function CvDate([string]$iso) { [datetime]::ParseExact($iso, 'yyyy-MM-dd', $FR) }
function CvQuantieme([datetime]$j) { if ($j.Day -eq 1) { '1er' } else { "$($j.Day)" } }
function CvMois([datetime]$j) { $j.ToString('MMMM', $FR) }
function CvDates($conv) {
  $js = @($conv.jours | ForEach-Object { CvDate $_ })
  if ($js.Count -eq 0) { return '' }
  $a1 = $js[0]; $a2 = $js[-1]
  if ($js.Count -eq 1) { return "$(CvQuantieme $a1) $(CvMois $a1) $($a1.Year)" }
  $memeMois = ($a1.Month -eq $a2.Month -and $a1.Year -eq $a2.Year)
  if ($js.Count -eq 2) {
    if ($memeMois) { return "$(CvQuantieme $a1) et $(CvQuantieme $a2) $(CvMois $a2) $($a2.Year)" }
    return "$(CvQuantieme $a1) $(CvMois $a1) et $(CvQuantieme $a2) $(CvMois $a2) $($a2.Year)"
  }
  if ($memeMois) { return "du $(CvQuantieme $a1) au $(CvQuantieme $a2) $(CvMois $a2) $($a2.Year)" }
  "du $(CvQuantieme $a1) $(CvMois $a1) au $(CvQuantieme $a2) $(CvMois $a2) $($a2.Year)"
}
function CvJourNom($conv, [int]$n) {
  $j = CvDate @($conv.jours)[$n - 1]; $nom = $j.ToString('dddd', $FR)
  "$($nom.Substring(0, 1).ToUpperInvariant())$($nom.Substring(1)) $(CvQuantieme $j)"
}
function CvNbJours($conv) { $n = @($conv.jours).Count; if ($n -gt 1) { "$n jours" } else { '1 jour' } }

function CvCss([string]$P) { "<link rel=""stylesheet"" href=""${P}assets/css/conventions.css?v=$(ShortHash 'assets\css\conventions.css')"">" }
function CvJs([string]$P) { "<script src=""${P}conventions.js?v=$(ShortHash 'conventions.js')"" defer></script>" }
function CvComptes($conv) {
  $rangees = Get-CvRangees $CV $conv
  $o = [ordered]@{}
  foreach ($cat in $CV.categories) { $o[$cat.cle] = @($rangees | Where-Object { $_.cle -eq $cat.cle }).Count }
  $o
}
# Les conventions, de la plus récente à la plus ancienne
# (la virgule garde une vraie liste même avec une seule convention : sinon PowerShell 5.1 la « déroule » et .Count est vide)
function CvListe() { , @($CV.conventions | Where-Object { (CvNbPubliees $_) -gt 0 } | Sort-Object { @($_.jours)[0] } -Descending) }
# Numéro d'une convention dans le hors-série : 01 pour la plus ancienne
function CvNumero($conv) {
  $liste = CvListe
  $asc = @($liste | Sort-Object { @($_.jours)[0] } | ForEach-Object { $_.slug })
  [array]::IndexOf($asc, $conv.slug) + 1
}

# --- Accent d'une scène : la couleur dominante de ses photos, éclaircie jusqu'à être lisible sur le fond sombre ---
# (contraste d'au moins 4,5:1, comme le garde-fou des fonds dans scenes.ps1). Pas d'accent pour une scène sur fond clair :
# la page y passe en encre sombre, avec son propre accent.
function CvAccent([string]$idG, [string]$idD) {
  if ((((Lum (Col $idG 'gauche')) + (Lum (Col $idD 'droite'))) / 2) -gt 0.3) { return $null }
  $acc = Col $idG 'dominante' ''
  if (-not $acc) { return $null }
  $n = 0; while ((Lum $acc) -lt 0.42 -and $n -lt 40) { $acc = Mix '#ffffff' 0.12 $acc; $n++ }
  $acc
}

# --- Largeur d'un texte en Bebas Neue, en em (chasses mesurées dans le navigateur le 09/12/2026, sans crénage) ---
$BEBAS_EM = @{ A = .401; B = .404; C = .383; D = .406; E = .363; F = .344; G = .391; H = .42; I = .192; J = .265; K = .414; L = .344; M = .538
  N = .427; O = .4; P = .386; Q = .4; R = .403; S = .372; T = .364; U = .402; V = .382; W = .557; X = .406; Y = .394; Z = .362
  ' ' = .16; "'" = .188; '-' = .27; '.' = .188; ':' = .188; '!' = .21; '?' = .363; '&' = .417 }
$BEBAS_EM[[string][char]0x2019] = .188   # apostrophe courbe (écrite par son code : PowerShell la prend pour un guillemet)
function CvNomEm([string]$txt) {
  $w = 0.0
  foreach ($ch in $txt.ToUpperInvariant().ToCharArray()) {
    $c = "$ch".Normalize([Text.NormalizationForm]::FormD).Substring(0, 1)   # É → E
    $w += if ($BEBAS_EM.ContainsKey($c)) { $BEBAS_EM[$c] } else { .4 }    # chiffres et autres signes : .4
  }
  $w
}

# --- Chapitres : où commence le chapitre d'une photo, et son étiquette (mot japonais, nom, nombre de photos) ---
# Un chapitre commence à un carton (une catégorie) ou à une affiche (un groupe mis en avant, « niveau bonus »).
function CvChapitreDe($comp, [string]$id) {
  $debut = -1
  for ($j = 0; $j -lt $comp.Count; $j++) {
    if ($comp[$j].type -in 'carton', 'affiche') { $debut = $j }
    if (@(@($comp[$j].photo) + @($comp[$j].photos)) -contains $id) { return $debut }
  }
  -1
}
# Nombre de photos d'un chapitre (11/12/2026) : celles que le visiteur voit entre ce chapitre et le suivant. Les photos de la
# catégorie placées ailleurs (couverture, scène finale, autre chapitre) et celles d'un groupe qui a son propre niveau bonus
# ne comptent pas : avant, « Scènes » annonçait 33 photos pour 21 montrées (10 dans Starry Sky, 1 en couverture, 1 à la fin).
function CvEtiquette($conv, $comp, [int]$j) {
  $rangees = Get-CvRangees $CV $conv
  $sc = $comp[$j]
  $fin = $j + 1; while ($fin -lt $comp.Count -and $comp[$fin].type -notin 'carton', 'affiche') { $fin++ }
  $ailleurs = @(for ($m = 0; $m -lt $comp.Count; $m++) { if ($m -lt $j -or $m -ge $fin) { @($comp[$m].photo) + @($comp[$m].photos) | Where-Object { $_ } } })
  if ($sc.type -eq 'affiche') {
    $cleA = Get-CvCle $CV $sc.photo
    return [pscustomobject]@{ ja = 'ボーナスステージ'; nom = (Get-CvNomGroupe $conv $sc.groupe); n = @($rangees | Where-Object { $_.groupe -eq $sc.groupe -and $_.cle -eq $cleA -and $ailleurs -notcontains $_.p.id }).Count; cle = $cleA; bonus = $true }
  }
  $cat = @($CV.categories | Where-Object { $_.cle -eq $sc.categorie })[0]
  $bonusGroupes = @($comp | Where-Object { $_.type -eq 'affiche' -and $_.groupe } | ForEach-Object { $_.groupe })
  [pscustomobject]@{ ja = $cat.ja; nom = $cat.nom; n = @($rangees | Where-Object { $_.cle -eq $cat.cle -and $bonusGroupes -notcontains $_.groupe -and $ailleurs -notcontains $_.p.id }).Count; cle = $cat.cle; bonus = $false }
}
function CvNbPhotos([int]$n, [string]$mot = 'photo') { if ($n -gt 1) { "$n ${mot}s" } else { "$n $mot" } }
# La première photo d'un chapitre (pour un aperçu, quand aucune "vignette" n'est donnée)
function CvPremiereApres($comp, [int]$j) {
  if ($comp[$j].photo) { return $comp[$j].photo }
  for ($m = $j + 1; $m -lt $comp.Count; $m++) { $ids = @(@($comp[$m].photo) + @($comp[$m].photos) | Where-Object { $_ }); if ($ids.Count) { return $ids[0] } }
  $null
}

# ======================= Blocs de la page d'une convention =======================
# Dans un bloc, {K} est remplacé par le numéro de la scène (scenes.ps1) : id="sc-titre-{K}" donne son nom à la section.

# --- Couverture : la une d'un magazine de convention ---
# Grande photo (aucun texte dessus), titre, accroche ; un « pass » de convention avec dates et lieu ;
# « À la une » : 3 petites photos qui mènent à leur chapitre ; « Press start » mène au sommaire.
function CvCouverture($conv, $a0, $comp, $sc, [int]$kSom, [string]$fil, [string]$P) {
  $total = CvNbPubliees $conv
  $titre = CvTitre $conv; $lieu = CvLieu $conv; $dates = CvDates $conv; $edition = CvEdition $conv
  $hero = ScFig $a0 (CvCle $conv $sc.photo) 'cv-couv' $P $true
  # « À la une » : les panneaux choisis, sinon la première photo des 3 premiers chapitres
  $panneaux = @($sc.panneaux | Where-Object { $_ })
  if (-not $panneaux.Count) {
    $panneaux = @(for ($j = 0; $j -lt $comp.Count; $j++) { if ($comp[$j].type -in 'carton', 'affiche') { CvPremiereApres $comp $j } }) | Where-Object { $_ -and $_ -ne $sc.photo } | Select-Object -First 3
  }
  $lis = foreach ($id in $panneaux) {
    $jc = CvChapitreDe $comp $id; if ($jc -lt 0) { continue }
    $et = CvEtiquette $conv $comp $jc
    $img = ImgTag (CvCle $conv $id) '' '(max-width: 999px) 30vw, 6rem' $P
    $bonus = if ($et.bonus) { ' cv-bonus' } else { '' }
    "<li class=""cv-cpt--$($et.cle)$bonus""><a href=""#sc-$($jc + 1)""><span class=""cv-couv-mini"">$img</span><span class=""cv-couv-ligne""><span class=""cv-couv-ja"" lang=""ja"" aria-hidden=""true"">$($et.ja)</span><strong>$(Enc $et.nom)</strong><span class=""cv-couv-n"">$(CvNbPhotos $et.n)</span></span><span class=""cv-fleche"" aria-hidden=""true""></span></a></li>"
  }
  $une = if (@($lis).Count) { "<p class=""cv-couv-une-titre"" id=""cv-une-{K}"">À la une</p><ul class=""cv-couv-liens"" aria-labelledby=""cv-une-{K}"">$($lis -join '')</ul>" } else { '' }
  $nomHtml = if ($conv.edition) { "$(Enc $conv.nom) <span class=""cv-annee"">$(Enc $conv.edition)</span>" } else { Enc $conv.nom }
  $bandeau = (@("<span class=""cv-couv-hs"">Hors-série Conventions · N°$('{0:00}' -f (CvNumero $conv))</span>", '<span class="cv-ja" lang="ja" aria-hidden="true">コンベンション</span>', $(if ($edition) { "<span>$(Enc $edition)</span>" }), "<span>$total photographies</span>") | Where-Object { $_ }) -join ''
  $pass = "<p class=""cv-pass""><span class=""cv-pass-trou"" aria-hidden=""true""></span><span class=""cv-pass-tag"">Convention · $(CvNbJours $conv)</span><span class=""cv-pass-dates"">$(Enc $dates)</span><span class=""cv-pass-lieu"">$(Enc $lieu)</span><span class=""cv-pass-code"" aria-hidden=""true""></span></p>"
  $cible = if ($kSom) { "#sc-$kSom" } else { '#sc-2' }
  $start = "<a class=""cv-start"" href=""$cible""><span lang=""en"">Press start</span><span class=""caption-sr-only""> : aller au sommaire</span><span class=""cv-fleche"" aria-hidden=""true""></span></a>"
  $deco = "<span class=""cv-couv-onoma"" lang=""ja"" aria-hidden=""true"">ワイワイ</span><span class=""cv-couv-sceau"" aria-hidden=""true""><b>$total</b>photos</span>"
  "<div class=""cv-couv"">$fil<p class=""cv-couv-bandeau"">$bandeau</p><header class=""cv-couv-titre""><h1 class=""cv-couv-nom"" id=""sc-titre-{K}"">$nomHtml</h1><p class=""cv-couv-accroche"">$(Enc $conv.accroche)</p></header><div class=""cv-couv-une"">$hero</div><div class=""cv-couv-cote"">$deco$pass$une$start</div></div>"
}

# --- Sommaire : l'écran « choix du niveau » ---
# La présentation (si la page n'a pas de scène « texte »), puis une ligne par chapitre : numéro, mot japonais, nom,
# nombre de photos ; l'aperçu de la ligne survolée ou atteinte au clavier s'affiche à droite (sur téléphone, en vignette).
function CvSommaire($conv, $comp, [string]$P, [bool]$recit) {
  $items = New-Object System.Collections.Generic.List[string]; $num = 0
  for ($j = 0; $j -lt $comp.Count; $j++) {
    $sc = $comp[$j]
    if (-not (($sc.type -eq 'carton' -and $sc.categorie) -or $sc.type -eq 'affiche')) { continue }
    $et = CvEtiquette $conv $comp $j
    if (-not $et.bonus) { $num++ }
    $vign = if ($sc.vignette) { $sc.vignette } elseif ($sc.photo_couleur) { $sc.photo_couleur } else { CvPremiereApres $comp $j }
    $img = ImgTag (CvCle $conv $vign) '' '(max-width: 900px) 6rem, 26rem' $P
    $numTxt = if ($et.bonus) { '<span class="cv-etoile"></span>' } else { '{0:00}' -f $num }
    $cls = "cv-som-item cv-cpt--$($et.cle)"; if ($et.bonus) { $cls += ' cv-som-item--bonus' }; if (-not $items.Count) { $cls += ' est-actif' }
    $items.Add("<li class=""$cls""><a class=""cv-som-lien"" href=""#sc-$($j + 1)""><span class=""cv-som-curseur"" aria-hidden=""true""></span><span class=""cv-som-num"" aria-hidden=""true"">$numTxt</span><span class=""cv-som-txt""><span class=""cv-som-ja"" lang=""ja"" aria-hidden=""true"">$($et.ja)</span><span class=""cv-som-nom"">$(Enc $et.nom)</span></span><span class=""cv-som-points"" aria-hidden=""true""></span><span class=""cv-som-n"">$(CvNbPhotos $et.n)</span><span class=""cv-som-img"">$img<span class=""cv-coins"" aria-hidden=""true""></span></span></a></li>")
  }
  $presentation = if ($recit -and $conv.presentation) { "<div class=""cv-recit""><span class=""cv-recit-tag"" lang=""ja"" aria-hidden=""true"">あらすじ</span><p class=""cv-recit-texte"">$(Enc $conv.presentation)</p></div>" } else { '' }
  "<div class=""cv-som-cadre""><header class=""cv-som-tete""><p class=""cv-som-kicker"" aria-hidden=""true""><span lang=""ja"">ステージセレクト</span><span lang=""en"">Stage select</span></p><h2 class=""cv-som-titre"" id=""sc-titre-{K}"">Sommaire</h2></header>$presentation<ol class=""cv-som"">$($items -join '')</ol></div>"
}

# --- Titre de chapitre (carton) : la boîte du titre et le décor de sa catégorie ---
#   Scènes : projecteurs et égaliseur ; Cosplays : trame et éclat de manga, étincelles ;
#   Stand : écran d'arcade (lignes d'écran, « Insert coin ») ; Invité : fenêtre de dialogue de jeu de rôle.
function CvCarton($conv, $comp, [int]$j, [int]$stage) {
  $et = CvEtiquette $conv $comp $j
  $nTxt = if ($et.n -gt 1) { "$($et.n) photographies" } else { '1 photographie' }
  $deco = ''; $plus = ''
  switch ($et.cle) {
    'scenes' { $deco = '<span class="cv-deco cv-deco--projos" aria-hidden="true"><i></i><i></i><i></i></span><span class="cv-deco cv-deco--eq" aria-hidden="true">' + ('<i></i>' * 28) + '</span>' }
    'cosplays' { $deco = '<span class="cv-deco cv-deco--eclat" aria-hidden="true"></span><span class="cv-deco cv-deco--trame" aria-hidden="true"></span><span class="cv-deco cv-deco--brillants" aria-hidden="true"><i></i><i></i><i></i><i></i><i></i></span>' }
    'stand' { $deco = '<span class="cv-deco cv-deco--grille" aria-hidden="true"></span>'; $plus = '<p class="cv-ct-coin" lang="en" aria-hidden="true">Insert coin</p>' }
    'invite' { $deco = '<span class="cv-deco cv-deco--cartes" aria-hidden="true"></span>'; $plus = '<span class="cv-ct-suite" aria-hidden="true"></span>' }
  }
  "<div class=""cv-ct cv-ct--$($et.cle) cv-cpt--$($et.cle)"">$deco<div class=""cv-ct-boite""><p class=""cv-ct-niveau"" aria-hidden=""true""><span lang=""en"">Stage</span><b>$('{0:00}' -f $stage)</b></p><p class=""cv-ct-ja"" lang=""ja"" aria-hidden=""true"">$($et.ja)</p><h2 class=""cv-ct-titre"" id=""sc-titre-{K}"">$(Enc $et.nom)</h2><p class=""cv-ct-n"">$nTxt</p>$plus</div></div>"
}

# --- Ciel étoilé de l'affiche : des étoiles placées une fois pour toutes (même tirage à chaque génération) et une constellation ---
function CvCielSvg([int]$n = 54, [long]$graine = 20261121) {
  $r = $graine; $c = New-Object System.Collections.Generic.List[string]
  $inv = [Globalization.CultureInfo]::InvariantCulture
  for ($q = 0; $q -lt $n; $q++) {
    $r = ($r * 1103515245 + 12345) % 2147483648; $x = ($r % 10000) / 100.0
    $r = ($r * 1103515245 + 12345) % 2147483648; $y = ($r % 6000) / 100.0
    $rr = @(0.12, 0.16, 0.2, 0.26, 0.34)[$q % 5]
    $c.Add("<circle cx=""$($x.ToString('0.##', $inv))"" cy=""$($y.ToString('0.##', $inv))"" r=""$($rr.ToString('0.##', $inv))""/>")
  }
  $pts = '64,9 71,6 78,10 86,7 91,14 84,19 77,16'
  $grandes = ($pts.Split(' ') | ForEach-Object { $xy = $_.Split(','); "<circle class=""cv-ciel-g"" cx=""$($xy[0])"" cy=""$($xy[1])"" r="".5""/>" }) -join ''
  "<svg class=""cv-ciel-svg"" viewBox=""0 0 100 60"" preserveAspectRatio=""xMidYMid slice"" focusable=""false""><g class=""cv-ciel-e"">$($c -join '')</g><polyline class=""cv-ciel-l"" points=""$pts"" pathLength=""1""/><g class=""cv-ciel-c"">$grandes</g></svg>"
}

# --- Affiche d'un groupe mis en avant (niveau bonus) : grande photo, titre, ciel du thème ---
function CvAffiche($conv, $a0, $comp, [int]$j, [string]$P) {
  $sc = $comp[$j]; $et = CvEtiquette $conv $comp $j
  $cat = @($CV.categories | Where-Object { $_.cle -eq $et.cle })[0]
  $ja = if ($sc.ja) { "<p class=""cv-affiche-ja"" lang=""ja"" aria-hidden=""true"">$($sc.ja)</p>" } else { '' }
  "<div class=""cv-affiche""><span class=""cv-ciel"" aria-hidden=""true"">$(CvCielSvg)<i class=""cv-filante""></i></span><header class=""cv-affiche-texte""><p class=""cv-affiche-bonus""><span class=""cv-etoile"" aria-hidden=""true""></span><span lang=""en"">Bonus stage</span></p><h2 class=""cv-affiche-titre"" id=""sc-titre-{K}"">$(Enc $et.nom)</h2>$ja<p class=""cv-affiche-n"">$($et.n) photographies · $(Enc $cat.nom)</p></header>$(ScFig $a0 (CvCle $conv $sc.photo) 'cv-affiche' $P)</div>"
}

# --- Les invités (09/12/2026) : un écran « choix du personnage », comme l'affiche de Starry Sky ---
# Une carte par portrait : la photo, puis sa plaque (nom de l'invité s'il est connu, sinon la légende ; rôle).
# Les noms et rôles viennent de conventions.json ("nom", "role" sur la photo) : jamais devinés.
# "cartes" : le nombre de portraits (les premières photos) ; les suivantes sont des moments de dédicace, en duo dessous.
function CvInvites($conv, $a0, [string[]]$cles, [int]$nCartes, [int]$kSom, [string]$P) {
  if ($nCartes -le 0 -or $nCartes -gt $cles.Count) { $nCartes = $cles.Count }
  $li = for ($q = 0; $q -lt $nCartes; $q++) { "<li class=""cv-perso""><span class=""cv-perso-j"" aria-hidden=""true"">P$($q + 1)</span>$(ScFig $a0 $cles[$q] 'cv-invites' $P)</li>" }
  $moments = @($cles | Select-Object -Skip $nCartes)
  # « La rencontre avec … » : quand tous les moments de dédicace montrent le même invité (son nom, dans conventions.json)
  $nomsM = @($moments | ForEach-Object { $a0.photos[$_].nom } | Where-Object { $_ } | Select-Object -Unique)
  $avec = if ($nomsM.Count -eq 1 -and @($moments | Where-Object { -not $a0.photos[$_].nom }).Count -eq 0) { " avec $(Enc $nomsM[0])" } else { '' }
  $mom = if ($moments.Count) { "<div class=""cv-inv-moments""><p class=""cv-inv-sous""><span class=""cv-etoile"" aria-hidden=""true""></span>La rencontre$avec</p><div class=""sc-duo"">$(($moments | ForEach-Object { ScFig $a0 $_ 'duo' $P }) -join '')</div></div>" } else { '' }
  $pied = if ($kSom) { "<p class=""cv-pied""><a href=""#sc-$kSom""><span class=""cv-fleche cv-fleche--h"" aria-hidden=""true""></span>Revenir au sommaire</a></p>" } else { '' }
  "<div class=""cv-invites""><header class=""cv-inv-tete""><p class=""cv-inv-kicker""><span lang=""en"">Guest select</span><span class=""cv-ja"" lang=""ja"" aria-hidden=""true"">ゲスト</span></p><h2 class=""cv-inv-titre"" id=""sc-titre-{K}"">Salle des dédicaces</h2><p class=""cv-inv-n"">$nCartes portraits · aux tables de dédicace</p></header><ol class=""cv-inv-grille"">$($li -join '')</ol>$mom$pied</div>"
}

# --- Dossier : ce qu'on voit quand il est fermé (3 photos en pile, le nombre de photos, Ouvrir / Fermer) ---
function CvResumeDossier([string[]]$cles, [string]$P) {
  $pile = (@($cles | Select-Object -First 3) | ForEach-Object { ImgTag $_ '' '9rem' $P }) -join ''
  "<span class=""sc-dossier-pile"" aria-hidden=""true"">$pile</span><span class=""sc-dossier-infos""><span class=""sc-dossier-ja"" lang=""ja"" aria-hidden=""true"">フォルダ</span><span class=""sc-dossier-n"">$($cles.Count) photos</span></span><span class=""sc-dossier-action""><span class=""sc-dossier-ouvrir"">Ouvrir le dossier</span><span class=""sc-dossier-fermer"">Fermer le dossier</span><span class=""cv-fleche"" aria-hidden=""true""></span></span>"
}

# ======================= Page d'une convention =======================
function Build-CvPage($conv) {
  $P = '../../../'; $url = "$BASE/series/conventions/$($conv.slug)/"
  $comp = Get-CvComposition $CV $conv
  $rangees = Get-CvRangees $CV $conv
  $jourDe = @{}; foreach ($r in $rangees) { $jourDe[$r.p.id] = $r.jour }
  $multi = @($conv.jours).Count -gt 1
  $titre = CvTitre $conv; $lieu = CvLieu $conv; $dates = CvDates $conv; $edition = CvEdition $conv

  # 1. Les photos, numérotées dans l'ordre de la page (comme une série d'artiste), ajoutées au manifeste et aux couleurs
  #    du générateur le temps de construire la page (le kiosque est déjà écrit : ses totaux ne changent pas)
  $ordre = New-Object System.Collections.Generic.List[string]
  foreach ($sc in $comp) { foreach ($id in @(@($sc.photo) + @($sc.photos) | Where-Object { $_ })) { $ordre.Add($id) } }
  $photosA = @{}; $plus = @{}; $k = 0
  foreach ($id in $ordre) {
    $k++; $cle = CvCle $conv $id; $x = CvImg $conv $id; $ph = CvPhoto $conv $id
    $I | Add-Member -NotePropertyName $cle -NotePropertyValue ([pscustomobject]@{ slug = $conv.slug; n = $k; base = $x.base; widths = $x.widths; w = $x.w; h = $x.h }) -Force
    if ($COUL -and $x.couleurs) { $COUL | Add-Member -NotePropertyName $cle -NotePropertyValue $x.couleurs -Force }
    # Un invité dont le nom est donné : le nom devant la légende et le texte alternatif, le rôle en petit
    $leg = if ($ph.nom) { "$($ph.nom) · $($ph.legende)" } else { $ph.legende }
    # (le nom n'est ajouté au texte alternatif que s'il n'y figure pas déjà)
    $alt = if ($ph.nom -and -not $ph.alt.Contains($ph.nom)) { "$($ph.nom) : $($ph.alt)" } else { $ph.alt }
    $photosA[$cle] = [pscustomobject]@{ legende = $leg; alt = $alt; nom = $ph.nom }
    # Le jour, en petit dans la légende (seulement si la convention dure plusieurs jours)
    $plus[$cle] = if ($multi -and $jourDe[$id] -gt 0) { "<span class=""sc-vue cv-jour"">$(Enc (CvJourNom $conv $jourDe[$id]))</span>" } else { '' }
    if ($ph.role) { $plus[$cle] = "<span class=""sc-vue cv-role"">$(Enc $ph.role)</span>" + $plus[$cle] }
  }
  $total = $ordre.Count
  # Ce dont les blocs ont besoin pour écrire une photo (ScFig) : légendes, textes alternatifs, jour
  $a0 = [pscustomobject]@{ nom = $titre; photos = $photosA; legendes_plus = $plus }
  $fil = "<nav class=""serie-fil cv-couv-fil"" aria-label=""Fil d’Ariane""><a href=""$P"">Accueil</a> / <a href=""${P}series/"">Séries</a> / <a href=""../"">Conventions</a> / <span aria-current=""page"">$(Enc $titre)</span></nav>"

  # 2. Les scènes, avec les identifiants complets, l'accent tiré des photos et le thème (décor)
  #    (la scène n° j+1 de la liste a id="sc-<j+1>" dans la page : c'est la cible des liens du sommaire)
  $kSom = 0; for ($j = 0; $j -lt $comp.Count; $j++) { if ($comp[$j].type -eq 'sommaire') { $kSom = $j + 1 } }
  $avecTexte = [bool]@($comp | Where-Object { $_.type -eq 'texte' }).Count
  $themeGroupe = @{}; $stage = 0
  $scenes = @(for ($j = 0; $j -lt $comp.Count; $j++) {
      $src = $comp[$j]
      $h = [ordered]@{}; foreach ($pp in $src.PSObject.Properties) { $h[$pp.Name] = $pp.Value }
      $courts = @(@($src.photo) + @($src.photos) | Where-Object { $_ })
      if ($h.photo) { $h.photo = CvCle $conv $h.photo }
      if ($h.photos) { $h.photos = @($h.photos | ForEach-Object { CvCle $conv $_ }) }
      if ($h.photo_couleur) { $h.photo_couleur = CvCle $conv $h.photo_couleur }
      $ids = @(@($h.photo) + @($h.photos) | Where-Object { $_ })
      # Thème : la catégorie (carton), le groupe mis en avant (affiche et ses photos), sinon la catégorie des photos
      if ($h.type -eq 'carton' -and $h.categorie) { $h.theme = $h.categorie }
      elseif ($h.type -eq 'affiche') { if (-not $h.theme) { $h.theme = 'vedette' }; $themeGroupe[$h.groupe] = $h.theme }
      elseif ($courts.Count -and $h.type -ne 'couverture') {
        $g = Get-CvGroupe $courts[0]
        $h.theme = if ($g -and $themeGroupe[$g]) { $themeGroupe[$g] } else { Get-CvCle $CV $courts[0] }
      }
      if ($h.type -eq 'planche' -and $h.categorie) {
        # Planche du reste : la couleur de sa catégorie ; à partir de 6 photos, un dossier fermé avec un aperçu
        $catP = @($CV.categories | Where-Object { $_.cle -eq $h.categorie })[0]
        if ($catP.couleur -and -not $h.accent) { $h.accent = $catP.couleur }
        if ($h.dossier) { $h.resume = CvResumeDossier $ids $P }
      }
      if ($ids.Count -and -not $h.accent -and $h.type -ne 'affiche') { $acc = CvAccent $ids[0] $ids[-1]; if ($acc) { $h.accent = $acc } }
      # Fin d'un chapitre (la scène suivante est un carton ou le final) : un lien pour revenir au sommaire
      $apres = if ($j + 1 -lt $comp.Count) { $comp[$j + 1].type } else { '' }
      if ($kSom -and $h.type -eq 'planche' -and $apres -in 'carton', 'final', '') { $h.pied = "<p class=""cv-pied""><a href=""#sc-$kSom""><span class=""cv-fleche cv-fleche--h"" aria-hidden=""true""></span>Revenir au sommaire</a></p>" }
      # Les blocs propres aux conventions
      switch ($h.type) {
        'couverture' { $h.type = 'bloc'; $h.variante = 'couverture'; $h.html = CvCouverture $conv $a0 $comp $src $kSom $fil $P }
        'sommaire' { $h.type = 'bloc'; $h.variante = 'sommaire'; $h.html = CvSommaire $conv $comp $P (-not $avecTexte) }
        'carton' { if ($h.categorie) { $stage++; $h.type = 'bloc'; $h.variante = 'carton'; $h.html = CvCarton $conv $comp $j $stage } }
        'affiche' { $h.type = 'bloc'; $h.variante = 'affiche'; $h.html = CvAffiche $conv $a0 $comp $j $P; $h.accent = '#ffd479' }
        'invites' { $h.type = 'bloc'; $h.variante = 'invites'; $h.html = CvInvites $conv $a0 @($h.photos) ([int]$h.cartes) $kSom $P; $h.accent = '#b9a6ff' }
      }
      [pscustomobject]$h
    })
  $seoDesc = $conv.seo.description.Replace('{photos}', "$total")
  $a = [pscustomobject]@{
    slug = $conv.slug; nom = $titre; theme = 'convention'; titre_serie = $conv.accroche; presentation = $conv.presentation
    contexte = [pscustomobject]@{ evenement = $null; lieu = $lieu; date = $dates }
    seo = [pscustomobject]@{ title = $conv.seo.title; description = $seoDesc }
    liens = @($conv.liens | Where-Object { $_.url }); scenes = $scenes; photos = $photosA; legendes_plus = $plus
  }

  # 3. Ce qui change par rapport à une page d'artiste : emplacement, crédits, suite, données structurées, script
  $cred = "<dt>Convention</dt><dd>$(Enc $conv.nom)</dd>"
  $ed = (@($conv.edition, $edition) | Where-Object { $_ }) -join ' · '
  if ($ed) { $cred += "<dt>Édition</dt><dd>$(Enc $ed)</dd>" }
  if ($lieu) { $cred += "<dt>Lieu</dt><dd>$(Enc $lieu)</dd>" }
  if ($dates) { $cred += "<dt>$(if ($multi) { 'Dates' } else { 'Date' })</dt><dd>$(Enc "$dates · $(CvNbJours $conv)")</dd>" }
  $cred += "<dt>Photographies</dt><dd>Gabin Spieser · $total images</dd>"

  # Les autres séries : d'abord les autres conventions, puis toutes les séries de concerts (en cartes, 10/12/2026)
  $liste = CvListe
  $cartes = @(foreach ($autre in $liste) { if ($autre.slug -ne $conv.slug) { Carte-Serie "../$($autre.slug)/" (CvImg $autre $autre.couverture) (CvTitre $autre) (CvLieu $autre) $P } }) + @(Cartes-Concerts '' $P)
  $voir = "<nav class=""serie-voir-aussi"" aria-labelledby=""voir-aussi-titre""><h2 id=""voir-aussi-titre"">Les autres séries</h2><ul class=""serie-autres"">$($cartes -join '')</ul></nav>"

  # Série suivante : la convention plus ancienne, sinon la première série de la page Séries (les conventions sont la dernière rubrique)
  $pos = [array]::IndexOf(@($liste | ForEach-Object { $_.slug }), $conv.slug)
  if ($pos -ge 0 -and $pos + 1 -lt $liste.Count) {
    $suiv = $liste[$pos + 1]; $nHref = "../$($suiv.slug)/"; $nNom = CvTitre $suiv; $nBase = (CvImg $suiv $suiv.couverture).base
  } else {
    $sl = $seriesOrder[0]; $nHref = "${P}series/$sl/"
    if ($sl -eq 'instantanes') { $nNom = 'Instantanés'; $nBase = (Img 'GAB09552-2').base } else { $nNom = $bySlug[$sl].nom; $nBase = (Img (CoverId $bySlug[$sl])).base }
  }
  $suite = "<nav class=""serie-suite"" aria-label=""Autres séries""><a class=""serie-retour"" href=""../""><span><span class=""serie-kicker"">← Retour</span><strong>Toutes les conventions</strong></span></a><a href=""$nHref""><img src=""$P$nBase-640.webp"" width=""96"" height=""120"" alt="""" loading=""lazy"" decoding=""async""><span><span class=""serie-kicker"">Série suivante →</span><strong>$(Enc $nNom)</strong></span></a></nav>"

  # Données structurées : l'événement (dates, lieu, site officiel) et un fil d'Ariane à 4 niveaux
  $evt = [ordered]@{ '@type' = 'ExhibitionEvent'; '@id' = "$url#evenement"; name = $titre; eventStatus = 'https://schema.org/EventScheduled'; eventAttendanceMode = 'https://schema.org/OfflineEventAttendanceMode' }
  if ($conv.presentation) { $evt.description = $conv.presentation }
  $evt.image = "$BASE/$(Largest (CvImg $conv $conv.couverture))"
  if (@($conv.jours).Count) { $evt.startDate = @($conv.jours)[0]; $evt.endDate = @($conv.jours)[-1] }
  if ($conv.lieu -or $conv.ville) {
    $loc = [ordered]@{ '@type' = 'Place'; name = $(if ($conv.lieu) { $lieu } else { $conv.ville }) }
    if ($conv.ville) { $loc.address = [ordered]@{ '@type' = 'PostalAddress'; addressLocality = $conv.ville; addressCountry = 'FR' } }
    $evt.location = $loc
  }
  $officiel = @($a.liens | Where-Object { $_.type -eq 'site' })[0]
  if ($officiel) { $evt.url = $officiel.url }
  $ariane = @(
    [ordered]@{ '@type' = 'ListItem'; position = 1; name = 'Accueil'; item = "$BASE/" },
    [ordered]@{ '@type' = 'ListItem'; position = 2; name = 'Séries'; item = "$BASE/series/" },
    [ordered]@{ '@type' = 'ListItem'; position = 3; name = 'Conventions'; item = "$BASE/series/conventions/" },
    [ordered]@{ '@type' = 'ListItem'; position = 4; name = $titre; item = $url })

  $opts = @{
    P = $P; Url = $url; Dossier = "series\conventions\$($conv.slug)"
    Cred = $cred; LiensTitre = 'En savoir plus'; VoirAussi = $voir; Suite = $suite
    About = @{ '@id' = "$url#evenement" }; Graphe = @($evt); Ariane = $ariane
    Partage = (Make-ShareFrom (CvOriginal $conv $ordre[0]) "convention-$($conv.slug)-1200x630.jpg")
    Css = (CvCss $P); Corps = 'page-conventions cv-page-detail'; Js = (CvJs $P)
    # Largeur du titre (en em) : sur la couverture, le titre est calculé pour tenir sur une ligne
    CssPlus = ".serie--convention .cv-couv{--nom-em:$((CvNomEm $titre).ToString('0.00', [Globalization.CultureInfo]::InvariantCulture))}"
  }
  Build-ScenePage $a $opts
}

# ======================= Liste des conventions =======================
function CvCarteImages($conv, [string]$P, [bool]$eager, [string]$sizes1, [string]$cls) {
  $x1 = CvImg $conv $conv.couverture; $p1 = CvPhoto $conv $conv.couverture
  $h = "<span class=""$cls-ecran""><span class=""cv-cadre"">$(ImgTagX $x1 $p1.alt $sizes1 $P $eager "$cls-img")</span><span class=""cv-coins"" aria-hidden=""true""></span></span>"
  if ($conv.seconde) {
    $x2 = CvImg $conv $conv.seconde
    $h += "<span class=""$cls-vignette""><span class=""cv-cadre"">$(ImgTagX $x2 '' '(max-width: 700px) 34vw, 14vw' $P $false "$cls-img")</span></span>"
  }
  $h
}
# Les photos de la vitrine d'une convention : la couverture, puis l'aperçu de chaque chapitre (sans doublon)
function CvVitrine($conv, [int]$n = 6) {
  $comp = Get-CvComposition $CV $conv
  $l = New-Object System.Collections.Generic.List[string]; $l.Add($conv.couverture)
  for ($j = 0; $j -lt $comp.Count; $j++) {
    $sc = $comp[$j]
    if (($sc.type -eq 'carton' -and $sc.categorie) -or $sc.type -eq 'affiche') {
      $v = if ($sc.vignette) { $sc.vignette } elseif ($sc.photo_couleur) { $sc.photo_couleur } else { CvPremiereApres $comp $j }
      if ($v -and -not $l.Contains($v)) { $l.Add($v) }
    }
  }
  , @($l | Select-Object -First $n)
}
function Build-CvIndex {
  $P = '../../'; $url = "$BASE/series/conventions/"
  $liste = CvListe
  $totalCv = 0; foreach ($conv in $liste) { $totalCv += CvNbPubliees $conv }
  $nbTxt = if ($liste.Count -gt 1) { "$($liste.Count) conventions" } else { '1 convention' }
  $premiere = $liste[0]
  # Totaux par chapitre, toutes conventions confondues
  $tot = [ordered]@{}; foreach ($cat in $CV.categories) { $tot[$cat.cle] = 0 }
  foreach ($conv in $liste) { $c = CvComptes $conv; foreach ($kc in @($c.Keys)) { $tot[$kc] += $c[$kc] } }
  $chips = ($CV.categories | Where-Object { $tot[$_.cle] -gt 0 } | ForEach-Object { "<li class=""cv-cpt cv-cpt--$($_.cle)""><span class=""cv-cpt-ja"" lang=""ja"" aria-hidden=""true"">$($_.ja)</span><span class=""cv-cpt-nom"">$(Enc $_.nom)</span><span class=""cv-cpt-n"">$($tot[$_.cle])</span></li>" }) -join ''

  $sb = New-Object Text.StringBuilder
  [void]$sb.Append("<main id=""contenu"" class=""cv cv--index"">")
  [void]$sb.Append("<nav class=""cv-fil"" aria-label=""Fil d’Ariane""><a href=""$P"">Accueil</a> / <a href=""${P}series/"">Séries</a> / <span aria-current=""page"">Conventions</span></nav>")
  # Écran-titre : le texte à gauche, une page de manga (6 cases) à droite, faite des photos de la dernière convention
  $vitrine = CvVitrine $premiere 6
  $koma = New-Object System.Collections.Generic.List[string]; $q = 0
  foreach ($id in $vitrine) { $q++; $sz = if ($q -eq 1) { '(max-width: 900px) 92vw, 34vw' } else { '(max-width: 900px) 30vw, 13vw' }; $im = ImgTagX (CvImg $premiere $id) '' $sz $P ($q -eq 1); if ($q -gt 1) { $im = $im.Replace('loading="lazy"', 'loading="eager"') }; $koma.Add("<span class=""cv-koma cv-koma--$q"">$im</span>") } # 10/12/2026 : les 6 cases sont visibles dès l'ouverture, elles se chargent tout de suite
  [void]$sb.Append("<header class=""cv-te""><div class=""cv-te-texte""><p class=""cv-hud""><span class=""cv-ja"" lang=""ja"" aria-hidden=""true"">コンベンション</span><span>Hors-série · $nbTxt · $totalCv photographies</span></p><h1 class=""cv-nom"">Conventions</h1><p class=""cv-accroche"">Ici, le public monte aussi sur scène. Scènes, cosplays, stands, invités : une série par convention.</p><ul class=""cv-compteurs"" aria-label=""Les quatre chapitres de chaque convention"">$chips</ul><a class=""cv-start"" href=""#cv-numeros""><span lang=""en"">Press start</span><span class=""caption-sr-only""> : choisir une convention</span><span class=""cv-fleche"" aria-hidden=""true""></span></a></div><a class=""cv-te-planche"" href=""./$($premiere.slug)/"" tabindex=""-1"" aria-hidden=""true"">$($koma -join '')<span class=""cv-te-onoma"" lang=""ja"">ワイワイ</span></a></header>")
  [void]$sb.Append("<section class=""cv-numeros"" id=""cv-numeros"" aria-labelledby=""cv-numeros-titre""><h2 id=""cv-numeros-titre"" class=""cv-section-titre""><span class=""cv-ja"" lang=""ja"" aria-hidden=""true"">セーブデータ</span><span>Choisir une convention</span></h2><ol class=""cv-cartes"">")
  foreach ($conv in $liste) {
    $num = CvNumero $conv
    $comptes = CvComptes $conv
    $cats = ($CV.categories | Where-Object { $comptes[$_.cle] -gt 0 } | ForEach-Object { "<span class=""cv-cpt cv-cpt--$($_.cle)""><span class=""cv-cpt-nom"">$(Enc $_.nom)</span><span class=""cv-cpt-n"">$($comptes[$_.cle])</span></span>" }) -join ''
    $infos = (@((CvLieu $conv), (CvDates $conv)) | Where-Object { $_ }) -join ' · '
    $hud = (@("N°$('{0:00}' -f $num)", (CvEdition $conv), (CvNbJours $conv), "$(CvNbPubliees $conv) photos") | Where-Object { $_ }) -join ' · '
    $affiches = @($conv.scenes | Where-Object { $_.type -eq 'affiche' -and $_.groupe })
    $bonus = if ($affiches.Count) { "<span class=""cv-carte-bonus""><span class=""cv-etoile"" aria-hidden=""true""></span><span>Bonus : $(Enc ((@($affiches | ForEach-Object { Get-CvNomGroupe $conv $_.groupe })) -join ', '))</span></span>" } else { '' }
    $x1 = CvImg $conv $conv.couverture; $p1 = CvPhoto $conv $conv.couverture
    $couv = "<span class=""cv-carte-couv""><span class=""cv-carte-mast""><span class=""cv-carte-no"">N°$('{0:00}' -f $num)</span><span class=""cv-carte-mja"" lang=""ja"" aria-hidden=""true"">コンベンション</span></span><span class=""cv-carte-photo"">$(ImgTagX $x1 $p1.alt '(max-width: 900px) 92vw, 52vw' $P $false 'cv-carte-img')<span class=""cv-coins"" aria-hidden=""true""></span></span><span class=""cv-carte-code"" aria-hidden=""true""></span></span>"
    [void]$sb.Append("<li class=""cv-carte""><a class=""cv-carte-lien"" href=""./$($conv.slug)/"" aria-labelledby=""cv-c-$($conv.slug)"">$couv<span class=""cv-carte-texte""><span class=""cv-hud"">$(Enc $hud)</span><h3 class=""cv-carte-nom"" id=""cv-c-$($conv.slug)"">$(Enc $conv.nom) <span class=""cv-annee"">$(Enc $conv.edition)</span></h3><span class=""cv-carte-infos"">$(Enc $infos)</span><span class=""cv-carte-accroche"">$(Enc $conv.accroche)</span><span class=""cv-compteurs"">$cats</span>$bonus<span class=""cv-cta"">Continuer<span class=""cv-fleche"" aria-hidden=""true""></span></span></span></a></li>")
  }
  [void]$sb.Append("<li class=""cv-carte cv-carte--vide""><a class=""cv-carte-lien"" href=""${P}contact.html""><span class=""cv-vide-ja"" lang=""ja"" aria-hidden=""true"">つづく</span><span class=""cv-vide-titre"">Emplacement libre</span><span class=""cv-vide-texte"">Votre convention, on en parle ?</span><span class=""cv-cta"">Nouvelle partie<span class=""cv-fleche"" aria-hidden=""true""></span></span></a></li>")
  [void]$sb.Append("</ol></section>")
  [void]$sb.Append("<nav class=""cv-suite cv-suite--index"" aria-label=""Autres pages""><a href=""${P}series/""><span class=""cv-fleche cv-fleche--g"" aria-hidden=""true""></span>Toutes les séries</a></nav></main>")

  $noms = ($liste | ForEach-Object { CvTitre $_ }) -join ', '
  $title = 'Conventions : scènes, cosplays, stands et invités | Gabin Spieser'
  $desc = "Les conventions photographiées par Gabin Spieser, une série par convention : scènes, cosplays, stands et invités. À voir : $noms."
  $graph = @([ordered]@{ '@type' = 'CollectionPage'; '@id' = "$url#page"; url = $url; name = $title; description = $desc; inLanguage = 'fr'; isPartOf = @{ '@id' = "$BASE/#site" }; publisher = @{ '@id' = $BUSINESS }
      hasPart = @($liste | ForEach-Object { @{ '@id' = "$BASE/series/conventions/$($_.slug)/#page" } }) },
    [ordered]@{ '@type' = 'BreadcrumbList'; itemListElement = @(
        [ordered]@{ '@type' = 'ListItem'; position = 1; name = 'Accueil'; item = "$BASE/" },
        [ordered]@{ '@type' = 'ListItem'; position = 2; name = 'Séries'; item = "$BASE/series/" },
        [ordered]@{ '@type' = 'ListItem'; position = 3; name = 'Conventions'; item = $url }) }) + @(Common-Graph)
  # Même image de partage que la page de la convention la plus récente (11/12/2026) : un seul fichier, pas de doublon
  $share = Make-ShareFrom (CvOriginal $premiere $premiere.couverture) "convention-$($premiere.slug)-1200x630.jpg"
  $seo = Seo $url $title $desc $share (CvPhoto $premiere $premiere.couverture).alt $graph
  $html = Page $P $title $desc 'live-site page-conventions cv-page-index' $seo $sb.ToString() (CvCss $P) (CvJs $P)
  if (-not $html.StartsWith('<!doctype html>') -or $html -match '\{\{[A-Z_]+\}\}') { throw 'Page des conventions mal assemblée' }
  $dir = Join-Path $Site 'series\conventions'; New-Item -ItemType Directory -Force $dir | Out-Null
  [IO.File]::WriteAllText((Join-Path $dir 'index.html'), $html, $utf8)
  $written.Add("series/conventions/index.html ($nbTxt)")
}

# ======================= Lien depuis la page Séries (appelé par kiosque.ps1) =======================
function Cv-SommaireLi([int]$num) {
  $liste = CvListe; if (-not $liste.Count) { return '' }
  $n = 0; foreach ($conv in $liste) { $n += CvNbPubliees $conv }
  "<li><a href=""./conventions/""><span class=""kq-som-num"">$('{0:00}' -f $num)</span><span class=""kq-som-nom"">Conventions</span><span class=""kq-som-titre"">Scènes, cosplays, stands, invités</span><span class=""kq-som-n"">$n <span class=""caption-sr-only"">photographies</span></span></a></li>"
}
function Cv-BandeauCss { ":is(.kq-couv,.kq-som-item,.kq-som-tranches i)[data-kq=""conventions""]{--g:#08090a;--d:#120b16;--h:#5ce1e6}" }
function Cv-Bandeau([string]$P, [int]$num, [bool]$eager = $false) {
  $liste = CvListe; if (-not $liste.Count) { return '' }
  $n = 0; foreach ($conv in $liste) { $n += CvNbPubliees $conv }
  $nbTxt = if ($liste.Count -gt 1) { "$($liste.Count) conventions" } else { '1 convention' }
  $noms = ($liste | Select-Object -First 3 | ForEach-Object { Enc (CvTitre $_) }) -join ' · '
  $premiere = $liste[0]
  "<article class=""kq-couv kq--conventions kq-bandeau"" data-kq=""conventions""><a class=""kq-lien"" href=""./conventions/"" aria-labelledby=""kq-t-conventions kq-s-conventions""><div class=""kq-bandeau-texte""><div class=""kq-tete""><span>Hors-série</span><span class=""kq-num"">N° $('{0:00}' -f $num)</span></div><p class=""kq-cv-ja"" lang=""ja"" aria-hidden=""true"">コンベンション</p><h2 class=""kq-nom"" id=""kq-t-conventions"">Conventions</h2><p class=""kq-titre"" id=""kq-s-conventions"">$CV_SOUS_TITRE</p><p class=""kq-lignes"">$nbTxt · $n photographies · $noms</p><span class=""kq-cta"">Voir les conventions <span aria-hidden=""true"">→</span></span></div><div class=""kq-cv-photos"">$(CvCarteImages $premiere $P $eager '(max-width: 700px) 92vw, 44vw' 'kq-cv')</div></a></article>"
}

# ======================= Tout construire (appelé par generer-pages.ps1, après le kiosque) =======================
function Build-Conventions {
  $liste = CvListe
  if (-not $liste.Count) { return }
  Build-CvIndex
  foreach ($conv in $liste) { Build-CvPage $conv }
}
