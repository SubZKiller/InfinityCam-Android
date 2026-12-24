# fijar_camara_mumu.ps1 - Diagnostico y configuracion de camara en MuMuPlayer 12
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  InfinityLive - Diagnostico y Fijado de Camara en MuMuPlayer" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "[1] Camaras detectadas en Windows:" -ForegroundColor Yellow
$cams = Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue |
    Where-Object { $_.PNPClass -in @("Camera", "Image") -or $_.Name -match "Camera|Webcam|InfinityLive|Iriun|Camo|OBS|Unity" } |
    Select-Object -ExpandProperty Name -Unique
if ($cams) {
    $cams | ForEach-Object { Write-Host "   - $_" }
} else {
    Write-Host "   (No se listaron camaras por WMI)"
}
Write-Host ""

Write-Host "[2] Buscando archivos de configuracion de MuMuPlayer..." -ForegroundColor Yellow
$roots = @(
    "C:\Program Files\Netease",
    "C:\Program Files (x86)\Netease",
    "D:\Program Files\Netease",
    "C:\MuMuPlayerGlobal-12.0",
    "D:\MuMuPlayerGlobal-12.0",
    "$env:LOCALAPPDATA\Netease",
    "$env:APPDATA\Netease",
    "$env:USERPROFILE\Documents\MuMuSharedFolder"
) | Where-Object { Test-Path $_ }

$configs = @()
foreach ($r in $roots) {
    $found = Get-ChildItem -Path $r -Recurse -Filter "*config*.json" -ErrorAction SilentlyContinue
    if ($found) { $configs += $found }
}

if ($configs.Count -eq 0) {
    Write-Host "[AVISO] No se encontraron archivos *config*.json de MuMu en las rutas tipicas." -ForegroundColor Red
    Write-Host "Buscando ubicacion de MuMuPlayer.exe en accesos directos..."
    $lnk = Get-ChildItem "$env:PUBLIC\Desktop","$env:USERPROFILE\Desktop","$env:ProgramData\Microsoft\Windows\Start Menu" -Recurse -Filter "*MuMu*.lnk" -ErrorAction SilentlyContinue | Select-Object -First 3
    if ($lnk) {
        $sh = New-Object -ComObject WScript.Shell
        foreach ($l in $lnk) {
            $t = $sh.CreateShortcut($l.FullName).TargetPath
            Write-Host "   Acceso directo: $($l.Name) -> $t"
        }
    }
    return
}

$hits = @()
foreach ($f in $configs) {
    $m = Select-String -Path $f.FullName -Pattern "camera" -CaseSensitive:$false -ErrorAction SilentlyContinue
    if ($m) {
        $hits += [PSCustomObject]@{ File = $f.FullName; Matches = $m }
        Write-Host ""
        Write-Host "Archivo: $($f.FullName)" -ForegroundColor Green
        foreach ($line in $m) {
            Write-Host ("   L{0}: {1}" -f $line.LineNumber, $line.Line.Trim())
        }
    }
}

if ($hits.Count -eq 0) {
    Write-Host "Se encontraron $($configs.Count) archivos config*.json, pero ninguno contiene la palabra 'camera':" -ForegroundColor Yellow
    $configs | ForEach-Object { Write-Host "   - $($_.FullName)" }
    return
}

Write-Host ""
$resp = Read-Host "Deseas intentar fijar 'InfinityLive Camera' en estos archivos? (S/N)"
if ($resp -notmatch "^[sSyY]") {
    Write-Host "Sin cambios. Copia la salida de arriba si necesitas ayuda." -ForegroundColor Cyan
    return
}

$mumuRunning = Get-Process -Name "*MuMu*","*Nemu*" -ErrorAction SilentlyContinue
if ($mumuRunning) {
    Write-Host "[AVISO] Cierra MuMuPlayer completamente antes de modificar su configuracion y vuelve a ejecutar este script." -ForegroundColor Red
    return
}

foreach ($h in $hits) {
    $path = $h.File
    $bak = "$path.bak"
    Copy-Item -LiteralPath $path -Destination $bak -Force
    $raw = Get-Content -LiteralPath $path -Raw -Encoding UTF8
    # Reemplaza valores de nombre de camara conocidos en JSON de MuMu sin romper estructura
    $updated = [regex]::Replace(
        $raw,
        '("(?:camera_name|capture_camera|camera_device|selected_camera|camera)"\s*:\s*")([^"]*)(")',
        '${1}InfinityLive Camera${3}',
        [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
    )
    if ($updated -ne $raw) {
        [System.IO.File]::WriteAllText($path, $updated, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "[OK] Actualizado: $path (respaldo en $bak)" -ForegroundColor Green
    } else {
        Write-Host "[INFO] Sin coincidencia exacta de clave en $path (puedes enviarme las lineas L* de arriba para ajustarlo)." -ForegroundColor Yellow
    }
}
Write-Host ""
Write-Host "Listo. Abre primero InfinityLive (En Vivo) y luego MuMuPlayer." -ForegroundColor Cyan
