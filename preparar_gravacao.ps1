# =============================================================================
#  Radar Orbital - prepara TUDO para a gravação do vídeo
#  Uso: clique duas vezes em PREPARAR_GRAVACAO.bat (ou rode este .ps1)
#
#  1. Liga o emulador Pixel_8 (se estiver desligado) e abre o app
#  2. Abre o Chrome numa janela nova com todas as abas da apresentação
#  3. Abre o projeto no Android Studio com os arquivos nas linhas certas
#     (instala o plugin Flutter/Dart se faltar e o Android Studio estiver fechado)
#  4. Mostra um resumo do que ficou pronto
# =============================================================================

$ErrorActionPreference = 'Continue'
$proj      = Split-Path -Parent $MyInvocation.MyCommand.Path
$sdk       = Join-Path $env:LOCALAPPDATA 'Android\sdk'
$adb       = Join-Path $sdk 'platform-tools\adb.exe'
$emulator  = Join-Path $sdk 'emulator\emulator.exe'
$studio    = 'C:\Program Files\Android\Android Studio\bin\studio64.exe'
$chrome    = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
$pkg       = 'br.edu.ifro.radarorbital.radar_orbital'
$avd       = 'Pixel_8'
$firebase  = 'https://console.firebase.google.com/project/radar-orbital-ifro-zowof'
$resumo    = New-Object System.Collections.Generic.List[string]

function Etapa($t) { Write-Host "`n==> $t" -ForegroundColor Cyan }
function Ok($t)    { Write-Host "    [OK] $t" -ForegroundColor Green;  $resumo.Add("[OK] $t") }
function Aviso($t) { Write-Host "    [!!] $t" -ForegroundColor Yellow; $resumo.Add("[!!] $t") }

# -----------------------------------------------------------------------------
Etapa 'Emulador Android (Pixel_8 com Google Play)'
$online = (& $adb devices) -match 'emulator-\d+\s+device'
if (-not $online) {
    Start-Process -FilePath $emulator -ArgumentList '-avd', $avd
    Write-Host '    Ligando o emulador... (pode levar 1 a 2 minutos)'
    & $adb wait-for-device | Out-Null
    $t = 0
    while (((& $adb shell getprop sys.boot_completed) -join '').Trim() -ne '1' -and $t -lt 100) {
        Start-Sleep -Seconds 3; $t++
    }
}
if (((& $adb shell getprop sys.boot_completed) -join '').Trim() -eq '1') {
    # Evita o tutorial de "caneta" do teclado aparecer no meio da gravação.
    & $adb shell settings put secure stylus_handwriting_enabled 0 | Out-Null
    Ok 'Emulador ligado'
} else {
    Aviso 'O emulador nao terminou de ligar. Abra pelo Android Studio > Device Manager.'
}

# -----------------------------------------------------------------------------
Etapa 'App Radar Orbital'
$instalado = (& $adb shell pm list packages $pkg) -join ''
if (-not $instalado) {
    $apk = Join-Path $proj 'build\app\outputs\flutter-apk\app-release.apk'
    if (Test-Path $apk) {
        Write-Host '    Instalando o app (release)...'
        & $adb install -r $apk | Out-Null
    } else {
        Aviso 'APK nao encontrado. Rode "flutter run" na pasta do projeto.'
    }
}
& $adb shell monkey -p $pkg -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
if ((& $adb shell pidof $pkg) -join '') { Ok 'App aberto no emulador' } else { Aviso 'Nao consegui abrir o app; toque no icone do radar no emulador.' }

