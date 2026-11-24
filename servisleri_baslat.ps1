# Akıllı Bitki - tüm servisleri başlatır (Windows, PowerShell)
#   1) Pixel_10 emülatörü (açık değilse)
#   2) Yapay zekâ sunucusu (FastAPI, port 8765)
#   3) adb reverse: emülatör/telefondaki 127.0.0.1:8765 -> bu bilgisayardaki sunucu
# Kullanım:  powershell -ExecutionPolicy Bypass -File .\servisleri_baslat.ps1

$ErrorActionPreference = 'Stop'

# BASLAT.bat'a iki kez tıklanırsa ikinci kopya çıkar (aksi hâlde iki ngrok açılıp
# aynı adres için çakışıyor: ERR_NGROK_6030).
$kilit = New-Object System.Threading.Mutex($false, 'AkilliBitkiBaslat')
if (-not $kilit.WaitOne(0)) { Write-Host 'Başlatıcı zaten çalışıyor; bu pencereyi kapatabilirsin.'; exit }
$root = $PSScriptRoot
$sdk  = 'C:\Android\Sdk'          # Türkçe karakter içermeyen SDK yolu
$adb  = "$sdk\platform-tools\adb.exe"
$env:ANDROID_SDK_ROOT = $sdk
$env:ANDROID_HOME     = $sdk
$env:ANDROID_USER_HOME = 'C:\AndroidData\.android'
$env:ANDROID_AVD_HOME  = 'C:\AndroidData\.android\avd'

# ngrok kontrolü için TLS 1.2 (Windows PowerShell 5.1 varsayılanı eski olabiliyor)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# 0) Mobil etkin nokta (ESP32 kartı ws://192.168.137.1:8000 adresine bunun üzerinden bağlanır).
#    Bilgisayar yeniden başlayınca kapanır; burada açılır.
try {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
    $baglanti = [Windows.Networking.Connectivity.NetworkInformation,Windows.Networking.Connectivity,ContentType=WindowsRuntime]::GetInternetConnectionProfile()
    $tm = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager,Windows.Networking.NetworkOperators,ContentType=WindowsRuntime]::CreateFromConnectionProfile($baglanti)
    if ($tm.TetheringOperationalState -ne 'On') {
        Write-Host 'Mobil etkin nokta açılıyor...'
        $is = $asTask.MakeGenericMethod([Windows.Networking.NetworkOperators.NetworkOperatorTetheringOperationResult]).Invoke($null, @($tm.StartTetheringAsync()))
        $is.Wait(20000) | Out-Null
    }
    Write-Host "Mobil etkin nokta: $($tm.TetheringOperationalState) ($($tm.GetCurrentAccessPointConfiguration().Ssid))"
} catch {
    Write-Host 'Mobil etkin nokta otomatik açılamadı: Ayarlar > Ağ ve İnternet > Mobil etkin nokta''dan aç.'
}

# 1) Emülatör
$cihaz = & $adb devices | Select-String 'device$'
if (-not $cihaz) {
    Write-Host 'Emülatör başlatılıyor (Pixel_10)...'
    # Emülatöre bilgisayarın o anki DNS sunucularını ver; yoksa bazı ağlarda (okul Wi-Fi'ı)
    # emülatör adres çözemiyor ve ngrok/Firebase'e ulaşamıyor.
    $dns = (Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object { $_.ServerAddresses -and $_.InterfaceAlias -notmatch 'Loopback|vEthernet' } | Select-Object -First 1).ServerAddresses -join ','
    $emuArg = @('-avd', 'Pixel_10'); if ($dns) { $emuArg += @('-dns-server', $dns) }
    Start-Process "$sdk\emulator\emulator.exe" -ArgumentList $emuArg
    & $adb wait-for-device
    do { Start-Sleep 2; $boot = (& $adb shell getprop sys.boot_completed).Trim() } until ($boot -eq '1')
}
Write-Host 'Emülatör hazır.'

