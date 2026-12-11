<#
  Conventions — règles communes (chargé par conventions-images.ps1 et conventions.ps1).

  1. L'ordre de rangement des photos (il donne les noms des fichiers WebP) :
     catégories dans l'ordre de "categories" (Scènes, Cosplays, Stand, Invité) ; dans une catégorie, d'abord les photos
     sans groupe, puis chaque groupe (sous-dossier) dans l'ordre où il apparaît ; dans un groupe, l'ordre de conventions.json.
     Une photo marquée "publier": false reste dans conventions.json mais n'est ni rangée, ni convertie, ni montrée
     (ex. les photos d'un groupe gardées pour une série à part).

  2. La composition de la page : la même mécanique que les séries d'artistes (une suite de « scènes », scenes.ps1).
     Dans conventions.json, "scenes" décrit la sélection avec des identifiants courts (ex. "SCENE/GIR-7").
     En plus des scènes des artistes (ouverture, texte, monumental, duo, trio, respiration, planche, final…) :
       { "type": "couverture", "photo": "SCENE/GIR-9", "panneaux": ["…", "…", "…"] }
           → la couverture façon magazine (grande photo, titre, dates, « à la une » avec 3 petites photos qui mènent
             à leur chapitre ; les panneaux sont des rappels de photos montrées plus loin, sans compter deux fois) ;
       { "type": "affiche", "groupe": "STARRYSKY", "photo": "…", "theme": "etoiles" }
           → l'affiche d'un groupe mis en avant (un groupe sur scène…) : grande photo, titre, décor du thème ;
             les scènes suivantes dont les photos sont de ce groupe prennent le même thème ;
       { "type": "carton", "categorie": "cosplays" }
           → le titre de chapitre de la catégorie (nom, mot japonais, nombre de photos, couleur et décor de la catégorie) ;
             "vignette" : la photo de ce chapitre dans le sommaire (sinon la première photo du chapitre) ;
       { "type": "planche", "reste": "scenes", "groupe": "STARRYSKY" }
           → une planche-contact compacte des photos de la catégorie qui ne sont pas déjà dans la sélection
             ("groupe" facultatif : "" = les photos sans groupe, un nom = ce groupe seulement, absent = toutes).
       { "type": "sommaire" }
           → le sommaire « choix du niveau » (la présentation, puis une ligne par chapitre et son aperçu) ; placé seul après la couverture s'il manque
             ("sommaire": false dans la convention pour ne pas en avoir).
     Une planche du reste d'au moins 6 photos devient un dossier fermé : un aperçu, le nombre de photos, « Ouvrir ».
     Sans "scenes" : la couverture magazine, le sommaire, puis pour chaque catégorie un carton et la planche
     de toutes ses photos. Une nouvelle convention a donc une page tout de suite, sans rien composer.
     Une photo oubliée n'est jamais perdue : elle rejoint une dernière planche (avec un avertissement).

  3. Les couleurs de chaque photo (bords, moyenne, couleur dominante) : même calcul que analyser-couleurs.ps1.
#>
function Get-CvCle($Cdata, [string]$id) {
  $top = $id.Split('/')[0].ToUpperInvariant()
  foreach ($cat in $Cdata.categories) { if ($cat.dossier.ToUpperInvariant() -eq $top) { return $cat.cle } }
  throw "Photo hors des dossiers de catégorie : $id"
}
function Get-CvGroupe([string]$id) { $parts = $id.Split('/'); if ($parts.Count -eq 3) { $parts[1] } else { '' } }
function Get-CvJour($conv, $photo) {
  if (-not $photo.prise) { return 0 }
  $d = $photo.prise.Substring(0, 10)
  [array]::IndexOf(@($conv.jours), $d) + 1
}
function Get-CvRangees($Cdata, $conv) {
  $liste = New-Object System.Collections.Generic.List[object]
  foreach ($cat in $Cdata.categories) {
    $dansCat = @($conv.photos | Where-Object { $_.publier -ne $false -and (Get-CvCle $Cdata $_.id) -eq $cat.cle })
    $groupes = New-Object System.Collections.Generic.List[string]
    $groupes.Add('')
    foreach ($ph in $dansCat) { $g = Get-CvGroupe $ph.id; if ($g -and -not $groupes.Contains($g)) { $groupes.Add($g) } }
    $n = 0
    foreach ($g in $groupes) {
      foreach ($ph in @($dansCat | Where-Object { (Get-CvGroupe $_.id) -eq $g })) {
        $n++
        $liste.Add([pscustomobject]@{ p = $ph; cle = $cat.cle; groupe = $g; n = $n; jour = (Get-CvJour $conv $ph) })
      }
    }
  }
  , $liste.ToArray()
}

# --- Composition : la liste des scènes, complétée (sommaire, cartons, planches du reste) ---
# Une planche du reste d'au moins $SEUIL_DOSSIER photos est rangée dans un dossier qui s'ouvre au clic
$SEUIL_DOSSIER = 6
function Get-CvNomGroupe($conv, [string]$g) { if ($conv.groupes -and $conv.groupes.$g) { $conv.groupes.$g } else { $g } }
function Get-CvComposition($Cdata, $conv) {
  $rangees = Get-CvRangees $Cdata $conv
  $parId = @{}; foreach ($r in $rangees) { $parId[$r.p.id] = $r }
  if ($conv.scenes) { $plan = @($conv.scenes) }
  else {
    $plan = New-Object System.Collections.Generic.List[object]
    $plan.Add([pscustomobject]@{ type = 'couverture'; photo = $(if ($conv.couverture) { $conv.couverture } else { $rangees[0].p.id }) })
    foreach ($cat in $Cdata.categories) {
      if (@($rangees | Where-Object { $_.cle -eq $cat.cle }).Count) { $plan.Add([pscustomobject]@{ type = 'carton'; categorie = $cat.cle }); $plan.Add([pscustomobject]@{ type = 'planche'; reste = $cat.cle }) }
    }
  }
  # 0. Le sommaire (choix du chapitre) : après la couverture (et la présentation), sauf s'il est déjà placé ou si "sommaire": false
  if ($conv.sommaire -ne $false -and -not @($plan | Where-Object { $_.type -eq 'sommaire' }).Count) {
    $liste0 = New-Object System.Collections.Generic.List[object]; foreach ($sc in $plan) { $liste0.Add($sc) }
    $apres = -1; for ($k = 0; $k -lt $liste0.Count; $k++) { if ($liste0[$k].type -in 'couverture', 'ouverture', 'texte') { $apres = $k } }
    $liste0.Insert($apres + 1, [pscustomobject]@{ type = 'sommaire' })
    $plan = $liste0.ToArray()
  }
  # 1. Les photos choisies à la main : chacune existe et n'est utilisée qu'une fois
  $pris = @{}
  foreach ($sc in $plan) {
    foreach ($id in @(@($sc.photo) + @($sc.photos) | Where-Object { $_ })) {
      if (-not $parId.ContainsKey($id)) { throw "Photo inconnue dans les scènes de $($conv.slug) : $id" }
      if ($pris.ContainsKey($id)) { throw "Photo utilisée deux fois dans les scènes de $($conv.slug) : $id" }
      $pris[$id] = $true
    }
    # Rappels (panneaux de la couverture, vignette du sommaire) : des photos publiées, qui peuvent être aussi ailleurs
    foreach ($id in @(@($sc.panneaux) + @($sc.vignette) | Where-Object { $_ })) {
      if (-not $parId.ContainsKey($id)) { throw "Photo inconnue ou non publiée (panneaux, vignette) dans $($conv.slug) : $id" }
    }
  }
  $choisies = @{} + $pris
  # 2. Cartons et planches du reste
  $sortie = New-Object System.Collections.Generic.List[object]
  foreach ($sc in $plan) {
    $h = [ordered]@{}; foreach ($pp in $sc.PSObject.Properties) { $h[$pp.Name] = $pp.Value }
    if ($h.type -eq 'carton' -and $h.categorie) {
      $cat = @($Cdata.categories | Where-Object { $_.cle -eq $h.categorie })[0]
      if (-not $cat) { throw "Catégorie inconnue dans les scènes de $($conv.slug) : $($h.categorie)" }
      $nb = @($rangees | Where-Object { $_.cle -eq $cat.cle }).Count
      if (-not $nb) { continue }
      if (-not $h.chapitre) { $h.chapitre = $cat.nom }
      if (-not $h.kicker) { $h.kicker = $cat.ja }
      if (-not $h.sous_titre) { $h.sous_titre = $(if ($nb -gt 1) { "$nb photographies" } else { '1 photographie' }) }
      if (-not $h.accent -and $cat.couleur) { $h.accent = $cat.couleur }
    }
    if ($h.type -eq 'planche' -and $h.reste) {
      $portee = @($rangees | Where-Object { $_.cle -eq $h.reste -and (-not $h.Contains('groupe') -or $_.groupe -eq $h.groupe) })
      $libres = @($portee | Where-Object { -not $pris.ContainsKey($_.p.id) })
      if (-not $libres.Count) { continue }
      foreach ($r in $libres) { $pris[$r.p.id] = $true }
      $h.photos = @($libres | ForEach-Object { $_.p.id })
      if (-not $h.variante) { $h.variante = 'compacte' }
      $h.hors_rail = $true
      $h.categorie = $h.reste
      # À partir de 6 photos, la planche devient un dossier fermé (la page reste courte ; on l'ouvre au clic)
      if (-not $h.Contains('dossier')) { $h.dossier = $libres.Count -ge $SEUIL_DOSSIER }
      # Titre de la planche : seulement s'il reste des photos après une sélection (sinon le carton suffit)
      if (-not $h.chapitre -and @($portee | Where-Object { $choisies.ContainsKey($_.p.id) }).Count) {
        $de = if ($h.Contains('groupe') -and $h.groupe) { " de $(Get-CvNomGroupe $conv $h.groupe)" } else { '' }
        $h.chapitre = if ($libres.Count -gt 1) { "Les $($libres.Count) autres photos$de" } else { "Une autre photo$de" }
      }
    }
    $sortie.Add([pscustomobject]$h)
  }
  # 3. Aucune photo perdue : les oubliées vont dans une dernière planche, avant le final
  $oublies = @($rangees | Where-Object { -not $pris.ContainsKey($_.p.id) })
  if ($oublies.Count) {
    Write-Warning "$($conv.slug) : $($oublies.Count) photo(s) absente(s) des scènes, ajoutée(s) à une dernière planche : $(($oublies | ForEach-Object { $_.p.id }) -join ', ')"
    $pl = [pscustomobject]@{ type = 'planche'; variante = 'compacte'; hors_rail = $true; dossier = ($oublies.Count -ge $SEUIL_DOSSIER); chapitre = $(if ($oublies.Count -gt 1) { "Les $($oublies.Count) autres photos" } else { 'Une autre photo' }); photos = @($oublies | ForEach-Object { $_.p.id }) }
    $fin = -1; for ($k = 0; $k -lt $sortie.Count; $k++) { if ($sortie[$k].type -eq 'final') { $fin = $k } }
    if ($fin -ge 0) { $sortie.Insert($fin, $pl) } else { $sortie.Add($pl) }
  }
  # 4. Un carton prend les couleurs de la photo qui le suit (le fond annonce le chapitre)
  for ($k = 0; $k -lt $sortie.Count; $k++) {
    $sc = $sortie[$k]
    if ($sc.type -ne 'carton' -or $sc.photo_couleur) { continue }
    for ($j = $k + 1; $j -lt $sortie.Count; $j++) {
      $suivante = @(@($sortie[$j].photo) + @($sortie[$j].photos) | Where-Object { $_ })
      if ($suivante.Count) { $sc | Add-Member -NotePropertyName photo_couleur -NotePropertyValue $suivante[0] -Force; break }
    }
  }
  , $sortie.ToArray()
}

# --- Couleurs d'une photo (même calcul que analyser-couleurs.ps1, écrit en C# pour aller vite) ---
function Get-CvCouleurs([string]$chemin) {
  if (-not ('CvAnalyse' -as [type])) {
    Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Collections.Generic;
public static class CvAnalyse {
  static int Arrondi(double v) { return (int)Math.Round(Math.Min(255.0, Math.Max(0.0, v)), MidpointRounding.ToEven); }
  static string Hex(double r, double g, double b) { return string.Format("#{0:x2}{1:x2}{2:x2}", Arrondi(r), Arrondi(g), Arrondi(b)); }
  static string Moyenne(Bitmap bmp, int x0, int y0, int x1, int y1) {
    double r = 0, g = 0, b = 0; int n = 0;
    for (int y = y0; y < y1; y++) for (int x = x0; x < x1; x++) { Color c = bmp.GetPixel(x, y); r += c.R; g += c.G; b += c.B; n++; }
    return Hex(r / n, g / n, b / n);
  }
  public static string[] Analyse(string chemin) {
    using (Image img = Image.FromFile(chemin)) {
      int W = 120, H = (int)Math.Round(120.0 * img.Height / img.Width, MidpointRounding.ToEven);
      using (Bitmap bmp = new Bitmap(W, H)) {
        using (Graphics gr = Graphics.FromImage(bmp)) { gr.InterpolationMode = InterpolationMode.HighQualityBilinear; gr.DrawImage(img, 0, 0, W, H); }
        int e = (int)Math.Round(Math.Max(2.0, W * 0.04), MidpointRounding.ToEven);
        string gauche = Moyenne(bmp, 0, 0, e, H), droite = Moyenne(bmp, W - e, 0, W, H), haut = Moyenne(bmp, 0, 0, W, e), bas = Moyenne(bmp, 0, H - e, W, H), moy = Moyenne(bmp, 0, 0, W, H);
        var tranches = new Dictionary<int, double[]>(); double lum = 0;
        for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
          Color c = bmp.GetPixel(x, y); lum += (0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B) / 255.0;
          double s = c.GetSaturation(), v = Math.Max(c.R, Math.Max(c.G, c.B)) / 255.0;
          if (s > 0.3 && v > 0.2) {
            int k = (int)Math.Round(c.GetHue() / 20.0, MidpointRounding.ToEven); double w = s * v;
            if (!tranches.ContainsKey(k)) tranches[k] = new double[4];
            double[] t = tranches[k]; t[0] += c.R * w; t[1] += c.G * w; t[2] += c.B * w; t[3] += w;
          }
        }
        string dom = null; double part = 0, max = -1;
        foreach (var t in tranches.Values) { if (t[3] > max) { max = t[3]; dom = Hex(t[0] / t[3], t[1] / t[3], t[2] / t[3]); part = Math.Round(t[3] / (W * H), 3); } }
        return new string[] { gauche, droite, haut, bas, moy, dom, part.ToString(System.Globalization.CultureInfo.InvariantCulture), Math.Round(lum / (W * H), 3).ToString(System.Globalization.CultureInfo.InvariantCulture) };
      }
    }
  }
}
'@
  }
  $r = [CvAnalyse]::Analyse($chemin)
  [ordered]@{ gauche = $r[0]; droite = $r[1]; haut = $r[2]; bas = $r[3]; moyenne = $r[4]; dominante = $r[5]
    part_vive = [double]::Parse($r[6], [Globalization.CultureInfo]::InvariantCulture); luminosite = [double]::Parse($r[7], [Globalization.CultureInfo]::InvariantCulture) }
}
