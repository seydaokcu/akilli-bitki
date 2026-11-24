@echo off
rem Akilli Bitki - cift tikla: emulator + yapay zeka sunucusu + ESP32 sunucusu + uygulama
rem Bu dosya proje klasorunde de, masaustunde de calisir.
title Akilli Bitki baslatiliyor
chcp 65001 >nul

if exist "%~dp0servisleri_baslat.ps1" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0servisleri_baslat.ps1"
) else (
  rem Masaustundeki proje klasorunu bul (yolda Turkce karakter oldugu icin PowerShell'e buldurulur)
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$p = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Bitki-main (2)\Bitki-main\servisleri_baslat.ps1'; if (Test-Path -LiteralPath $p) { & $p } else { Write-Host ('Proje bulunamadi: ' + $p) }"
)

echo.
echo Hazir. Bu pencereyi kapatabilirsin (sunucular arka planda calismaya devam eder).
pause
