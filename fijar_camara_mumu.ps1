# fijar_camara_mumu.ps1 - Diagnostico de camara en MuMuPlayer 12 / 15 (MuMuNx)
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  InfinityLive - Inspeccion de Config MuMuPlayer 12/15" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

$vmDir = Get-ChildItem "C:\Program Files\Netease\MuMuPlayer\vms" -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $vmDir) {
    Write-Host "[ERROR] No se encontro carpeta vms en C:\Program Files\Netease\MuMuPlayer\vms" -ForegroundColor Red
    return
}

$cfgDir = Join-Path $vmDir.FullName "configs"
Write-Host "Instancia detectada: $($vmDir.Name)" -ForegroundColor Green
Write-Host "Carpeta configs: $cfgDir" -ForegroundColor Green
Write-Host ""

foreach ($name in @("customer_config.json", "extra_config.json", "shell_config.json")) {
    $p = Join-Path $cfgDir $name
    if (Test-Path $p) {
        Write-Host "=== $name ===" -ForegroundColor Yellow
        Get-Content -LiteralPath $p -Raw -Encoding UTF8
        Write-Host ""
    }
}

$vmCfg = Join-Path $cfgDir "vm_config.json"
if (Test-Path $vmCfg) {
    Write-Host "=== vm_config.json (filtrado por cam/video/capture/audio/device/EMEET/Infinity) ===" -ForegroundColor Yellow
    Select-String -Path $vmCfg -Pattern "cam|video|capture|emeet|integrated|infinity|vcam|webcam|media|mic" -CaseSensitive:$false |
        ForEach-Object { Write-Host ("  L{0}: {1}" -f $_.LineNumber, $_.Line.Trim()) }
}

Write-Host ""
Write-Host "=== Procesos de camara virtual InfinityLive activos ahora ===" -ForegroundColor Yellow
$proc = Get-Process -Name "*InfinityLive*","*python*" -ErrorAction SilentlyContinue
if ($proc) {
    $proc | Select-Object Name, Id | Format-Table -AutoSize
} else {
    Write-Host "  (Ninguno activo ahora mismo)"
}