# 2) Yapay zekâ sunucusu
$dinleyen = Get-NetTCPConnection -LocalPort 8765 -State Listen -ErrorAction SilentlyContinue
if (-not $dinleyen) {
    Write-Host 'Yapay zekâ sunucusu başlatılıyor (port 8765)...'
    Start-Process -FilePath "$root\ai_backend\venv\Scripts\python.exe" `
        -ArgumentList '-m', 'uvicorn', 'main:app', '--host', '0.0.0.0', '--port', '8765' `
        -WorkingDirectory "$root\ai_backend"
    Start-Sleep 5
}

# 2b) ESP32 WebSocket köprü sunucusu (port 8000). Kart ws://192.168.137.1:8000/ws/cihaz adresine bağlanır.
$espDinleyen = Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue
if (-not $espDinleyen) {
    Write-Host 'ESP32 sunucusu başlatılıyor (port 8000)...'
    Start-Process -FilePath "$root\ai_backend\venv\Scripts\python.exe" `
        -ArgumentList '-m', 'uvicorn', 'main:app', '--host', '0.0.0.0', '--port', '8000' `
        -WorkingDirectory "$root\esp_server"
    Start-Sleep 3
}

# 2c) ngrok: yapay zekâ sunucusunu (ESP köprüsü /esp/... dahil) internete açar.
#     Uygulama bu sabit adresi kullanır; farklı ağlardaki telefonlar da bağlanabilir.
$ngrokAdres = 'https://deodorize-thyself-poncho.ngrok-free.dev'
if (-not (Get-Process ngrok -ErrorAction SilentlyContinue)) {
    Write-Host 'ngrok başlatılıyor...'
    Start-Process -FilePath 'C:\ngrok\ngrok.exe' -ArgumentList 'http', '8765', "--url=$ngrokAdres" -WindowStyle Minimized
    Start-Sleep 4
}
try {
    Invoke-WebRequest "$ngrokAdres/" -Headers @{ 'ngrok-skip-browser-warning' = '1' } -TimeoutSec 10 -UseBasicParsing | Out-Null
    Write-Host "İnternet adresi çalışıyor: $ngrokAdres"
} catch {
    Write-Host 'ngrok adresi yanıt vermedi (internet bağlantısını kontrol et).'
}

# 3) Uygulama 127.0.0.1:8765 ve 127.0.0.1:8000 adreslerine gider; bunları bilgisayara yönlendir
#    (emülatör ve USB ile bağlı telefon aynı anda olabilir: her cihaza ayrı uygulanır)
$cihazlar = & $adb devices | Select-String '^(\S+)\s+device$' | ForEach-Object { $_.Matches[0].Groups[1].Value }
foreach ($c in $cihazlar) {
    & $adb -s $c reverse tcp:8765 tcp:8765 | Out-Null
    & $adb -s $c reverse tcp:8000 tcp:8000 | Out-Null
}
Write-Host "adb reverse tcp:8765 ve tcp:8000 açık: $($cihazlar -join ', ')"

try {
    Invoke-WebRequest http://127.0.0.1:8765/ -TimeoutSec 10 -UseBasicParsing | Out-Null
    Write-Host 'Sunucu çalışıyor: http://127.0.0.1:8765'
} catch {
    Write-Host 'Sunucu henüz yanıt vermedi; birkaç saniye sonra tekrar deneyin.'
}

# 4) Uygulamayı emülatörde aç
foreach ($c in $cihazlar) { & $adb -s $c shell am start -n com.example.akilli_bitki_app/.MainActivity | Out-Null }
Write-Host 'Akıllı Bitki uygulaması açıldı.'

# 5) ESP32 kartı bağlı mı? (kart, Mobil etkin noktaya bağlanınca birkaç saniyede gelir)
Start-Sleep 3
try {
    $kartlar = Invoke-RestMethod http://127.0.0.1:8000/cihazlar -TimeoutSec 5
    if ($kartlar.Count -gt 0) { Write-Host "ESP32 kartı bağlı: $($kartlar[0].cihazKimligi)" }
    else { Write-Host 'ESP32 kartı henüz bağlı değil: Mobil etkin nokta açık mı, kart elektrikte mi?' }
} catch {
    Write-Host 'ESP32 sunucusu henüz yanıt vermedi.'
}
