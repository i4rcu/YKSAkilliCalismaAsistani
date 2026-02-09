$ErrorActionPreference = 'Stop'

$root = Join-Path $PSScriptRoot '..\lib\Questions Templates'
$root = (Resolve-Path -LiteralPath $root).Path

function Repair-Utf8MojibakeIfNeeded([string]$s) {
  if ([string]::IsNullOrEmpty($s)) { return $s }

  # Typical mojibake when UTF-8 bytes were decoded as Windows-1252 and then saved as UTF-8.
  # Keep this ASCII-only for Windows PowerShell script parsing.
  $looksCorrupted = (
    $s.Contains([char]0x00C3) -or  # Ã
    $s.Contains([char]0x00C4) -or  # Ä
    $s.Contains([char]0x00C5) -or  # Å
    $s.Contains([char]0x00E2)      # â
  )
  if (-not $looksCorrupted) { return $s }

  try {
    $cp1252 = [System.Text.Encoding]::GetEncoding(1252)
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    return $utf8.GetString($cp1252.GetBytes($s))
  } catch {
    return $s
  }
}

function Reorder-QuestionObject([hashtable]$obj) {
  if ($null -eq $obj) { return $obj }

  $ordered = [ordered]@{}

  if ($obj.ContainsKey('text')) { $ordered['text'] = $obj['text'] }
  if ($obj.ContainsKey('explanation')) { $ordered['explanation'] = $obj['explanation'] }
  if ($obj.ContainsKey('options')) { $ordered['options'] = $obj['options'] }

  foreach ($key in $obj.Keys) {
    if ($key -in @('text', 'explanation', 'options')) { continue }
    $ordered[$key] = $obj[$key]
  }

  return $ordered
}

function To-OrderedDictionary($obj) {
  $dict = [ordered]@{}
  if ($null -eq $obj) { return $dict }

  # Convert PSCustomObject to an ordered dictionary using its property order.
  if ($obj -is [psobject] -and -not ($obj -is [string])) {
    foreach ($p in $obj.PSObject.Properties) {
      $dict[$p.Name] = $p.Value
    }
    return $dict
  }

  return $dict
}

function Reorder-QuestionPsObject($obj) {
  if ($null -eq $obj) { return $obj }
  $dict = To-OrderedDictionary $obj
  if ($dict.Count -eq 0) { return $obj }
  return (Reorder-QuestionObject $dict)
}

$files = Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.json'
$updatedCount = 0

foreach ($file in $files) {
  # Read as UTF-8 to avoid Windows PowerShell default ANSI decoding.
  $rawOnDisk = [System.IO.File]::ReadAllText($file.FullName, (New-Object System.Text.UTF8Encoding($false)))
  $raw = Repair-Utf8MojibakeIfNeeded $rawOnDisk

  $json = $raw | ConvertFrom-Json

  if ($json -is [System.Array]) {
    $updated = @()
    foreach ($item in $json) {
      $updated += (Reorder-QuestionPsObject $item)
    }
  } elseif ($json -is [psobject] -and -not ($json -is [string]) -and $json.PSObject.Properties.Count -gt 0) {
    $updated = Reorder-QuestionPsObject $json
  } else {
    $updated = $json
  }

  $out = $updated | ConvertTo-Json -Depth 100

  if ($out -ne $rawOnDisk) {
    [System.IO.File]::WriteAllText(
      $file.FullName,
      $out,
      (New-Object System.Text.UTF8Encoding($false))
    )
    $updatedCount++
  }
}

Write-Output "Done. Updated $updatedCount / $($files.Count) file(s) under: $root"