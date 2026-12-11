<#
  Écriture d'un JSON facile à relire et à modifier à la main (chargé par importer-convention.ps1).
  Règle : un objet ou une liste qui ne contient que des valeurs simples tient sur une ligne
  (ex. une photo, un lien) ; le reste est déplié, une entrée par ligne.
  Les accents et les caractères japonais restent lisibles (pas de é).
#>
function ConvertTo-JsonTexte($v) {
  if ($null -eq $v) { return 'null' }
  if ($v -is [bool]) { if ($v) { return 'true' } else { return 'false' } }
  if ($v -is [int] -or $v -is [long] -or $v -is [double] -or $v -is [decimal]) { return ([string]$v).Replace(',', '.') }
  $s = [string]$v
  $sb = New-Object Text.StringBuilder
  [void]$sb.Append('"')
  foreach ($ch in $s.ToCharArray()) {
    switch ($ch) {
      '"' { [void]$sb.Append('\"') }
      '\' { [void]$sb.Append('\\') }
      "`n" { [void]$sb.Append('\n') }
      "`r" { [void]$sb.Append('\r') }
      "`t" { [void]$sb.Append('\t') }
      default { if ([int]$ch -lt 32) { [void]$sb.Append(('\u{0:x4}' -f [int]$ch)) } else { [void]$sb.Append($ch) } }
    }
  }
  [void]$sb.Append('"')
  $sb.ToString()
}
function Test-JsonSimple($v) {
  if ($null -eq $v) { return $true }
  if ($v -is [string] -or $v -is [ValueType]) { return $true }
  $false
}
function Get-JsonPaires($v) {
  # La virgule devant @(...) empêche PowerShell de « déplier » une liste d'une seule paire au retour de la fonction.
  if ($v -is [System.Collections.IDictionary]) { return , @($v.Keys | ForEach-Object { , @($_, $v[$_]) }) }
  return , @($v.PSObject.Properties | ForEach-Object { , @($_.Name, $_.Value) })
}
function Test-JsonObjet($v) { ($v -is [System.Collections.IDictionary]) -or ($v -is [pscustomobject]) }
function Test-JsonPlat($v) {
  if (Test-JsonObjet $v) { foreach ($p in (Get-JsonPaires $v)) { $x = $p[1]; if (-not (Test-JsonSimple $x) -and -not (($x -is [array]) -and @($x | Where-Object { -not (Test-JsonSimple $_) }).Count -eq 0)) { return $false } }; return $true }
  if ($v -is [array]) { return @($v | Where-Object { -not (Test-JsonSimple $_) }).Count -eq 0 }
  $true
}
function Write-JsonLisible($v, [int]$niveau = 0) {
  $pad = '  ' * $niveau; $pad2 = '  ' * ($niveau + 1)
  if (Test-JsonSimple $v) { return (ConvertTo-JsonTexte $v) }
  if ($v -is [array]) {
    if ($v.Count -eq 0) { return '[]' }
    if (Test-JsonPlat $v) { return '[' + ((@($v) | ForEach-Object { ConvertTo-JsonTexte $_ }) -join ', ') + ']' }
    $items = @($v) | ForEach-Object { $pad2 + (Write-JsonLisible $_ ($niveau + 1)) }
    return "[`n" + ($items -join ",`n") + "`n$pad]"
  }
  $paires = Get-JsonPaires $v
  if ($paires.Count -eq 0) { return '{}' }
  if (Test-JsonPlat $v) {
    return '{ ' + (($paires | ForEach-Object { (ConvertTo-JsonTexte $_[0]) + ': ' + (Write-JsonLisible $_[1] 0) }) -join ', ') + ' }'
  }
  $lignes = $paires | ForEach-Object { $pad2 + (ConvertTo-JsonTexte $_[0]) + ': ' + (Write-JsonLisible $_[1] ($niveau + 1)) }
  "{`n" + ($lignes -join ",`n") + "`n$pad}"
}
