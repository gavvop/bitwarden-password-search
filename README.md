# bitwarden-password-search

Script PowerShell che trova nel tuo vault Bitwarden **tutti gli account che usano una determinata password**, per esempio una password finita in un data breach che devi cambiare ovunque.

La ricerca del vault di Bitwarden non guarda dentro le password, e il report "Password riutilizzate" richiede Premium. Questo script usa la Bitwarden CLI ufficiale e fa il confronto in locale.

## Requisiti

- Windows con PowerShell 5.1 o PowerShell 7
- [Bitwarden CLI](https://bitwarden.com/download/) (`bw`), nel PATH oppure con `bw.exe` nella cartella da cui lanci lo script

  ```powershell
  winget install Bitwarden.CLI
  ```

## Uso

```powershell
.\Search-BitwardenPassword.ps1
```

1. Se non hai mai fatto il login con la CLI, lo script lancia `bw login`.
2. Ti chiede la master password. Hai 3 tentativi, poi lo script si interrompe.
3. Ti chiede la password da cercare.
4. Stampa gli elementi trovati e il totale:

```
eBay | mario@example.com | https://www.ebay.it
Amazon | mario@example.com | https://www.amazon.it

Totale record trovati: 2 su 412 elementi nel vault
```

Se Windows blocca l'esecuzione degli script:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

### Server europeo

Se il tuo account è su `vault.bitwarden.eu`, prima del primo login esegui:

```powershell
bw config server https://vault.bitwarden.eu
```

## Sicurezza

- La master password e la password da cercare vengono lette in modo nascosto (`Read-Host -AsSecureString`) e non finiscono nella cronologia della shell.
- La master password viene passata a `bw` tramite una variabile d'ambiente temporanea (`--passwordenv`), cancellata subito dopo ogni tentativo.
- Nessun export del vault su disco: i dati restano in memoria e lo script blocca il vault (`bw lock`) al termine.
- Il confronto è case-sensitive (`-ceq`).

## Note

- Viene mostrato solo il primo URL di ogni elemento.
- Elementi con URL `android://…@com.esempio.app/` sono login salvati dalle app Android: la parte finale identifica l'app.
