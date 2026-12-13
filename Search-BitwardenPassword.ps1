<#
.SYNOPSIS
  Finds every item in your Bitwarden vault that uses a given password.

.DESCRIPTION
  Uses the Bitwarden CLI (bw) to unlock the vault, fetches all items and
  compares each login's password with the one you enter (case-sensitive
  comparison). Prints the name, username and first URL of every match,
  followed by a total. Passwords are read as hidden input and never end up
  in the shell history.
#>

function Read-Secret($prompt) {
  $s = Read-Host $prompt -AsSecureString
  [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))
}

# Locate bw: first in PATH, then in the current folder
$bwCmd = Get-Command bw -ErrorAction SilentlyContinue | Select-Object -First 1
if ($bwCmd) {
  $bw = $bwCmd.Source
} elseif (Test-Path (Join-Path (Get-Location) "bw.exe")) {
  $bw = Join-Path (Get-Location) "bw.exe"
} else {
  Write-Host "Bitwarden CLI (bw) not found in PATH or in the current folder." -ForegroundColor Red
  Write-Host "Download it from https://bitwarden.com/download/ (Command Line Interface section)"
  Write-Host "or install it with: winget install Bitwarden.CLI"
  exit 1
}

# Log in only if not already logged in
$status = (& $bw status | ConvertFrom-Json).status
if ($status -eq "unauthenticated") {
  & $bw login
  if ($LASTEXITCODE -ne 0) {
    Write-Host "Login failed. Aborting." -ForegroundColor Red
    exit 1
  }
}

# Unlock the vault (max 3 attempts)
$maxAttempts = 3
$session = $null
for ($i = 1; $i -le $maxAttempts; $i++) {
  $env:BW_MASTER = Read-Secret "Master password"
  $session = & $bw unlock --passwordenv BW_MASTER --raw 2>$null
  Remove-Item Env:BW_MASTER
  if ($LASTEXITCODE -eq 0 -and $session) { break }
  $session = $null
  Write-Host "Wrong master password ($i/$maxAttempts)." -ForegroundColor Yellow
}
if (-not $session) {
  Write-Host "Could not unlock the vault. Aborting." -ForegroundColor Red
  exit 1
}
$env:BW_SESSION = $session

# Password to search for
$pw = Read-Secret "Password to search for"

$items = & $bw list items | ConvertFrom-Json

$found = @($items | Where-Object { $_.login -and $_.login.password -ceq $pw })

$found | ForEach-Object {
  $uri = if ($_.login.uris) { $_.login.uris[0].uri } else { "-" }
  "{0} | {1} | {2}" -f $_.name, $_.login.username, $uri
}

Write-Host ""
Write-Host "Total matches: $($found.Count) out of $($items.Count) items in the vault"

# Cleanup
Remove-Variable pw, items, found, session
& $bw lock
Remove-Item Env:BW_SESSION
