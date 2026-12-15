# Rajnee Tools · actualizador automático (Windows)
# Mira la última versión publicada en GitHub y, si es más nueva que la instalada,
# la descarga y la copia en tu carpeta de AddOns. No necesita WowUp.
#
# Instalar (una sola vez, desde PowerShell):
#   powershell -ExecutionPolicy Bypass -File "$HOME\Downloads\RajneeTools-update.ps1" -Install
# Eso lo copia a tu carpeta de usuario y crea una tarea programada que lo ejecuta
# al iniciar sesión y cada 30 minutos, oculta.
# Quitarlo:  powershell -ExecutionPolicy Bypass -File "$HOME\RajneeTools-update.ps1" -Uninstall

param(
  [switch]$Install,
  [switch]$Uninstall,
  [string]$AddOns = ""   # opcional: ruta de Interface\AddOns si no la encuentra sola
)

$ErrorActionPreference = "Stop"
$Repo     = "rajnee-raid/rajnee-tools"
$Name     = "RajneeTools"
$TaskName = "Rajnee Tools - actualizar"
$Home2    = Join-Path $env:USERPROFILE "RajneeTools-update.ps1"
$Log      = Join-Path $env:USERPROFILE "RajneeTools-update.log"
$Conf     = Join-Path $env:USERPROFILE "RajneeTools-update.path"

function Say($m) { $l = "{0:yyyy-MM-dd HH:mm}  {1}" -f (Get-Date), $m; Add-Content -Path $Log -Value $l; Write-Host $l }

if ($Uninstall) {
  Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
  Write-Host "Tarea quitada."
  exit 0
}

# --- dónde está la carpeta de AddOns
function Find-AddOns {
  if ($AddOns -and (Test-Path $AddOns)) { return $AddOns }
  if (Test-Path $Conf) { $p = (Get-Content $Conf -Raw).Trim(); if ($p -and (Test-Path $p)) { return $p } }
  $roots = @()
  foreach ($k in @("HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft", "HKLM:\SOFTWARE\Blizzard Entertainment\World of Warcraft")) {
    try { $ip = (Get-ItemProperty $k -ErrorAction Stop).InstallPath; if ($ip) { $roots += (Split-Path $ip.TrimEnd('\') -Parent); $roots += $ip } } catch {}
  }
  $roots += @("C:\Program Files (x86)\World of Warcraft", "C:\Program Files\World of Warcraft", "D:\World of Warcraft", "D:\Games\World of Warcraft", "E:\World of Warcraft")
  foreach ($r in ($roots | Select-Object -Unique)) {
    if (-not (Test-Path $r)) { continue }
    # primero donde ya esté instalado Rajnee Tools
    $hit = Get-ChildItem -Path $r -Directory -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName "Interface\AddOns" } | Where-Object { Test-Path (Join-Path $_ "$Name\$Name.toc") } | Select-Object -First 1
    if ($hit) { return $hit }
    $direct = Join-Path $r "Interface\AddOns"
    if (Test-Path (Join-Path $direct "$Name\$Name.toc")) { return $direct }
  }
  return $null
}

if ($Install) {
  $dest = Find-AddOns
  if (-not $dest) {
    $dest = Read-Host "No encuentro tu carpeta Interface\AddOns de WoW Forever. Pégala aquí (por ejemplo C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns)"
    if (-not (Test-Path $dest)) { Write-Host "Esa carpeta no existe."; exit 1 }
  }
  Set-Content -Path $Conf -Value $dest
  Copy-Item -Path $PSCommandPath -Destination $Home2 -Force
  $act = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Home2`""
  $t1 = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
  $t2 = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 30)
  $set = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
  Register-ScheduledTask -TaskName $TaskName -Action $act -Trigger @($t1, $t2) -Settings $set -Description "Actualiza el addon Rajnee Tools desde GitHub" -Force | Out-Null
  Write-Host "Listo. Carpeta: $dest"
  Write-Host "Se actualizará solo al iniciar sesión y cada 30 minutos. Registro: $Log"
  # primera comprobación ahora mismo
}

# --- comprobar y actualizar
try {
  $dest = Find-AddOns
  if (-not $dest) { Say "No encuentro la carpeta de AddOns. Ejecuta el script con -Install."; exit 1 }
  $toc = Join-Path $dest "$Name\$Name.toc"
  $local = "0"
  if (Test-Path $toc) { $m = Select-String -Path $toc -Pattern '^## Version:\s*(.+)$' | Select-Object -First 1; if ($m) { $local = $m.Matches[0].Groups[1].Value.Trim() } }
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers @{ "User-Agent" = "RajneeTools-updater" }
  $remote = ($rel.tag_name -replace '^v', '').Trim()
  if ([version]$remote -le [version]$local) { exit 0 }
  $asset = $rel.assets | Where-Object { $_.name -like "$Name-*.zip" } | Select-Object -First 1
  if (-not $asset) { Say "La versión $remote no trae zip."; exit 1 }
  $tmp = Join-Path $env:TEMP "RajneeTools-$remote"
  if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
  New-Item -ItemType Directory -Path $tmp | Out-Null
  $zip = Join-Path $tmp $asset.name
  Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing -Headers @{ "User-Agent" = "RajneeTools-updater" }
  Expand-Archive -Path $zip -DestinationPath $tmp -Force
  $src = Get-ChildItem -Path $tmp -Directory -Recurse | Where-Object { Test-Path (Join-Path $_.FullName "$Name.toc") } | Select-Object -First 1
  if (-not $src) { Say "El zip de $remote no tiene la carpeta $Name."; exit 1 }
  $target = Join-Path $dest $Name
  if (Test-Path $target) { Remove-Item $target -Recurse -Force }
  Copy-Item -Path $src.FullName -Destination $target -Recurse -Force
  Remove-Item $tmp -Recurse -Force
  Say "Rajnee Tools actualizado: $local -> $remote (haz /reload en el juego)"
} catch {
  Say ("Error: " + $_.Exception.Message)
  exit 1
}
