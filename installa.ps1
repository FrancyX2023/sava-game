# Installa o aggiorna Sava su Windows. Non servono account ne' permessi di amministratore.
# irm https://raw.githubusercontent.com/FrancyX2023/sava-game/main/installa.ps1 | iex
& {
  param([string]$Dove, [string]$Fonte = 'https://raw.githubusercontent.com/FrancyX2023/sava-game/5b79f922a55d59c77f4c7bcceb5ff0e168c62f3c', [switch]$SenzaIcona)
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'
  # INIZIO ELENCO
  $files = @(
    @{ nome = 'Sava.exe'; pezzi = 1; sha = 'c4591e09b025bc108e8f1abddd1ec934227df5c94b6e0baf3a47807054fd5b31' }
    @{ nome = 'Sava.pck'; pezzi = 10; sha = 'bfcc52006d6fed4c1911a4c78d881ccde1c4e705f6391049e68fd893e0cc5d2d' }
  )
  # FINE ELENCO
  if (-not $Dove) { $Dove = Join-Path $env:LOCALAPPDATA 'Programs\Sava' }
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
  New-Item -ItemType Directory -Force -Path $Dove | Out-Null
  $exe = Join-Path $Dove 'Sava.exe'
  # la fonte e' una versione precisa, non 'main': cosi' i pezzi non possono mai mescolarsi con quelli di prima
  $web = New-Object Net.WebClient
  try {
    # prima si scarica e si controlla tutto, poi si sostituisce
    foreach ($f in $files) {
      $nuovo = Join-Path $Dove ($f.nome + '.scaricamento')
      $fuori = [IO.File]::Create($nuovo)
      try {
        for ($i = 0; $i -lt $f.pezzi; $i++) {
          Write-Host ('Scarico {0}, pezzo {1} di {2}...' -f $f.nome, ($i + 1), $f.pezzi)
          $pezzo = "$nuovo.$i"
          for ($prova = 1; ; $prova++) {
            try { $web.DownloadFile(('{0}/pezzi/{1}.{2:00}' -f $Fonte, $f.nome, $i), $pezzo); break }
            catch { if ($prova -ge 4) { throw }; Write-Host 'La connessione e'' caduta, riprovo...'; Start-Sleep -Seconds 4 }
          }
          $dentro = [IO.File]::OpenRead($pezzo)
          try { $dentro.CopyTo($fuori) } finally { $dentro.Dispose() }
          Remove-Item $pezzo
        }
      } finally { $fuori.Dispose() }
      Write-Host "Controllo che $($f.nome) sia originale..."
      if ((Get-FileHash -Path $nuovo -Algorithm SHA256).Hash.ToLower() -ne $f.sha) { throw 'il file scaricato non e'' integro: riprova tra qualche minuto' }
    }
    # tutto scaricato e verificato: cancella DEFINITIVAMENTE la vecchia versione (exe, pacchetto e ogni file rimasto), poi mette la nuova
    Get-ChildItem -Path $Dove -File -Force | Where-Object { $_.Name -notlike '*.scaricamento*' } | ForEach-Object {
      try { Remove-Item $_.FullName -Force } catch { throw 'Sava e'' aperto: chiudilo e ripeti il comando' }
    }
    foreach ($f in $files) {
      Move-Item (Join-Path $Dove ($f.nome + '.scaricamento')) (Join-Path $Dove $f.nome)
    }
    $web.DownloadFile("$Fonte/CREDITI.txt", (Join-Path $Dove 'CREDITI.txt'))
    if (-not $SenzaIcona) {
      $l = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Sava.lnk'))
      $l.TargetPath = $exe; $l.WorkingDirectory = $Dove; $l.Save()
      Write-Host 'Fatto: trovi l''icona Sava sul desktop.'
    } else { Write-Host "Fatto: il gioco e' in $Dove" }
  } catch { Write-Host "Installazione non riuscita: $($_.Exception.Message)" -ForegroundColor Red }
  finally { $web.Dispose(); Get-ChildItem -Path $Dove -Filter '*.scaricamento*' | Remove-Item -Force }
} @args
