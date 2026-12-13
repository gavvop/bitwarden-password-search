<#
.SYNOPSIS
  Cerca nel vault Bitwarden tutti gli account che usano una determinata password.

.DESCRIPTION
  Usa la Bitwarden CLI (bw) per sbloccare il vault, scarica gli elementi e
  confronta la password di ogni login con quella indicata (confronto
  case-sensitive). Stampa nome, username e primo URL di ogni elemento trovato
  e un totale finale. Le password vengono lette in modo nascosto e non
  finiscono nella cronologia della shell.
#>

function Leggi-Segreto($prompt) {
  $s = Read-Host $prompt -AsSecureString
  [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))
}

# Cerca bw: prima nel PATH, poi nella cartella attuale
$bwCmd = Get-Command bw -ErrorAction SilentlyContinue | Select-Object -First 1
if ($bwCmd) {
  $bw = $bwCmd.Source
} elseif (Test-Path (Join-Path (Get-Location) "bw.exe")) {
  $bw = Join-Path (Get-Location) "bw.exe"
} else {
  Write-Host "Bitwarden CLI (bw) non trovata ne' nel PATH ne' nella cartella attuale." -ForegroundColor Red
  Write-Host "Scaricala da https://bitwarden.com/download/ (sezione Command Line Interface)"
  Write-Host "oppure installala con: winget install Bitwarden.CLI"
  exit 1
}

# Login solo se non l'hai ancora fatto
$status = (& $bw status | ConvertFrom-Json).status
if ($status -eq "unauthenticated") {
  & $bw login
  if ($LASTEXITCODE -ne 0) {
    Write-Host "Login non riuscito. Script interrotto." -ForegroundColor Red
    exit 1
  }
}

# Sblocca il vault (max 3 tentativi)
$maxTentativi = 3
$session = $null
for ($i = 1; $i -le $maxTentativi; $i++) {
  $env:BW_MASTER = Leggi-Segreto "Master password"
  $session = & $bw unlock --passwordenv BW_MASTER --raw 2>$null
  Remove-Item Env:BW_MASTER
  if ($LASTEXITCODE -eq 0 -and $session) { break }
  $session = $null
  Write-Host "Master password errata ($i/$maxTentativi)." -ForegroundColor Yellow
}
if (-not $session) {
  Write-Host "Sblocco del vault non riuscito. Script interrotto." -ForegroundColor Red
  exit 1
}
$env:BW_SESSION = $session

# Password da cercare
$pw = Leggi-Segreto "Password da cercare"

$items = & $bw list items | ConvertFrom-Json

$found = @($items | Where-Object { $_.login -and $_.login.password -ceq $pw })

$found | ForEach-Object {
  $uri = if ($_.login.uris) { $_.login.uris[0].uri } else { "-" }
  "{0} | {1} | {2}" -f $_.name, $_.login.username, $uri
}

Write-Host ""
Write-Host "Totale record trovati: $($found.Count) su $($items.Count) elementi nel vault"

# Pulizia
Remove-Variable pw, items, found, session
& $bw lock
Remove-Item Env:BW_SESSION
