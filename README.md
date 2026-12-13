# bitwarden-password-search

A PowerShell script that finds **every account in your Bitwarden vault that uses a given password**, for example a password exposed in a data breach that you need to change everywhere.

Bitwarden's vault search does not look inside passwords, and the "Reused passwords" report requires Premium. This script uses the official Bitwarden CLI and does the comparison locally.

## Requirements

- Windows with PowerShell 5.1 or PowerShell 7
- [Bitwarden CLI](https://bitwarden.com/download/) (`bw`), either in your PATH or with `bw.exe` in the folder you run the script from

  ```powershell
  winget install Bitwarden.CLI
  ```

## Usage

```powershell
.\Search-BitwardenPassword.ps1
```

1. If you have never logged in with the CLI, the script runs `bw login`.
2. It asks for your master password. You get 3 attempts, then the script stops.
3. It asks for the password to search for.
4. It prints the matching items and a total:

```
eBay | john@example.com | https://www.ebay.com
Amazon | john@example.com | https://www.amazon.com

Total matches: 2 out of 412 items in the vault
```

If Windows blocks script execution:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

### EU server

If your account is hosted on `vault.bitwarden.eu`, run this before your first login:

```powershell
bw config server https://vault.bitwarden.eu
```

## Security

- The master password and the password to search for are read as hidden input (`Read-Host -AsSecureString`) and never end up in the shell history.
- The master password is passed to `bw` through a temporary environment variable (`--passwordenv`), which is removed right after each attempt.
- The vault is never exported to disk: data stays in memory, and the script locks the vault (`bw lock`) when it finishes.
- The comparison is case-sensitive (`-ceq`).

## Notes

- Only the first URL of each item is shown.
- Items with URLs like `android://…@com.example.app/` are logins saved by Android apps: the last part identifies the app.
