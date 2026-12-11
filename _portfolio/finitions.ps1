<#
  Finitions typographiques (10/12/2026), dans le texte visible des pages seulement (jamais dans les balises,
  les attributs, <head>, les scripts ni les styles). Sans effet visible sur grand écran ; sur téléphone, plus de
  coupures disgracieuses :
  - les noms composés (« Châlons-en-Champagne », « Game’in »… ) et les adresses électroniques ne se coupent plus
    en fin de ligne : ils sont entourés de <gs-insec> (white-space:nowrap dans ambiance.css). Une balise à part plutôt
    qu'un <span> : les anciennes feuilles stylent souvent « tous les span » d'un bloc (surtitres, questions, légendes) ;
  - un chiffre reste collé à son unité (« 58 photos », « 21 novembre ») ;
  - la ponctuation française double (: ; ! ? ») reste collée au mot qui la précède, et « reste collé au mot suivant ;
  - une année ne part pas seule à la ligne après un point médian (« Châlons-en-Champagne · 2026 ») ;
  - la flèche « -> » d'un lien ne part pas seule à la ligne ;
  - une espace est posée avant chaque <br> collé au texte : ainsi, quand le téléphone ignore ces retours à la ligne
    (ambiance.css), les mots ne se collent pas.
  Les lettres accentuées écrites en code (« Ch&#226;lons ») sont d'abord remises en clair dans le texte visible
  (les générateurs les écrivent ainsi ; le fichier est en UTF-8, le rendu ne change pas).
  Chaque passage repart de zéro (les repères posés la fois précédente sont retirés puis reposés) :
  le script peut être relancé autant de fois que voulu.
  Lancé automatiquement à la fin de generer-pages.ps1 ; pour les pages faites à la main :
  powershell -NoProfile -ExecutionPolicy Bypass -File _portfolio\finitions.ps1
#>
param([string]$Site = (Split-Path $PSScriptRoot -Parent), [string[]]$Pages)
$ErrorActionPreference = 'Stop'
$u8 = New-Object Text.UTF8Encoding($false)
if (-not $Pages) { $Pages = @(Get-ChildItem $Site -Recurse -Filter *.html | Where-Object { $_.FullName -notmatch '\\(_portfolio|archives|node_modules)\\' } | ForEach-Object FullName) }

$reJeton = New-Object Text.RegularExpressions.Regex('(<!--[\s\S]*?-->|<script\b[\s\S]*?</script>|<style\b[\s\S]*?</style>|<textarea\b[\s\S]*?</textarea>|<pre\b[\s\S]*?</pre>|<[^>]+>)')
# Nom composé : des lettres reliées par des traits d'union (au plus 28 signes), pas au milieu d'une adresse ou d'un mot
$ap = [string][char]0x2019   # apostrophe typographique (écrite ainsi : dans une chaîne PowerShell, elle ferme la chaîne)
$reCompose = New-Object Text.RegularExpressions.Regex(('(?<![\p{L}\p{N}§''@./_-])(?<!&[a-zA-Z]{2,8};)\p{L}[\p{L}§'']*(?:-\p{L}[\p{L}§'']*)+(?![\p{L}\p{N}§''_-])').Replace('§', $ap))
$reCourriel = New-Object Text.RegularExpressions.Regex('(?<![\w.+-])[\w.+-]+@[\w-]+(?:\.[\w-]+)+')
$reChiffre = New-Object Text.RegularExpressions.Regex('(?<=\d) (?=[\p{L}%€°])')
$rePonct = New-Object Text.RegularExpressions.Regex('(?<=\S) (?=[:;!?»])')
$reGuillemet = New-Object Text.RegularExpressions.Regex('« ')
# 10/12/2026 : le point reste collé au mot d'avant, mais l'année peut passer à la ligne (avant : « Champagne · 2026 » insécable,
# 27 signes d'un bloc qui sortaient des couvertures étroites du kiosque et passaient sous le code-barres). Reprend aussi l'ancienne forme.
# Même règle pour tous les points médians de séparation : jamais de ligne qui commence par « · ».
$reAnnee = New-Object Text.RegularExpressions.Regex('(?: |&#160;)·(?: |&#160;)')
# Lettre ou signe écrit en code numérique (&#226; ou &#xE2;)
$reEntite = New-Object Text.RegularExpressions.Regex('&#(?:x([0-9a-fA-F]+)|(\d+));')
$enClair = [Text.RegularExpressions.MatchEvaluator] {
  param($m)
  $n = if ($m.Groups[1].Success) { [Convert]::ToInt32($m.Groups[1].Value, 16) } else { [int]$m.Groups[2].Value }
  # On laisse en code : l'ASCII (dont < > &), l'espace insécable, le trait d'union conditionnel, les espaces et marques invisibles
  if ($n -le 160 -or $n -eq 173 -or ($n -ge 0x2000 -and $n -le 0x200F) -or ($n -ge 0x2028 -and $n -le 0x202F) -or $n -eq 0x2060 -or $n -eq 0xFEFF -or $n -gt 0xFFFF) { return $m.Value }
  [string][char]$n
}

# Blocs « flex » qui contiennent du texte direct : une balise y deviendrait un élément à part et casserait la ligne.
# Le texte y est donc d'abord entouré d'une seule balise (vérifié le 10/12/2026 : surtitres .live-kicker et questions <summary>).
$reSansRepere = New-Object Text.RegularExpressions.Regex('^<summary\b|class="[^"]*\blive-kicker\b')
$vides = @('area','base','br','col','embed','hr','img','input','link','meta','source','track','wbr','path','circle','rect','line','polyline','polygon','use','stop')

function Finir-Petit([string]$y) {
  $y = $reChiffre.Replace($y, '&#160;')
  $y = $rePonct.Replace($y, '&#160;')
  $y = $reAnnee.Replace($y, '&#160;· ')
  $reGuillemet.Replace($y, '«&#160;')
}

function Finir-Texte([string]$x, [bool]$sansRepere = $false) {
  if ($x -notmatch '\S') { return $x }
  $x = $reEntite.Replace($x, $enClair)
  if ($sansRepere) {
    # Bloc « flex » : le texte entier passe dans une seule balise <gs-ligne> (un seul élément, comme le texte nu),
    # et les repères se posent à l'intérieur sans casser la ligne
    if (-not ($reCompose.IsMatch($x) -or $reCourriel.IsMatch($x))) { return (Finir-Petit $x) }
    return '<gs-ligne>' + (Finir-Texte $x $false) + '</gs-ligne>'
  }
  # Repères insécables (le texte est découpé autour d'eux pour ne pas les repasser ensuite)
  $morceaux = New-Object Collections.Generic.List[object]
  $pos = 0
  $trouves = @($reCourriel.Matches($x)) + @($reCompose.Matches($x)) | Sort-Object Index
  foreach ($m in $trouves) {
    if ($m.Index -lt $pos) { continue }
    if ($m.Value.Length -gt 28 -and $m.Value -notmatch '@') { continue }
    $morceaux.Add(@($false, $x.Substring($pos, $m.Index - $pos)))
    $morceaux.Add(@($true, $m.Value))
    $pos = $m.Index + $m.Length
  }
  $morceaux.Add(@($false, $x.Substring($pos)))
  $sb = New-Object Text.StringBuilder
  foreach ($k in $morceaux) {
    if ($k[0]) { [void]$sb.Append('<gs-insec>').Append($k[1]).Append('</gs-insec>') }
    else { [void]$sb.Append((Finir-Petit $k[1])) }
  }
  $sb.ToString()
}

$nPages = 0
foreach ($f in $Pages) {
  $h = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
  $iBody = [regex]::Match($h, '<body\b[^>]*>')
  if (-not $iBody.Success) { continue }
  $debut = $iBody.Index + $iBody.Length
  # On repart de zéro : repères du passage précédent retirés (et ancienne forme <span class="insec"> du 10/12/2026)
  $corps = $h.Substring($debut) -replace '</?gs-(insec|ligne)>', ''
  $corps = [regex]::Replace($corps, '<span class="insec">([^<]*)</span>', '$1')
  $jetons = $reJeton.Split($corps)   # textes et balises en alternance (les balises sont gardées grâce aux parenthèses)
  $pile = New-Object Collections.Generic.List[string]   # éléments ouverts (pour connaître le parent d'un texte)
  for ($i = 0; $i -lt $jetons.Length; $i++) {
    $j = $jetons[$i]
    if ($j.StartsWith('<')) {
      $mo = [regex]::Match($j, '^<([a-zA-Z][\w-]*)')
      $mf = [regex]::Match($j, '^</([a-zA-Z][\w-]*)')
      if ($mf.Success) {
        $nom = $mf.Groups[1].Value.ToLower()
        for ($k = $pile.Count - 1; $k -ge 0; $k--) { if ($pile[$k] -match ('^<' + $nom + '\b')) { $pile.RemoveRange($k, $pile.Count - $k); break } }
      } elseif ($mo.Success -and -not $j.EndsWith('/>') -and $vides -notcontains $mo.Groups[1].Value.ToLower() -and -not $j.StartsWith('<script') -and -not $j.StartsWith('<style') -and -not $j.StartsWith('<textarea') -and -not $j.StartsWith('<pre')) {
        $pile.Add($j)
      }
      # espace avant un <br> collé au texte
      if ($j -match '^<br\s*/?>$' -and $i -gt 0 -and $jetons[$i - 1] -and $jetons[$i - 1] -match '\S$' -and -not $jetons[$i - 1].StartsWith('<')) { $jetons[$i - 1] += ' ' }
      # flèche d'un lien : l'espace qui la précède devient insécable
      if ($j -eq '<span aria-hidden="true">' -and $i + 1 -lt $jetons.Length -and $jetons[$i + 1] -match '^\s*(-&gt;|→|->)\s*$' -and $i -gt 0 -and $jetons[$i - 1] -match ' $' -and -not $jetons[$i - 1].StartsWith('<')) { $jetons[$i - 1] = $jetons[$i - 1].Substring(0, $jetons[$i - 1].Length - 1) + '&#160;' }
      continue
    }
    $parent = if ($pile.Count) { $pile[$pile.Count - 1] } else { '' }
    $jetons[$i] = Finir-Texte $j ($reSansRepere.IsMatch($parent))
  }
  $neuf = $h.Substring(0, $debut) + ($jetons -join '')
  if ($neuf -ne $h) { [IO.File]::WriteAllText($f, $neuf, $u8); $nPages++ }
}
"Finitions typographiques : $nPages page(s) modifiée(s) sur $($Pages.Count)."