# -----------------------------------------------------------------------------
Etapa 'Chrome com as abas da apresentacao'
$abas = @(
    "$firebase/messaging",                              # 1. Push (Bloco 3)
    "$firebase/firestore/databases/-default-/data",     # 2. Dados do diario (mostrar documentos)
    "$firebase/firestore/databases/-default-/rules",    # 3. Regras de seguranca
    "$firebase/authentication/users",                   # 4. Usuarios cadastrados
    'https://images-api.nasa.gov/search?q=apollo&media_type=image',  # 5. JSON cru da NASA
    ('file:///' + (Join-Path $proj 'COLA_APRESENTACAO.pdf').Replace('\', '/')),  # 6. Cola
    'https://studio.youtube.com'                        # 7. Upload depois de gravar
)
if (Test-Path $chrome) {
    Start-Process -FilePath $chrome -ArgumentList (@('--new-window') + $abas)
    Ok 'Chrome aberto com 7 abas (Messaging, Firestore, Regras, Usuarios, NASA JSON, Cola, YouTube)'
} else {
    Aviso 'Chrome nao encontrado.'
}

# -----------------------------------------------------------------------------
Etapa 'Android Studio com o codigo nas linhas da explicacao'
$cfg = Get-ChildItem (Join-Path $env:APPDATA 'Google') -Directory -Filter 'AndroidStudio*' -ErrorAction SilentlyContinue |
       Sort-Object Name | Select-Object -Last 1
$temPlugin = $cfg -and (Get-ChildItem (Join-Path $cfg.FullName 'plugins') -Directory -ErrorAction SilentlyContinue |
             Where-Object { $_.Name -match '^flutter' })
$studioAberto = [bool](Get-Process studio64 -ErrorAction SilentlyContinue)

if (-not $temPlugin) {
    if ($studioAberto) {
        Aviso 'Plugin Flutter/Dart ausente: FECHE o Android Studio e rode este script de novo (o codigo abriria sem cores).'
    } else {
        Write-Host '    Instalando plugins Flutter e Dart no Android Studio...'
        & $studio installPlugins io.flutter Dart 2>&1 | Out-Null
        Ok 'Plugins Flutter e Dart instalados'
    }
}

if (Test-Path $studio) {
    $studioAberto = [bool](Get-Process studio64 -ErrorAction SilentlyContinue)
    Start-Process -FilePath $studio -ArgumentList "`"$proj`""
    if (-not $studioAberto) {
        Write-Host '    Abrindo o Android Studio... (aguardando 40 s para carregar o projeto)'
        Start-Sleep -Seconds 40
    } else {
        Start-Sleep -Seconds 8
    }
    # Ordem: o ultimo aberto fica em foco (nasa_api_service.dart, linha 27).
    $arquivos = @(
        @{ f = 'lib\screens\home_shell.dart';           l = 47  },  # toque no push -> Meu Diario
        @{ f = 'lib\services\notification_service.dart'; l = 84  },  # onMessage / onMessageOpenedApp / getInitialMessage
        @{ f = 'lib\services\auth_service.dart';        l = 54  },  # erros do login em portugues
        @{ f = 'lib\services\firestore_service.dart';   l = 59  },  # CRUD (criar)
        @{ f = 'firestore.rules';                       l = 4   },  # regras por request.auth.uid
        @{ f = 'lib\models\nasa_item.dart';             l = 105 },  # JSON -> objetos (collection.items)
        @{ f = 'lib\services\nasa_api_service.dart';    l = 27  }   # GET na NASA (comeca aqui)
    )
    foreach ($a in $arquivos) {
        Start-Process -FilePath $studio -ArgumentList '--line', $a.l, "`"$(Join-Path $proj $a.f)`""
        Start-Sleep -Seconds 2
    }
    Ok 'Android Studio com 7 arquivos abertos (foco em nasa_api_service.dart, linha 27)'
} else {
    Aviso 'Android Studio nao encontrado.'
}

# -----------------------------------------------------------------------------
Write-Host "`n================ RESUMO ================" -ForegroundColor Cyan
$resumo | ForEach-Object { Write-Host "  $_" }
Write-Host @"

Antes de gravar, confira na mao:
  - No app: esteja DESLOGADO (tela de entrada) se for mostrar o cadastro.
  - Na aba Messaging: Criar campanha > Firebase Notifications >
      Titulo: Radar Orbital
      Texto:  Radar Orbital: retome uma descoberta da sua lista.
  - Desligue as notificacoes do Windows e feche o WhatsApp.
"@ -ForegroundColor Gray
