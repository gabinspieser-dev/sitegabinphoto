<#
  Conventions — étape 0 : préparer (ou mettre à jour) la fiche d'une convention dans conventions.json.

  Ranger d'abord les photos dans  <source>\<dossier de la convention>\<CATÉGORIE>\...
    CATÉGORIE = l'un des dossiers déclarés dans "categories" (SCENE, COSPLAYS, STAND, INVITES).
    Un sous-dossier (ex. SCENE\STARRYSKY) devient un groupe dans sa catégorie (titre réglable dans "groupes").

  Ce que fait le script :
    - ajoute chaque nouvelle photo (catégorie = dossier, date et heure = prise de vue EXIF) ;
    - ne modifie jamais une légende ou un texte alternatif déjà écrit ;
    - remplit "jours" à partir des dates de prise de vue s'il est vide ;
    - signale les photos décrites dans le fichier mais absentes du dossier, et les textes qui manquent.

  Lancer :
    powershell -NoProfile -ExecutionPolicy Bypass -File _portfolio\importer-convention.ps1 -Slug japan-mania-2027 -Dossier "Japan Mania 2027"
    (-Dossier n'est utile que la première fois ; -Textes fichier.tsv ajoute des textes : id<TAB>légende<TAB>texte alternatif)
#>
param(
  [Parameter(Mandatory = $true)][string]$Slug,
  [string]$Dossier = '',
  [string]$Textes = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
. (Join-Path $PSScriptRoot 'json-lisible.ps1')
$path = Join-Path $PSScriptRoot 'conventions.json'
$C = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
if ($Slug -notmatch '^[a-z0-9]+(-[a-z0-9]+)*$') { throw "Le slug ne doit contenir que des minuscules, des chiffres et des tirets : $Slug" }

$conv = @($C.conventions | Where-Object { $_.slug -eq $Slug })[0]
if (-not $conv) {
  if (-not $Dossier) { throw "Convention « $Slug » inconnue. Pour la créer, ajoutez -Dossier ""nom du dossier des photos""." }
  $conv = [pscustomobject][ordered]@{
    slug = $Slug; nom = ''; edition = ''; numero_edition = $null; dossier = $Dossier; lieu = ''; ville = ''
    jours = @(); couverture = ''; seconde = ''; accroche = ''; presentation = ''
    groupes = [pscustomobject]@{}; liens = @(); seo = [pscustomobject][ordered]@{ title = ''; description = '' }; photos = @()
  }
  $C.conventions = @($C.conventions) + $conv
  "Nouvelle convention créée : $Slug"
}
$racine = Join-Path $C.source $conv.dossier
if (-not (Test-Path -LiteralPath $racine)) { throw "Dossier des photos introuvable : $racine" }

# Dossier -> catégorie
# (attention : en PowerShell $cat et $C ne se confondent pas, mais $c et $C, si : ne jamais nommer une variable $c ici)
$cats = @{}; foreach ($cat in $C.categories) { $cats[$cat.dossier.ToUpperInvariant()] = $cat.cle }
$ordreCat = @{}; $k = 0; foreach ($cat in $C.categories) { $ordreCat[$cat.cle] = $k++ }

function Get-Prise([string]$file) {
  $img = [System.Drawing.Image]::FromFile($file)
  try {
    $raw = [Text.Encoding]::ASCII.GetString($img.GetPropertyItem(0x9003).Value).Trim([char]0)
    $d = [datetime]::ParseExact($raw, 'yyyy:MM:dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture)
    return $d.ToString('yyyy-MM-ddTHH:mm:ss')
  } catch { return '' } finally { $img.Dispose() }
}

$connues = @{}; foreach ($p in @($conv.photos)) { $connues[$p.id] = $p }
$surDisque = @{}
$nouvelles = New-Object System.Collections.Generic.List[object]
$ignorees = 0
foreach ($f in Get-ChildItem -LiteralPath $racine -Recurse -File | Where-Object { $_.Extension -match '^\.(jpe?g)$' }) {
  $rel = $f.FullName.Substring($racine.Length).TrimStart('\')
  $parts = $rel.Split('\')
  if ($parts.Count -lt 2 -or -not $cats.ContainsKey($parts[0].ToUpperInvariant())) { Write-Warning "Photo hors des dossiers de catégorie, ignorée : $rel"; $ignorees++; continue }
  if ($parts.Count -gt 3) { Write-Warning "Trop de sous-dossiers (un seul niveau de groupe possible), ignorée : $rel"; $ignorees++; continue }
  $id = ($rel.Substring(0, $rel.Length - $f.Extension.Length)) -replace '\\', '/'
  $surDisque[$id] = $true
  if ($parts.Count -eq 3) {
    $g = $parts[1]
    if (-not ($conv.groupes.PSObject.Properties.Name -contains $g)) { $conv.groupes | Add-Member -NotePropertyName $g -NotePropertyValue $g; "Nouveau groupe : $g (titre à régler dans ""groupes"")" }
  }
  if ($connues.ContainsKey($id)) { continue }
  $nouvelles.Add([pscustomobject][ordered]@{ id = $id; prise = (Get-Prise $f.FullName); legende = ''; alt = ''; _cat = $cats[$parts[0].ToUpperInvariant()]; _grp = $(if ($parts.Count -eq 3) { $parts[1] } else { '' }) })
}

# Nouvelles photos : par catégorie, puis groupe (photos sans groupe d'abord), puis heure de prise de vue
$tri = @($nouvelles | Sort-Object { $ordreCat[$_._cat] }, { if ($_._grp) { '1' + $_._grp } else { '0' } }, prise, id)
$ajout = @($tri | ForEach-Object { [pscustomobject][ordered]@{ id = $_.id; prise = $_.prise; legende = ''; alt = '' } })
$conv.photos = @(@($conv.photos) + $ajout)

# Textes fournis (id, légende, texte alternatif) : seulement là où rien n'est encore écrit
if ($Textes) {
  $n = 0
  foreach ($line in [IO.File]::ReadAllLines($Textes, [Text.Encoding]::UTF8)) {
    if (-not $line.Trim()) { continue }
    $t = $line.Split("`t"); if ($t.Count -lt 3) { Write-Warning "Ligne ignorée (3 colonnes attendues) : $line"; continue }
    $p = @($conv.photos | Where-Object { $_.id -eq $t[0] })[0]
    if (-not $p) { Write-Warning "Texte pour une photo inconnue : $($t[0])"; continue }
    if (-not $p.legende) { $p.legende = $t[1].Trim(); $n++ }
    if (-not $p.alt) { $p.alt = $t[2].Trim() }
  }
  "Textes ajoutés : $n"
}

# Jours de la convention, d'après les prises de vue
if (@($conv.jours).Count -eq 0) {
  $conv.jours = @($conv.photos | Where-Object { $_.prise } | ForEach-Object { $_.prise.Substring(0, 10) } | Sort-Object -Unique)
}

$manquantes = @($conv.photos | Where-Object { -not $surDisque.ContainsKey($_.id) })
$sansTexte = @($conv.photos | Where-Object { -not $_.alt -or -not $_.legende })
[IO.File]::WriteAllText($path, (Write-JsonLisible $C) + "`n", (New-Object Text.UTF8Encoding($false)))

"Convention $Slug : $(@($conv.photos).Count) photos ($($ajout.Count) nouvelles, $ignorees ignorées), jours : $(@($conv.jours) -join ', ')"
foreach ($m in $manquantes) { Write-Warning "Décrite mais absente du dossier : $($m.id)" }
if ($sansTexte.Count) { "À compléter : $($sansTexte.Count) photos sans légende ou sans texte alternatif" }
