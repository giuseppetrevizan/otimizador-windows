# ============================================================
#  Otimizador do Windows
#  Analisa o computador e mostra, em uma janela, tudo o que pode ser
#  removido, desativado ou limpo, além de um diagnóstico de hardware,
#  segurança e atualizações. Nada é alterado sem você marcar o item
#  e confirmar.
#
#  Executar pelo Otimizador.cmd (pede administrador sozinho).
#  Windows PowerShell 5.1 + Windows Forms. Arquivo em UTF-8 com BOM.
#
#  Parâmetros:
#    -LimpezaAutomatica   tarefa agendada de limpeza mensal (sem janela, como SYSTEM)
#    -Selecao <arq.json>  abre a janela já com os itens do arquivo marcados
#    -Selecao <arq.json> -Silencioso [-Resumo]
#                         aplica a seleção sem janela (tarefa "Seguir seleção
#                         da rede" ou atalho .cmd); -Resumo mostra o resultado
#
#  Também é distribuído como Otimizador.exe (gerado com PS2EXE nos
#  Releases do GitHub).
#
#  Copyright (C) 2026 Giuseppe Trevizan
#  SPDX-License-Identifier: GPL-3.0-only
#  https://github.com/giuseppetrevizan/otimizador-windows
# ============================================================
param(
    [switch]$LimpezaAutomatica,
    [string]$Selecao,
    [switch]$Silencioso,
    [switch]$Resumo
)

# Nomes que já existem antes do Otimizador definir os seus: o trabalhador em
# segundo plano recebe só as funções e variáveis criadas por este script.
$script:FuncsIniciais = @(Get-ChildItem -Path function: | ForEach-Object { $_.Name })
$script:VarsIniciais = @(Get-Variable -Scope Script | ForEach-Object { $_.Name })

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName Microsoft.VisualBasic
# Estilo visual moderno: também necessário para a barra de progresso animada
[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------- Tela de abertura ----------
# Aparece logo ao abrir (antes de carregar o resto) e some quando a janela
# principal é exibida. Não aparece nos modos sem janela.
$script:Abertura = $null
$script:LblAbertura = $null

# Versão do Otimizador.exe ("0.5.5"); vazia na versão em script.
# Ícone: o embutido no Otimizador.exe ou, no .ps1, o assets\otimizador.ico.
$script:VersaoApp = ''
$script:IconeApp = $null
try {
    $exeVersao = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
    if ([System.IO.Path]::GetFileNameWithoutExtension($exeVersao) -notmatch '^(powershell|pwsh)$') {
        $v = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($exeVersao).FileVersion
        if ($v) { $script:VersaoApp = $v -replace '\.0$', '' }
        $script:IconeApp = [System.Drawing.Icon]::ExtractAssociatedIcon($exeVersao)
    } elseif ($PSScriptRoot) {
        $arqIcone = Join-Path $PSScriptRoot 'assets\otimizador.ico'
        if (Test-Path -LiteralPath $arqIcone) { $script:IconeApp = New-Object System.Drawing.Icon($arqIcone) }
    }
} catch { }

function Mostrar-Abertura {
    $versao = 'versão em script'
    if ($script:VersaoApp) { $versao = 'versão ' + $script:VersaoApp }
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Otimizador do Windows'
    if ($script:IconeApp) { $f.Icon = $script:IconeApp }
    $f.FormBorderStyle = 'None'
    $f.StartPosition = 'CenterScreen'
    $f.Size = New-Object System.Drawing.Size(500, 250)
    $f.BackColor = [System.Drawing.Color]::FromArgb(28, 44, 70)
    $f.ShowInTaskbar = $true
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9)

    $faixa = New-Object System.Windows.Forms.Panel
    $faixa.Dock = 'Top'
    $faixa.Height = 5
    $faixa.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 215)

    # Logotipo desenhado: um medidor (velocímetro) com o ponteiro no alto
    $logo = New-Object System.Windows.Forms.Panel
    $logo.Location = New-Object System.Drawing.Point(36, 56)
    $logo.Size = New-Object System.Drawing.Size(76, 76)
    $logo.Add_Paint({
        param($s, $e)
        $g = $e.Graphics
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $fundo = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(60, 82, 115), 8)
        $arco = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(0, 150, 255), 8)
        $arco.StartCap = 'Round'; $arco.EndCap = 'Round'
        $ponteiro = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 5)
        $ponteiro.StartCap = 'Round'; $ponteiro.EndCap = 'Round'
        $ret = New-Object System.Drawing.Rectangle(8, 8, 60, 60)
        $g.DrawArc($fundo, $ret, 135, 270)
        $g.DrawArc($arco, $ret, 135, 200)
        $g.DrawLine($ponteiro, 38, 38, 56, 22)
        $g.FillEllipse([System.Drawing.Brushes]::White, 32, 32, 12, 12)
        $fundo.Dispose(); $arco.Dispose(); $ponteiro.Dispose()
    })

    $titulo = New-Object System.Windows.Forms.Label
    $titulo.Text = 'Otimizador do Windows'
    $titulo.Font = New-Object System.Drawing.Font('Segoe UI', 20, [System.Drawing.FontStyle]::Bold)
    $titulo.ForeColor = [System.Drawing.Color]::White
    $titulo.Location = New-Object System.Drawing.Point(128, 58)
    $titulo.AutoSize = $true

    $sub = New-Object System.Windows.Forms.Label
    $sub.Text = 'Diagnóstico e limpeza do Windows 10 e 11'
    $sub.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $sub.ForeColor = [System.Drawing.Color]::FromArgb(200, 210, 225)
    $sub.Location = New-Object System.Drawing.Point(131, 100)
    $sub.AutoSize = $true

    $script:LblAbertura = New-Object System.Windows.Forms.Label
    $script:LblAbertura.Text = 'Carregando...'
    $script:LblAbertura.ForeColor = [System.Drawing.Color]::FromArgb(160, 175, 195)
    $script:LblAbertura.Location = New-Object System.Drawing.Point(38, 206)
    $script:LblAbertura.AutoSize = $true

    $lblVersao = New-Object System.Windows.Forms.Label
    $lblVersao.Text = $versao
    $lblVersao.ForeColor = [System.Drawing.Color]::FromArgb(120, 138, 165)
    $lblVersao.AutoSize = $false
    $lblVersao.TextAlign = 'MiddleRight'
    $lblVersao.Size = New-Object System.Drawing.Size(200, 20)
    $lblVersao.Location = New-Object System.Drawing.Point(264, 204)

    $f.Controls.AddRange(@($faixa, $logo, $titulo, $sub, $script:LblAbertura, $lblVersao))
    $f.Show()
    $f.Activate()
    $f.Refresh()
    $script:Abertura = $f
}

function Status-Abertura([string]$texto) {
    if (-not $script:Abertura) { return }
    $script:LblAbertura.Text = $texto
    $script:Abertura.Refresh()
    [System.Windows.Forms.Application]::DoEvents()
}

function Fechar-Abertura {
    if (-not $script:Abertura) { return }
    $script:Abertura.Close()
    $script:Abertura.Dispose()
    $script:Abertura = $null
    $script:LblAbertura = $null
}

if (-not $LimpezaAutomatica -and -not $Silencioso) {
    try { Mostrar-Abertura } catch { $script:Abertura = $null }
}
Status-Abertura 'Carregando componentes...'
Add-Type -Name Janela -Namespace Otimizador -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@

# Esconde a janela preta do console no .ps1 (o Otimizador.exe já abre sem ela)
if (-not $LimpezaAutomatica -and -not $Silencioso) {
    [Otimizador.Janela]::ShowWindow([Otimizador.Janela]::GetConsoleWindow(), 0) | Out-Null
}

$TituloApp = 'Otimizador do Windows'
# Rodando como Otimizador.exe (PS2EXE) ou como script .ps1?
$ExeAtual = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$ModoExe = ([System.IO.Path]::GetFileNameWithoutExtension($ExeAtual) -notmatch '^(powershell|pwsh)$')
$PastaApp = $PSScriptRoot
if (-not $PastaApp -and $MyInvocation.MyCommand.Path) { $PastaApp = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $PastaApp -and $ModoExe) { $PastaApp = Split-Path -Parent $ExeAtual }
if (-not $PastaApp) { $PastaApp = (Get-Location).Path }
$Sys32 = Join-Path $env:SystemRoot 'System32'
$PowerCfg = Join-Path $Sys32 'powercfg.exe'
$RegexGuid = '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'
$GuidAltoDesempenho = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$GuidEquilibrado = '381b4222-f694-41f0-9685-ff5bb260df2e'
$TarefaPasta = '\Otimizador\'
$TarefaNome = 'Limpeza mensal'
$TarefaRede = 'Seguir selecao da rede'
$TarefaAviso = 'Aviso da limpeza'
$ClsidMenuClassico = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
$BuildWindows = [Environment]::OSVersion.Version.Build
# Notificação do Windows (toast). Usa o identificador do Windows PowerShell, que
# existe em todo Windows 10/11, para não precisar registrar um app próprio.
$CodigoNotificacao = @'
param([string]$Titulo, [string]$Texto)
try {
    $null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
    $null = [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
    $e = [System.Security.SecurityElement]
    $xml = [Windows.Data.Xml.Dom.XmlDocument]::new()
    $xml.LoadXml(('<toast><visual><binding template="ToastGeneric"><text>{0}</text><text>{1}</text></binding></visual></toast>' -f $e::Escape($Titulo), $e::Escape($Texto)))
    $aviso = [Windows.UI.Notifications.ToastNotification]::new($xml)
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe').Show($aviso)
} catch { }
'@
$ChaveOtimizador = 'HKLM:\SOFTWARE\Otimizador'
$script:Silencioso = $false
$OrdemAplicacao = @('Ajustes', 'Servicos', 'Tarefas', 'Inicializacao', 'Apps', 'Programas', 'Limpeza', 'Arquivos')
$TitulosPadrao = @{
    Apps = 'Apps pré-instalados'; Programas = 'Programas instalados'; Inicializacao = 'Inicialização'
    Servicos = 'Serviços'; Tarefas = 'Tarefas agendadas'; Ajustes = 'Privacidade e ajustes'
    Limpeza = 'Limpeza de disco'; Arquivos = 'Arquivos grandes'
}
$AcaoLixeira = 'Mover p/ Lixeira'
$AcaoExcluir = 'Excluir definitivamente'
$AcaoRemoverEntrada = 'Remover entrada'
$AcaoRemoverLista = 'Remover da lista'
$script:LogArq = $null
$script:Diag = @{ TipoDiscoSistema = '?'; Notebook = $false; PathFaltando = @() }

$CorOk     = [System.Drawing.Color]::FromArgb(0, 120, 60)
$CorAviso  = [System.Drawing.Color]::FromArgb(190, 110, 0)
$CorRuim   = [System.Drawing.Color]::FromArgb(180, 30, 30)
$CorTexto  = [System.Drawing.Color]::FromArgb(30, 30, 30)
$CorSuave  = [System.Drawing.Color]::FromArgb(110, 110, 110)
$CorTitulo = [System.Drawing.Color]::FromArgb(28, 44, 70)
$CorFundoCuidado = [System.Drawing.Color]::FromArgb(255, 243, 243)
$CorFundoFeito   = [System.Drawing.Color]::FromArgb(242, 248, 244)

# Pastas que o PATH do sistema precisa ter (padrão do Windows)
$PathPadrao = @(
    '%SystemRoot%\system32',
    '%SystemRoot%',
    '%SystemRoot%\System32\Wbem',
    '%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\'
)

# Perfis de marcação: chave, texto no menu
$PerfisMarcacao = @(
    @('Recomendado', 'Recomendado (padrão)'),
    @('Basico',      'Básico (só o mais seguro)'),
    @('Loja',        'PC de caixa / loja'),
    @('Completo',    'Completo (máximo)')
)

# ============================================================
#  CATÁLOGOS
# ============================================================

# --- Apps da Microsoft Store: padrão, nome, descrição, nível ---
# Nível: Recomendado (seguro remover) | Opcional (depende do uso) | Cuidado (pode fazer falta)
$CatalogoApps = @(
    @('Microsoft.BingNews',                      'Notícias (Microsoft Start)',     'Feed de notícias da Microsoft.',                                  'Recomendado'),
    @('Microsoft.BingWeather',                   'Clima',                          'App de previsão do tempo.',                                       'Recomendado'),
    @('Microsoft.BingSearch',                    'Pesquisa Bing',                  'Integração da pesquisa Bing no Windows.',                         'Recomendado'),
    @('Microsoft.GetHelp',                       'Obter Ajuda',                    'Atalho para o suporte online da Microsoft.',                      'Recomendado'),
    @('Microsoft.Getstarted',                    'Dicas',                          'Dicas de uso do Windows.',                                        'Recomendado'),
    @('Microsoft.MicrosoftSolitaireCollection',  'Paciência (Solitaire)',          'Jogos de cartas com anúncios.',                                   'Recomendado'),
    @('Microsoft.People',                        'Pessoas',                        'Lista de contatos antiga.',                                       'Recomendado'),
    @('Microsoft.WindowsFeedbackHub',            'Hub de Comentários',             'Envio de sugestões para a Microsoft.',                            'Recomendado'),
    @('Microsoft.WindowsMaps',                   'Mapas',                          'Mapas offline da Microsoft.',                                     'Recomendado'),
    @('Microsoft.ZuneVideo',                     'Filmes e TV',                    'Loja/player de filmes da Microsoft (descontinuado).',             'Recomendado'),
    @('Microsoft.MixedReality.Portal',           'Portal de Realidade Misturada',  'Só serve para óculos de realidade virtual.',                      'Recomendado'),
    @('Microsoft.SkypeApp',                      'Skype',                          'Skype (encerrado pela Microsoft).',                               'Recomendado'),
    @('Microsoft.Todos',                         'Microsoft To Do',                'Lista de tarefas.',                                               'Opcional'),
    @('Microsoft.PowerAutomateDesktop',          'Power Automate',                 'Automação de tarefas (uso avançado).',                            'Recomendado'),
    @('Clipchamp.Clipchamp',                     'Clipchamp',                      'Editor de vídeo online.',                                         'Recomendado'),
    @('Microsoft.549981C3F5F10',                 'Cortana',                        'Assistente de voz (descontinuada).',                              'Recomendado'),
    @('Microsoft.Copilot',                       'Copilot',                        'Assistente de IA da Microsoft.',                                  'Recomendado'),
    @('Microsoft.Windows.Ai.Copilot.Provider',   'Copilot (integração)',           'Integração do Copilot com o Windows.',                            'Recomendado'),
    @('Microsoft.MicrosoftOfficeHub',            'Microsoft 365 Copilot',          'Portal/atalho do Office. Word, Excel etc. NÃO são afetados.',     'Recomendado'),
    @('MicrosoftTeams',                          'Teams (pessoal, antigo)',        'Versão antiga do Teams para uso pessoal.',                        'Recomendado'),
    @('MSTeams',                                 'Microsoft Teams',                'Chat e reuniões do Teams.',                                       'Opcional'),
    @('Microsoft.windowscommunicationsapps',     'Email e Calendário (antigo)',    'Substituído pelo novo Outlook.',                                  'Recomendado'),
    @('Microsoft.OutlookForWindows',             'Outlook (novo)',                 'Cliente de e-mail gratuito da Microsoft.',                        'Opcional'),
    @('Microsoft.Windows.DevHome',               'Dev Home',                       'Painel para programadores.',                                      'Recomendado'),
    @('MicrosoftCorporationII.MicrosoftFamily',  'Microsoft Family',               'Controle dos pais online.',                                       'Recomendado'),
    @('MicrosoftWindows.Client.WebExperience',   'Widgets',                        'Painel de notícias e clima da barra de tarefas.',                 'Recomendado'),
    @('Microsoft.Wallet',                        'Carteira',                       'Carteira digital (descontinuada).',                               'Recomendado'),
    @('Microsoft.Messaging',                     'Mensagens',                      'App antigo de mensagens.',                                        'Recomendado'),
    @('Microsoft.OneConnect',                    'Planos Móveis',                  'Planos de dados celulares.',                                      'Recomendado'),
    @('Microsoft.Print3D',                       'Print 3D',                       'Impressão 3D.',                                                   'Recomendado'),
    @('Microsoft.3DBuilder',                     '3D Builder',                     'Modelagem 3D.',                                                   'Recomendado'),
    @('Microsoft.Microsoft3DViewer',             'Visualizador 3D',                'Visualizador de modelos 3D.',                                     'Recomendado'),
    @('Microsoft.XboxApp',                       'Xbox (antigo)',                  'App Xbox antigo.',                                                'Recomendado'),
    @('Microsoft.GamingApp',                     'Xbox',                           'App Xbox / Game Pass. Mantenha se joga no PC.',                   'Recomendado'),
    @('Microsoft.XboxGamingOverlay',             'Xbox Game Bar',                  'Barra de jogos (Win+G) e gravação de tela de jogos.',             'Recomendado'),
    @('Microsoft.XboxGameOverlay',               'Xbox Game Overlay',              'Sobreposição de jogos Xbox.',                                     'Recomendado'),
    @('Microsoft.Xbox.TCUI',                     'Xbox TCUI',                      'Componente de interface Xbox.',                                   'Recomendado'),
    @('Microsoft.XboxSpeechToTextOverlay',       'Xbox Voz para Texto',            'Legendas de voz em jogos Xbox.',                                  'Recomendado'),
    @('Microsoft.XboxIdentityProvider',          'Xbox Identity Provider',         'Login Xbox. Alguns jogos de PC precisam dele.',                   'Opcional'),
    @('Microsoft.YourPhone',                     'Vincular ao Celular',            'Integração do Windows com o celular.',                            'Opcional'),
    @('MicrosoftWindows.CrossDevice',            'Experiência entre dispositivos', 'Complemento do Vincular ao Celular.',                             'Opcional'),
    @('Microsoft.MicrosoftStickyNotes',          'Notas Autoadesivas',             'Notas na área de trabalho.',                                      'Opcional'),
    @('Microsoft.WindowsAlarms',                 'Relógio',                        'Alarmes, timer e cronômetro.',                                    'Opcional'),
    @('Microsoft.WindowsSoundRecorder',          'Gravador de Som',                'Gravação de áudio.',                                              'Opcional'),
    @('Microsoft.ZuneMusic',                     'Media Player',                   'Player de música e vídeo padrão do Windows.',                     'Opcional'),
    @('Microsoft.Office.OneNote',                'OneNote (app)',                  'Caderno digital.',                                                'Opcional'),
    @('MicrosoftCorporationII.QuickAssist',      'Assistência Rápida',             'Acesso remoto para suporte técnico.',                             'Opcional'),
    @('Microsoft.WindowsCamera',                 'Câmera',                         'App da webcam.',                                                  'Opcional'),
    @('Microsoft.Windows.Photos',                'Fotos',                          'Visualizador de imagens padrão.',                                 'Cuidado'),
    @('Microsoft.WindowsCalculator',             'Calculadora',                    'Calculadora do Windows.',                                         'Cuidado'),
    @('Microsoft.WindowsNotepad',                'Bloco de Notas',                 'Editor de texto padrão.',                                         'Cuidado'),
    @('Microsoft.Paint',                         'Paint',                          'Editor de imagens.',                                              'Cuidado'),
    @('Microsoft.ScreenSketch',                  'Ferramenta de Captura',          'Print de tela (Win+Shift+S).',                                    'Cuidado'),
    @('*Realtek*',                               'Painel de áudio Realtek',        'Configurações do driver de áudio.',                               'Cuidado'),
    @('*NVIDIA*',                                'Painel NVIDIA',                  'Configurações da placa de vídeo.',                                'Cuidado'),
    @('*AdvancedMicroDevices*',                  'Painel AMD',                     'Configurações da placa de vídeo.',                                'Cuidado'),
    @('AppUp.Intel*',                            'Painel Intel',                   'Configurações de vídeo/hardware Intel.',                          'Cuidado'),
    @('*DolbyLaboratories*',                     'Dolby',                          'Configurações de áudio Dolby.',                                   'Cuidado'),
    @('*CandyCrush*',                            'Candy Crush',                    'Jogo pré-instalado.',                                             'Recomendado'),
    @('king.com*',                               'Jogo King',                      'Jogo pré-instalado.',                                             'Recomendado'),
    @('*TikTok*',                                'TikTok',                         'Atalho pré-instalado.',                                           'Recomendado'),
    @('*Facebook*',                              'Facebook',                       'Atalho pré-instalado.',                                           'Recomendado'),
    @('*Instagram*',                             'Instagram',                      'Atalho pré-instalado.',                                           'Recomendado'),
    @('*Disney*',                                'Disney+',                        'Atalho pré-instalado.',                                           'Recomendado'),
    @('AmazonVideo.PrimeVideo',                  'Prime Video',                    'Atalho pré-instalado.',                                           'Recomendado'),
    @('*Twitter*',                               'X / Twitter',                    'Atalho pré-instalado.',                                           'Recomendado'),
    @('*LinkedIn*',                              'LinkedIn',                       'Atalho pré-instalado.',                                           'Recomendado'),
    @('*Spotify*',                               'Spotify',                        'Música. Mantenha se usa.',                                        'Opcional'),
    @('*Netflix*',                               'Netflix',                        'Streaming. Mantenha se usa.',                                     'Opcional'),
    @('*WhatsApp*',                              'WhatsApp',                       'Mensagens. Mantenha se usa.',                                     'Opcional')
)

# Apps que nunca aparecem na lista (essenciais para o Windows funcionar)
$AppsProtegidos = @(
    'Microsoft.WindowsStore', 'Microsoft.StorePurchaseApp', 'Microsoft.DesktopAppInstaller',
    'Microsoft.SecHealthUI', 'Microsoft.VCLibs*', 'Microsoft.UI.Xaml*', 'Microsoft.NET.*',
    'Microsoft.Services.Store*', 'Microsoft.WindowsAppRuntime*', 'Microsoft.WindowsTerminal',
    '*Extension', '*Extensions', 'Microsoft.LanguageExperiencePack*', 'Microsoft.Winget*',
    'Microsoft.ApplicationCompatibilityEnhancements', 'Microsoft.AV1VideoExtension',
    'Microsoft.HEVCVideoExtension*', 'Microsoft.MPEG2VideoExtension', 'Microsoft.RawImageExtension',
    'Microsoft.WebpImageExtension', 'Microsoft.HEIFImageExtension', 'Microsoft.VP9VideoExtensions',
    'Microsoft.WebMediaExtensions', 'Microsoft.StartExperiencesApp', 'Microsoft.Edge*'
)

# --- Programas tradicionais (Win32): padrão, descrição, nível ---
$CatalogoProgramas = @(
    @('McAfee*',                          'Antivírus de teste que vem instalado de fábrica.',                    'Recomendado'),
    @('Norton*',                          'Antivírus de teste que vem instalado de fábrica.',                    'Recomendado'),
    @('WildTangent*',                     'Jogos de teste que vêm instalados de fábrica.',                       'Recomendado'),
    @('ExpressVPN*',                      'VPN de teste que vem instalada de fábrica.',                          'Recomendado'),
    @('Booking.com*',                     'Atalho promocional.',                                                 'Recomendado'),
    @('Windows PC Health Check',          'Verificador de compatibilidade com Windows 11. Não é mais necessário.', 'Recomendado'),
    @('Microsoft Visual C++*',            'Biblioteca usada por outros programas. NÃO remova.',                  'Cuidado'),
    @('Microsoft .NET*',                  'Biblioteca usada por outros programas. NÃO remova.',                  'Cuidado'),
    @('Microsoft Windows Desktop Runtime*','Biblioteca usada por outros programas. NÃO remova.',                 'Cuidado'),
    @('Microsoft ASP.NET*',               'Biblioteca usada por outros programas. NÃO remova.',                  'Cuidado'),
    @('Microsoft Edge*',                  'Navegador do Windows. Necessário para várias partes do sistema.',     'Cuidado'),
    @('Microsoft Update Health Tools',    'Ferramenta do Windows Update.',                                       'Cuidado'),
    @('*Driver*',                         'Driver de hardware.',                                                 'Cuidado'),
    @('Intel*',                           'Driver ou software de hardware Intel.',                               'Cuidado'),
    @('NVIDIA*',                          'Driver ou software da placa de vídeo NVIDIA.',                        'Cuidado'),
    @('AMD *',                            'Driver ou software de hardware AMD.',                                 'Cuidado'),
    @('Realtek*',                         'Driver de áudio/rede Realtek.',                                       'Cuidado'),
    @('Synaptics*',                       'Driver do touchpad.',                                                 'Cuidado'),
    @('Elan*',                            'Driver do touchpad.',                                                 'Cuidado'),
    @('*Bluetooth*',                      'Driver/software de Bluetooth.',                                       'Cuidado')
)

# --- Inicialização: padrões reconhecidos (nome da entrada ou do executável), descrição, nível ---
$CatalogoInicio = @(
    @('*EdgeAutoLaunch*',   'Abre o Edge escondido junto com o Windows. Desativar também desliga a "Inicialização rápida" do Edge, que recriava a entrada (o Edge passa a dizer que é "gerenciado pela organização").', 'Recomendado'),
    @('*ChromeAutoLaunch*', 'Abre o Chrome junto com o Windows.',                         'Opcional'),
    @('*AnyDesk*',          'Acesso remoto (AnyDesk). Desativado, o suporte técnico pode não conseguir acessar este PC.',      'Cuidado'),
    @('*TeamViewer*',       'Acesso remoto (TeamViewer). Desativado, o suporte técnico pode não conseguir acessar este PC.',   'Cuidado'),
    @('*RustDesk*',         'Acesso remoto (RustDesk). Desativado, o suporte técnico pode não conseguir acessar este PC.',     'Cuidado'),
    @('*RemoteMaster*',     'Acesso remoto (RemoteMaster). Desativado, o suporte técnico pode não conseguir acessar este PC.', 'Cuidado'),
    @('*Spotify*',          'Spotify abrindo sozinho ao ligar o PC.',                     'Recomendado'),
    @('*Discord*',          'Discord abrindo sozinho ao ligar o PC.',                     'Recomendado'),
    @('*Steam*',            'Steam abrindo sozinho ao ligar o PC.',                       'Recomendado'),
    @('*EpicGames*',        'Epic Games abrindo sozinho ao ligar o PC.',                  'Recomendado'),
    @('*Skype*',            'Skype abrindo sozinho ao ligar o PC.',                       'Recomendado'),
    @('*Teams*',            'Teams abrindo sozinho ao ligar o PC.',                       'Recomendado'),
    @('*Cortana*',          'Cortana abrindo ao ligar o PC.',                             'Recomendado'),
    @('*OneDrive*',         'Sincronização do OneDrive. Mantenha se faz backup nele.',   'Opcional'),
    @('*Rtk*',              'Driver de áudio Realtek.',                                   'Cuidado'),
    @('*Realtek*',          'Driver de áudio Realtek.',                                   'Cuidado'),
    @('*igfx*',             'Driver de vídeo Intel.',                                     'Cuidado'),
    @('*Nvidia*',           'Driver de vídeo NVIDIA.',                                    'Cuidado'),
    @('AMD*',               'Driver de vídeo AMD.',                                       'Cuidado'),
    @('*Radeon*',           'Driver de vídeo AMD.',                                       'Cuidado'),
    @('*Synaptics*',        'Driver do touchpad.',                                        'Cuidado'),
    @('*SynTP*',            'Driver do touchpad.',                                        'Cuidado'),
    @('*ETDCtrl*',          'Driver do touchpad.',                                        'Cuidado'),
    @('*IAStor*',           'Driver de disco Intel.',                                     'Cuidado')
)
$InicioOcultos = @('SecurityHealth', '*SecurityHealthSystray*', '*Windows Defender*')

# --- Serviços: nome, título, descrição, nível, tipo padrão do Windows ---
$CatalogoServicos = @(
    @('DiagTrack',        'Telemetria do Windows',              'Envia dados de uso e diagnóstico para a Microsoft.',                             'Recomendado', 'Automatic'),
    @('dmwappushservice', 'Roteamento de mensagens WAP',        'Usado pela telemetria.',                                                         'Recomendado', 'Manual'),
    @('MapsBroker',       'Mapas baixados',                     'Atualiza mapas offline do app Mapas.',                                           'Recomendado', 'Automatic'),
    @('RetailDemo',       'Modo de demonstração de loja',       'Só usado em PCs de exposição em lojas de eletrônicos.',                          'Recomendado', 'Manual'),
    @('Fax',              'Fax',                                'Envio de fax pelo computador.',                                                  'Recomendado', 'Manual'),
    @('wisvc',            'Programa Windows Insider',           'Só para quem testa versões beta do Windows.',                                    'Recomendado', 'Manual'),
    @('XblAuthManager',   'Xbox Live - autenticação',           'Login Xbox. Desative se não joga no PC.',                                        'Recomendado', 'Manual'),
    @('XblGameSave',      'Xbox Live - jogos salvos',           'Sincroniza saves de jogos Xbox. Desative se não joga no PC.',                    'Recomendado', 'Manual'),
    @('XboxNetApiSvc',    'Xbox Live - rede',                   'Rede Xbox Live. Desative se não joga no PC.',                                    'Recomendado', 'Manual'),
    @('XboxGipSvc',       'Acessórios Xbox',                    'Controles Xbox. Desative se não usa controle Xbox.',                             'Recomendado', 'Manual'),
    @('WMPNetworkSvc',    'Compartilhamento do Media Player',   'Compartilha músicas/vídeos na rede.',                                            'Recomendado', 'Manual'),
    @('lfsvc',            'Geolocalização',                     'Localização para apps (mapas, clima). Desativa a localização.',                  'Opcional',    'Manual'),
    @('PhoneSvc',         'Serviço de Telefone',                'Chamadas pelo PC (Vincular ao Celular).',                                        'Opcional',    'Manual'),
    @('SEMgrSvc',         'Pagamentos e NFC',                   'Pagamentos por aproximação. PCs raramente usam.',                                'Opcional',    'Manual'),
    @('icssvc',           'Hotspot Móvel',                      'Compartilhar a internet do PC por Wi-Fi.',                                       'Opcional',    'Manual'),
    @('TrkWks',           'Rastreamento de links distribuídos', 'Mantém atalhos funcionando em redes corporativas.',                               'Opcional',    'Automatic'),
    @('WerSvc',           'Relatório de Erros',                 'Envia relatórios de travamento para a Microsoft.',                               'Opcional',    'Manual'),
    @('SysMain',          'SysMain (Superfetch)',               'Pré-carrega programas. Pode ajudar em HD mecânico com disco sempre em 100%.',    'Opcional',    'Automatic'),
    @('WSearch',          'Indexação da pesquisa',              'Deixa a pesquisa rápida. Desativar deixa a busca do Iniciar/Outlook lenta.',     'Cuidado',     'Automatic'),
    @('Spooler',          'Spooler de impressão',               'NECESSÁRIO para imprimir. Só desative se não usa impressora.',                   'Cuidado',     'Automatic'),
    @('bthserv',          'Bluetooth',                          'Necessário para fone, mouse e teclado Bluetooth.',                               'Cuidado',     'Manual'),
    @('WbioSrvc',         'Biometria',                          'Necessário para leitor de digital e reconhecimento facial.',                     'Cuidado',     'Manual')
)

# --- Tarefas agendadas: pasta, nome, descrição, nível ---
$CatalogoTarefas = @(
    @('\Microsoft\Windows\Application Experience\',                 'Microsoft Compatibility Appraiser',                'Coleta dados de compatibilidade (telemetria).',          'Recomendado'),
    @('\Microsoft\Windows\Application Experience\',                 'ProgramDataUpdater',                               'Coleta dados de programas (telemetria).',                'Recomendado'),
    @('\Microsoft\Windows\Application Experience\',                 'MareBackup',                                       'Coleta dados de compatibilidade (telemetria).',          'Recomendado'),
    @('\Microsoft\Windows\Customer Experience Improvement Program\', 'Consolidator',                                     'Programa de experiência do cliente (telemetria).',       'Recomendado'),
    @('\Microsoft\Windows\Customer Experience Improvement Program\', 'UsbCeip',                                          'Coleta dados de uso de USB (telemetria).',               'Recomendado'),
    @('\Microsoft\Windows\Autochk\',                                'Proxy',                                            'Envia dados do verificador de disco (telemetria).',      'Recomendado'),
    @('\Microsoft\Windows\DiskDiagnostic\',                         'Microsoft-Windows-DiskDiagnosticDataCollector',    'Envia dados de diagnóstico de disco.',                   'Recomendado'),
    @('\Microsoft\Windows\Feedback\Siuf\',                          'DmClient',                                         'Pesquisas de opinião da Microsoft.',                     'Recomendado'),
    @('\Microsoft\Windows\Feedback\Siuf\',                          'DmClientOnScenarioDownload',                       'Pesquisas de opinião da Microsoft.',                     'Recomendado'),
    @('\Microsoft\Windows\Maps\',                                   'MapsUpdateTask',                                   'Atualiza mapas offline.',                                'Recomendado'),
    @('\Microsoft\Windows\Maps\',                                   'MapsToastTask',                                    'Notificações do app Mapas.',                             'Recomendado'),
    @('\Microsoft\Windows\XblGameSave\',                            'XblGameSaveTask',                                  'Sincroniza jogos salvos Xbox.',                          'Recomendado'),
    @('\Microsoft\Windows\Windows Error Reporting\',                'QueueReporting',                                   'Envia relatórios de erro pendentes.',                    'Opcional')
)

# --- Ajustes de privacidade, anúncios e desempenho ---
function Valor($caminho, $nome, $otimizado, $padrao, $tipo = 'DWord') {
    # $padrao = $null -> ao reverter, o valor é apagado (volta ao padrão do Windows)
    [pscustomobject]@{ P = $caminho; N = $nome; V = $otimizado; D = $padrao; T = $tipo }
}
function Ajuste($id, $nome, $desc, $nivel, $valores, $tipo = 'Reg', [int]$minBuild = 0, [string]$manual = '', $alternativa = $null) {
    # Tipo: Reg (valores do registro) | Energia (plano de energia) | Agendamento (tarefa de limpeza)
    #       | MenuClassico (chave que precisa ser criada/apagada inteira)
    # minBuild: só aparece a partir desta versão do Windows (22000 = Windows 11)
    # manual: como fazer à mão, se o Windows bloquear a gravação por programas
    #         (proteção UCPD do Windows 11 24H2 em diante)
    # alternativa: Valor que, se já estiver assim, também conta como aplicado
    #              (ex.: o usuário desligou pelas Configurações)
    [pscustomobject]@{ Id = $id; Nome = $nome; Desc = $desc; Nivel = $nivel; Itens = @($valores); Tipo = $tipo; MinBuild = $minBuild; Manual = $manual; Alternativa = $alternativa }
}
$CDM = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
$CatalogoAjustes = @(
    (Ajuste 'Telemetria' 'Telemetria no mínimo' 'Reduz os dados de diagnóstico enviados para a Microsoft ao mínimo permitido.' 'Recomendado' @(
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0 $null),
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'DoNotShowFeedbackNotifications' 1 $null))),
    (Ajuste 'Anuncios' 'ID de anúncio' 'Desliga o identificador usado para mostrar anúncios personalizados nos apps.' 'Recomendado' @(
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0 1),
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo' 'DisabledByGroupPolicy' 1 $null))),
    (Ajuste 'AutoInstall' 'Instalação automática de apps' 'Impede o Windows de instalar sozinho jogos e apps patrocinados (Candy Crush etc.).' 'Recomendado' @(
        (Valor $CDM 'SilentInstalledAppsEnabled' 0 1),
        (Valor $CDM 'PreInstalledAppsEnabled' 0 1),
        (Valor $CDM 'OemPreInstalledAppsEnabled' 0 1),
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableWindowsConsumerFeatures' 1 $null))),
    (Ajuste 'Sugestoes' 'Sugestões e propagandas' 'Remove sugestões e propagandas do Iniciar, das Configurações e da tela de bloqueio.' 'Recomendado' @(
        (Valor $CDM 'SystemPaneSuggestionsEnabled' 0 1),
        (Valor $CDM 'SoftLandingEnabled' 0 1),
        (Valor $CDM 'RotatingLockScreenOverlayEnabled' 0 1),
        (Valor $CDM 'SubscribedContent-338387Enabled' 0 1),
        (Valor $CDM 'SubscribedContent-338388Enabled' 0 1),
        (Valor $CDM 'SubscribedContent-338389Enabled' 0 1),
        (Valor $CDM 'SubscribedContent-338393Enabled' 0 1),
        (Valor $CDM 'SubscribedContent-353694Enabled' 0 1),
        (Valor $CDM 'SubscribedContent-353696Enabled' 0 1),
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_IrisRecommendations' 0 1))),
    (Ajuste 'Scoobe' 'Lembrete "Conclua a configuração"' 'Para a tela que aparece após atualizações pedindo para configurar conta Microsoft, OneDrive etc.' 'Recomendado' @(
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0 $null))),
    (Ajuste 'Personalizadas' 'Experiências personalizadas' 'Impede a Microsoft de usar seus dados de diagnóstico para mostrar dicas e ofertas.' 'Recomendado' @(
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0 1))),
    (Ajuste 'Feedback' 'Pedidos de avaliação' 'Para as janelas da Microsoft pedindo sua opinião sobre o Windows.' 'Recomendado' @(
        (Valor 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0 $null))),
    (Ajuste 'Atividades' 'Histórico de atividades' 'Para de registrar e enviar o histórico de apps e arquivos abertos.' 'Recomendado' @(
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableActivityFeed' 0 $null),
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'PublishUserActivities' 0 $null),
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'UploadUserActivities' 0 $null))),
    (Ajuste 'Widgets' 'Widgets (notícias e clima)' 'Desliga o painel de Widgets da barra de tarefas, que fica carregando notícias.' 'Recomendado' @(
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0 $null)) 'Reg' 0 `
        'Configurações > Personalização > Barra de tarefas > desligue "Widgets" (ou remova o app Widgets na aba Apps pré-instalados)' `
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarDa' 0 $null)),
    (Ajuste 'BingIniciar' 'Pesquisa na web pelo Iniciar' 'A pesquisa do Iniciar passa a buscar só no computador, sem resultados do Bing.' 'Recomendado' @(
        (Valor 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1 $null),
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 0 $null))),
    (Ajuste 'Destaques' 'Destaques da pesquisa' 'Remove as imagens e "curiosidades do dia" da caixa de pesquisa.' 'Recomendado' @(
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings' 'IsDynamicSearchBoxEnabled' 0 1))),
    (Ajuste 'GameDVR' 'Gravação de jogos em segundo plano' 'Desliga a gravação automática de jogos (Game DVR), que consome desempenho.' 'Recomendado' @(
        (Valor 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0 1),
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0 $null))),
    (Ajuste 'IA' 'Recursos de IA' 'Desliga Copilot, Recall, Click to Do e a IA do Paint e do Bloco de Notas.' 'Recomendado' @(
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1 $null),
        (Valor 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1 $null),
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowCopilotButton' 0 $null),
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1 $null),
        (Valor 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1 $null),
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'AllowRecallEnablement' 0 $null),
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableClickToDo' 1 $null),
        (Valor 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' 'DisableClickToDo' 1 $null),
        (Valor 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint' 'DisableCocreator' 1 $null),
        (Valor 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint' 'DisableGenerativeFill' 1 $null),
        (Valor 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint' 'DisableImageCreator' 1 $null),
        (Valor 'HKLM:\SOFTWARE\Policies\WindowsNotepad' 'DisableAIFeatures' 1 $null))),
    (Ajuste 'Energia' 'Plano de energia "Alto desempenho"' 'O processador trabalha sempre na velocidade máxima, sem economizar energia. Deixa o PC mais ágil.' 'Recomendado' @() 'Energia'),
    (Ajuste 'Visuais' 'Efeitos visuais leves' 'Desliga animações, sombras e efeitos de janela (mantém as letras suavizadas). Deixa a interface mais rápida em PCs simples. Vale a partir do próximo login.' 'Opcional' @(
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting' 3 $null),
        (Valor 'HKCU:\Control Panel\Desktop' 'UserPreferencesMask' ([byte[]](0x90, 0x12, 0x03, 0x80, 0x10, 0x00, 0x00, 0x00)) ([byte[]](0x9E, 0x1E, 0x07, 0x80, 0x12, 0x00, 0x00, 0x00)) 'Binary'),
        (Valor 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' '0' '1' 'String'),
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarAnimations' 0 1),
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ListviewShadow' 0 1),
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ListviewAlphaSelect' 0 1))),
    (Ajuste 'Transparencia' 'Efeito de transparência' 'Desliga a transparência do Iniciar e da barra de tarefas. Ajuda em PCs mais fracos.' 'Opcional' @(
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0 1))),
    (Ajuste 'LimpezaMensal' 'Limpeza automática mensal' 'Cria uma tarefa que, a cada 4 semanas, apaga sozinha temporários com mais de 7 dias, downloads do Windows Update e relatórios de erro.' 'Opcional' @() 'Agendamento'),
    (Ajuste 'Acessibilidade' 'Atalhos de acessibilidade (Shift 5 vezes)' 'Desliga os atalhos que ligam sem querer as Teclas de Aderência (Shift 5 vezes), Teclas de Filtragem (Shift direito por 8 s) e Teclas de Alternância (Num Lock por 5 s). Comum em caixas e balcões. Os recursos continuam disponíveis nas Configurações.' 'Recomendado' @(
        (Valor 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' '510' 'String'),
        (Valor 'HKCU:\Control Panel\Accessibility\Keyboard Response' 'Flags' '122' '126' 'String'),
        (Valor 'HKCU:\Control Panel\Accessibility\ToggleKeys' 'Flags' '58' '62' 'String'))),
    (Ajuste 'AppsFabricante' 'Apps de fabricantes instalados sozinhos' 'Impede o Windows de baixar sozinho apps e informações de fabricantes ao conectar dispositivos (monitores, mouses, impressoras), como os apps da LG, Asus ou HP.' 'Recomendado' @(
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Device Metadata' 'PreventDeviceMetadataFromNetwork' 1 $null))),
    (Ajuste 'Extensoes' 'Mostrar extensões dos arquivos' 'Mostra o final do nome dos arquivos (.pdf, .exe, .docx). Ajuda a perceber golpes como "boleto.pdf.exe". Vale após reabrir o Explorador.' 'Recomendado' @(
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'HideFileExt' 0 1))),
    (Ajuste 'FinalizarTarefa' '"Finalizar tarefa" na barra de tarefas' 'Adiciona "Finalizar tarefa" ao clicar com o botão direito num programa da barra de tarefas, para fechar um programa travado sem abrir o Gerenciador de Tarefas.' 'Opcional' @(
        (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings' 'TaskbarEndTask' 1 $null)) 'Reg' 22631),
    (Ajuste 'MenuClassico' 'Menu de contexto clássico' 'Volta o menu do botão direito do Windows 10 (sem precisar clicar em "Mostrar mais opções"). Vale após reiniciar o Explorador ou o computador.' 'Opcional' @() 'MenuClassico' 22000),
    (Ajuste 'SegundoPlano' 'Apps da Store em segundo plano' 'Impede apps da Store de rodarem escondidos. ATENÇÃO: apps como WhatsApp podem parar de notificar.' 'Cuidado' @(
        (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' 'LetAppsRunInBackground' 2 $null)))
)

# ============================================================
#  FUNÇÕES AUXILIARES
# ============================================================

function Format-Tam([double]$bytes) {
    if ($bytes -le 0) { return '0 KB' }
    if ($bytes -ge 1GB) { return ('{0:N2} GB' -f ($bytes / 1GB)) }
    if ($bytes -ge 1MB) { return ('{0:N0} MB' -f ($bytes / 1MB)) }
    return ('{0:N0} KB' -f ($bytes / 1KB))
}

function Get-Livre {
    $d = New-Object System.IO.DriveInfo ($env:SystemDrive)
    return [int64]$d.AvailableFreeSpace
}

function Get-TamPasta($caminho) {
    if (-not $caminho -or -not (Test-Path -LiteralPath $caminho)) { return [int64]0 }
    $soma = (Get-ChildItem -LiteralPath $caminho -Recurse -Force -File -ErrorAction SilentlyContinue |
             Measure-Object -Property Length -Sum).Sum
    if ($soma) { return [int64]$soma }
    return [int64]0
}

function Get-TamArquivo($caminho) {
    $i = Get-Item -LiteralPath $caminho -Force -ErrorAction SilentlyContinue
    if ($i) { return [int64]$i.Length }
    return [int64]0
}

function Limpar-Conteudo($pasta) {
    if (-not (Test-Path -LiteralPath $pasta)) { return }
    $itens = @(Get-ChildItem -LiteralPath $pasta -Force -ErrorAction SilentlyContinue)
    $i = 0
    foreach ($x in $itens) {
        $i++
        Remove-Item -LiteralPath $x.FullName -Recurse -Force -ErrorAction SilentlyContinue
        if ($itens.Count -ge 20 -and ($i % 10) -eq 0) { Set-Progresso ([int](100 * $i / $itens.Count)) }
    }
}

function Test-Casa($valor, $padroes) {
    foreach ($p in $padroes) { if ($valor -like $p) { return $true } }
    return $false
}

function Ler-Reg($caminho, $nome) {
    $x = Get-ItemProperty -Path $caminho -Name $nome -ErrorAction SilentlyContinue
    if ($x) { return $x.$nome }
    return $null
}

# Pastas onde o Otimizador salva o backup do registro e o log. O usuário pode
# escolher (botão "Pastas de backup e log..."); o padrão é a pasta do programa.
function Get-PastaConfigurada([string]$nome) {
    $p = [string](Ler-Reg $ChaveOtimizador $nome)
    if ($p -and (Test-Path -LiteralPath $p -PathType Container)) { return $p }
    return $PastaApp
}
function Get-PastaBackup { return (Get-PastaConfigurada 'PastaBackup') }
function Get-PastaLog { return (Get-PastaConfigurada 'PastaLog') }

function Igual-Valor($atual, $esperado) {
    if ($null -eq $atual) { return $false }
    if ($esperado -is [array]) { return ((@($atual) -join ',') -eq (@($esperado) -join ',')) }
    return ([string]$atual -eq [string]$esperado)
}

function Gravar-Reg($caminho, $nome, $valor, $tipo = 'DWord') {
    if (-not (Test-Path -Path $caminho)) { New-Item -Path $caminho -Force -ErrorAction Stop | Out-Null }
    New-ItemProperty -Path $caminho -Name $nome -Value $valor -PropertyType $tipo -Force -ErrorAction Stop | Out-Null
}

function Apagar-Reg($caminho, $nome) {
    Remove-ItemProperty -Path $caminho -Name $nome -ErrorAction SilentlyContinue
}

function Aguardar-Processo($proc) {
    $null = $proc.Handle   # necessário no PS 5.1 para ExitCode ficar disponível
    while (-not $proc.HasExited) {
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 200
    }
}

# Progresso do item atual (0 a 100). Sem efeito fora da execução em segundo plano.
function Set-Progresso([int]$pct) {
    if ($script:Canal) { $script:Canal.Pct = [Math]::Max(0, [Math]::Min(100, $pct)) }
}

function Mostrar-Notificacao([string]$titulo, [string]$texto) {
    try { & ([scriptblock]::Create($CodigoNotificacao)) $titulo $texto } catch { }
}

# Comando (codificado) que a tarefa "Aviso da limpeza" roda na sessão de quem está usando o PC
function Novo-ComandoAviso {
    $cmd = '$t = Get-Content -LiteralPath (Join-Path $env:ProgramData ''Otimizador\ultima-limpeza.txt'') -Raw -Encoding UTF8 -ErrorAction Stop' + "`n" +
           '& {' + "`n" + $CodigoNotificacao + "`n" + '} ''Otimizador do Windows'' $t'
    return [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($cmd))
}

# Para a busca: minúsculas e sem acentos ("Serviço" acha "servico")
function Sem-Acento([string]$texto) {
    if (-not $texto) { return '' }
    $decomposto = $texto.Normalize([System.Text.NormalizationForm]::FormD)
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $decomposto.ToCharArray()) {
        if ([System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch) -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) { [void]$sb.Append($ch) }
    }
    return $sb.ToString().ToLowerInvariant()
}

function Format-Duracao([TimeSpan]$t) {
    if ($t.TotalHours -ge 1) { return '{0}h{1:00}min' -f [int][Math]::Floor($t.TotalHours), $t.Minutes }
    if ($t.TotalMinutes -ge 1) { return '{0}min{1:00}s' -f [int][Math]::Floor($t.TotalMinutes), $t.Seconds }
    return '{0}s' -f [int][Math]::Floor($t.TotalSeconds)
}

# Última porcentagem escrita por um programa de linha de comando (DISM, defrag)
function Ler-Porcentagem([string]$arquivo) {
    try {
        $fs = [System.IO.File]::Open($arquivo, 'Open', 'Read', 'ReadWrite')
        try {
            $n = [int][Math]::Min($fs.Length, 4096)
            if ($n -le 0) { return -1 }
            [void]$fs.Seek(-$n, 'End')
            $buf = New-Object byte[] $n
            [void]$fs.Read($buf, 0, $n)
        } finally { $fs.Dispose() }
        $achados = [regex]::Matches([System.Text.Encoding]::ASCII.GetString($buf), '(\d{1,3})(?:[.,]\d+)?\s*%')
        if ($achados.Count -gt 0) {
            $v = [int]$achados[$achados.Count - 1].Groups[1].Value
            if ($v -le 100) { return $v }
        }
    } catch { }
    return -1
}

# Roda um programa sem janela, guardando a saída num arquivo temporário para ler o progresso
function Executar-Externo([string]$exe, [string]$argumentos, [bool]$progresso = $false) {
    $saida = Join-Path ([System.IO.Path]::GetTempPath()) ('otimizador-{0}.txt' -f [guid]::NewGuid().ToString('N'))
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = Join-Path $Sys32 'cmd.exe'
    $psi.Arguments = '/d /c ""{0}" {1} > "{2}" 2>&1"' -f $exe, $argumentos, $saida
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    try {
        while (-not $proc.WaitForExit(500)) {
            if ($progresso) {
                $pct = Ler-Porcentagem $saida
                if ($pct -ge 0) { Set-Progresso $pct }
            }
        }
        $proc.WaitForExit()
        return $proc.ExitCode
    } finally {
        $proc.Dispose()
        Remove-Item -LiteralPath $saida -Force -ErrorAction SilentlyContinue
    }
}

# Texto de ajuda mostrado enquanto um item sem porcentagem está rodando
function Dica-Item($it) {
    switch ($it.Tipo) {
        'App'      { return 'normalmente menos de 1 minuto' }
        'Programa' { if ($it.Acao -eq $AcaoRemoverLista) { return '' } else { return 'siga as telas do desinstalador' } }
        'Limpeza'  {
            switch ($it.Id) {
                'DISM'      { return 'normalmente de 5 a 30 minutos' }
                'CompactOS' { return 'normalmente de 10 a 30 minutos (o Windows não informa quanto falta)' }
                'Otimizar'  { return 'em HD pode levar horas; em SSD é rápido' }
                'WinOld'    { return 'acompanhe a janela da Limpeza de Disco' }
                'Recall'    { return 'pode levar alguns minutos' }
            }
        }
    }
    return ''
}

# Caminhos locais (C:\...) que um comando pode estar chamando. Sem aspas, um caminho com
# espaços é ambíguo ("C:\Program Files\App\app.exe -min"): testa cada final ".exe" possível.
function Get-CandidatosComando([string]$comando) {
    $t = [Environment]::ExpandEnvironmentVariables([string]$comando).Trim()
    if (-not $t) { return @() }
    if ($t.StartsWith('"')) {
        $fim = $t.IndexOf('"', 1)
        if ($fim -gt 1) { return @($t.Substring(1, $fim - 1)) }
        return @()
    }
    $cands = @()
    foreach ($m in [regex]::Matches($t, '\.(exe|com|bat|cmd|vbs|js|ps1|msi)(?=[\s,]|$)', 'IgnoreCase')) {
        $cands += $t.Substring(0, $m.Index + $m.Length)
    }
    if ($cands.Count -eq 0 -and $t -notmatch '\s') { $cands = @($t) }
    return $cands
}

# $true só quando há certeza: o comando aponta para um arquivo local (C:\...) que não existe.
# Comandos sem caminho (rundll32, ctfmon), na rede (\\servidor) ou ambíguos nunca são "quebrados".
function Test-ComandoQuebrado([string]$comando) {
    $locais = @(Get-CandidatosComando $comando | Where-Object { $_ -match '^[A-Za-z]:\\' })
    if ($locais.Count -eq 0) { return $false }
    foreach ($c in $locais) {
        if (Test-Path -LiteralPath $c) { return $false }
        # Programa 32 bits: System32 pode ser SysWOW64, e %ProgramFiles% pode ser "Program Files (x86)"
        $alts = @($c -replace '(?i)\\System32\\', '\SysWOW64\')
        $x86 = ${env:ProgramFiles(x86)}
        if ($x86 -and $c.StartsWith($env:ProgramFiles + '\', [StringComparison]::OrdinalIgnoreCase)) { $alts += $x86 + $c.Substring($env:ProgramFiles.Length) }
        foreach ($alt in $alts) { if ($alt -ne $c -and (Test-Path -LiteralPath $alt)) { return $false } }
    }
    return $true
}

# Destino de um atalho .lnk da pasta Inicializar ('' quando não dá para saber)
function Get-DestinoAtalho([string]$arquivo) {
    if ($arquivo -notmatch '(?i)\.lnk$') { return '' }
    try {
        $sh = New-Object -ComObject WScript.Shell
        return [string]$sh.CreateShortcut($arquivo).TargetPath
    } catch { return '' }
}

function Remover-EntradaInicio($d) {
    if ($d.Tipo -eq 'Reg') { Remove-ItemProperty -LiteralPath $d.Local -Name $d.Valor -ErrorAction Stop }
    else { Remove-Item -LiteralPath $d.Arquivo -Force -ErrorAction Stop }
    Remove-ItemProperty -LiteralPath $d.Aprov -Name $d.Valor -ErrorAction SilentlyContinue
}

function Split-Comando([string]$texto) {
    $texto = $texto.Trim()
    if ($texto -match '^"([^"]+)"\s*(.*)$') { return @($Matches[1], $Matches[2]) }
    if ($texto -match '^(.+?\.exe)\s*(.*)$') { return @($Matches[1], $Matches[2]) }
    return @($texto, '')
}

function Ordem-Nivel($nivel) {
    switch ($nivel) { 'Recomendado' { 0 } 'Opcional' { 1 } default { 2 } }
}

function Novo-Item($tipo, $id, $nome, $desc, $info, $acao, $nivel, $marcar, $dados) {
    # Acao "Reativar"/"Reverter" significa que o item JÁ está otimizado:
    # a única coisa a fazer com ele seria desfazer a otimização.
    $otimizado = (@('Reativar', 'Reverter') -contains $acao)
    $estado = $null
    if ($otimizado) { $estado = 'Já otimizado' }
    [pscustomobject]@{
        Tipo = $tipo; Id = $id; Nome = $nome; Descricao = $desc; Info = $info
        Acao = $acao; Nivel = $nivel; Marcar = ([bool]$marcar -and -not $otimizado); Dados = $dados
        Otimizado = $otimizado; Estado = $estado
        Bytes = $null   # espaço que o item libera, quando dá para saber antes
    }
}

# Item de limpeza de pasta: abaixo de 20 MB não vale a pena e aparece como "Já limpo"
function Novo-ItemLimpeza($id, $nome, $desc, [int64]$tam, $acao, $nivel, [bool]$marcar, [int64]$minimo = 20MB) {
    $limpo = ($tam -lt $minimo)
    $it = Novo-Item 'Limpeza' $id $nome $desc (Format-Tam $tam) $acao $nivel ($marcar -and -not $limpo) $null
    $it.Bytes = $tam
    if ($limpo) { $it.Estado = 'Já limpo' }
    return $it
}

function Msg($texto, $botoes = 'OK', $icone = 'Information', [int]$botaoPadrao = 1) {
    if ($script:Silencioso) {
        # Sem ninguém na frente da tela: responde com o botão padrão da pergunta
        $resp = 'OK'
        if ($botoes -like 'Yes*') { $resp = @('Yes', 'No', 'Cancel')[$botaoPadrao - 1] }
        Write-Log ('   (pergunta respondida automaticamente com "{0}": {1})' -f $resp, ([string]$texto -split "`r?`n")[0])
        return [System.Windows.Forms.DialogResult]$resp
    }
    $b = [System.Windows.Forms.MessageBoxButtons]$botoes
    $i = [System.Windows.Forms.MessageBoxIcon]$icone
    $d = [System.Windows.Forms.MessageBoxDefaultButton]('Button{0}' -f $botaoPadrao)
    if ($script:Form) { return [System.Windows.Forms.MessageBox]::Show($script:Form, $texto, $TituloApp, $b, $i, $d) }
    return [System.Windows.Forms.MessageBox]::Show($texto, $TituloApp, $b, $i, $d)
}

function Iniciar-Log {
    if (-not $script:LogArq) { $script:LogArq = Join-Path (Get-PastaLog) ('otimizador-{0:yyyyMMdd-HHmmss}.log' -f (Get-Date)) }
}

# A aba Registro é preenchida pela propriedade Text (e não por AppendText,
# que no WinForms descarta o texto enquanto a aba ainda não foi exibida).
function Add-LinhasLog([string[]]$linhas) {
    if ($null -eq $script:LinhasLog -or -not $linhas -or $linhas.Count -eq 0) { return }
    foreach ($l in $linhas) { [void]$script:LinhasLog.Add($l) }
    if (-not $script:TxtLog) { return }
    $script:TxtLog.Text = [string]::Join([Environment]::NewLine, $script:LinhasLog.ToArray())
    $script:TxtLog.SelectionStart = $script:TxtLog.TextLength
    $script:TxtLog.ScrollToCaret()
}

function Write-Log([string]$msg) {
    $linha = '{0:HH:mm:ss}  {1}' -f (Get-Date), $msg
    if ($script:LogArq) { Add-Content -LiteralPath $script:LogArq -Value $linha -Encoding UTF8 -ErrorAction SilentlyContinue }
    Add-LinhasLog @($linha)
    [System.Windows.Forms.Application]::DoEvents()
}

function Set-Status([string]$msg) {
    if ($script:LblStatus) { $script:LblStatus.Text = $msg }
    [System.Windows.Forms.Application]::DoEvents()
}

function Resumir-Erro([string]$m) {
    # Deixa a mensagem em uma linha e explica códigos conhecidos
    $m = ($m -replace '\s+', ' ').Trim()
    $codigo = ''
    if ($m -match '0x[0-9A-Fa-f]{8}') { $codigo = $Matches[0] }
    switch ($codigo) {
        '0x80070002' { return 'erro 0x80070002: arquivo ou registro do app não encontrado' }
        '0x80073CFA' { return 'erro 0x80073CFA: o Windows não permite remover este app' }
        '0x80070005' { return 'erro 0x80070005: acesso negado' }
    }
    if ($m -match 'operação não autorizada|unauthorized operation') {
        return 'o Windows protege esta configuração contra alterações por programas (proteção do Windows 11); faça pelas Configurações'
    }
    if ($m.Length -gt 220) { $m = $m.Substring(0, 220) + '...' }
    return $m
}

function Get-Perfis {
    # SIDs das contas que existem de verdade no computador
    $perfis = @{}
    foreach ($pf in @(Get-CimInstance -ClassName Win32_UserProfile -ErrorAction SilentlyContinue)) {
        if ($pf.SID) { $perfis[[string]$pf.SID] = $true }
    }
    return $perfis
}

function Get-ContasComApp($pacotes) {
    # Contas existentes onde o app está instalado (ignora contas já apagadas)
    $contas = @()
    foreach ($p in @($pacotes)) {
        foreach ($u in @($p.PackageUserInformation)) {
            if (-not $u) { continue }
            $sid = [string]$u.UserSecurityId.Sid
            if ([string]$u.InstallState -ne 'Installed' -or -not $sid) { continue }
            if ($script:Perfis.Count -gt 0 -and -not $script:Perfis.ContainsKey($sid)) { continue }
            if ($contas -notcontains $sid) { $contas += $sid }
        }
    }
    return $contas
}

# ---------- PATH do sistema ----------

function Get-PathSistema {
    $chave = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment')
    try { return [string]$chave.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) }
    finally { $chave.Close() }
}

function Normalizar-Caminho([string]$c) {
    return ([Environment]::ExpandEnvironmentVariables($c.Trim())).TrimEnd('\').ToLowerInvariant()
}

function Get-PathFaltando {
    $atual = @((Get-PathSistema) -split ';' | Where-Object { $_.Trim() } | ForEach-Object { Normalizar-Caminho $_ })
    return @($PathPadrao | Where-Object { $atual -notcontains (Normalizar-Caminho $_) })
}

function Corrigir-Path($faltando) {
    $chave = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment', $true)
    try {
        $atual = [string]$chave.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        $novo = (@($faltando) -join ';')
        if ($atual.Trim(';').Length -gt 0) { $novo = $novo + ';' + $atual.Trim(';') }
        $chave.SetValue('Path', $novo, [Microsoft.Win32.RegistryValueKind]::ExpandString)
    } finally {
        $chave.Close()
    }
    # Avisa os programas abertos que o ambiente mudou
    $resultado = [UIntPtr]::Zero
    [Otimizador.Janela]::SendMessageTimeout([IntPtr]0xFFFF, 0x1A, [UIntPtr]::Zero, 'Environment', 2, 5000, [ref]$resultado) | Out-Null
}

# ---------- Plano de energia ----------

function Get-PlanoAtivo {
    $s = (& $PowerCfg /getactivescheme 2>$null) -join ' '
    if ($s -match $RegexGuid) { return $Matches[0].ToLower() }
    return ''
}

function Test-AltoDesempenho {
    $ativo = Get-PlanoAtivo
    if (-not $ativo) { return $false }
    $copia = [string](Ler-Reg 'HKLM:\SOFTWARE\Otimizador' 'PlanoAltoDesempenho')
    return ($ativo -eq $GuidAltoDesempenho -or ($copia -and $ativo -eq $copia.ToLower()))
}

function Set-PlanoAltoDesempenho {
    & $PowerCfg /setactive $GuidAltoDesempenho 2>&1 | Out-Null
    if (Test-AltoDesempenho) { return }
    $copia = [string](Ler-Reg 'HKLM:\SOFTWARE\Otimizador' 'PlanoAltoDesempenho')
    if ($copia) {
        & $PowerCfg /setactive $copia 2>&1 | Out-Null
        if (Test-AltoDesempenho) { return }
    }
    # Plano escondido neste PC: cria uma cópia dele e ativa
    $saida = (& $PowerCfg -duplicatescheme $GuidAltoDesempenho 2>&1) -join ' '
    if ($saida -match $RegexGuid) {
        $novo = $Matches[0].ToLower()
        & $PowerCfg /setactive $novo 2>&1 | Out-Null
        Gravar-Reg 'HKLM:\SOFTWARE\Otimizador' 'PlanoAltoDesempenho' $novo 'String'
    }
    if (-not (Test-AltoDesempenho)) { throw 'este computador não oferece o plano Alto desempenho' }
}

# ---------- Limpeza agendada ----------

function Test-LimpezaAgendada {
    return [bool](Get-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaNome -ErrorAction SilentlyContinue)
}

# Copia o programa para C:\ProgramData\Otimizador e devolve a ação da tarefa.
# O programa roda sempre dessa cópia local, nunca da rede.
function Novo-AcaoOtimizador([string]$argumentos) {
    $destino = Join-Path $env:ProgramData 'Otimizador'
    if (-not (Test-Path -LiteralPath $destino)) { New-Item -ItemType Directory -Path $destino -Force | Out-Null }
    if ($ModoExe) { $origem = $ExeAtual; $copia = Join-Path $destino 'Otimizador.exe' }
    else {
        $origem = $PSCommandPath
        if (-not $origem) { $origem = Join-Path $PastaApp 'Otimizador.ps1' }
        $copia = Join-Path $destino 'Otimizador.ps1'
    }
    if ($origem -ne $copia) {
        try { Copy-Item -LiteralPath $origem -Destination $copia -Force -ErrorAction Stop }
        catch { if (-not (Test-Path -LiteralPath $copia)) { throw } }   # cópia em uso por outra tarefa: mantém a atual
    }
    if ($ModoExe) { return (New-ScheduledTaskAction -Execute $copia -Argument $argumentos) }
    $ps = Join-Path $Sys32 'WindowsPowerShell\v1.0\powershell.exe'
    return (New-ScheduledTaskAction -Execute $ps -Argument ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File "{0}" {1}' -f $copia, $argumentos))
}

function Remover-CopiasSemUso {
    if (@(Get-ScheduledTask -TaskPath $TarefaPasta -ErrorAction SilentlyContinue).Count -gt 0) { return }
    foreach ($arq in @('Otimizador.ps1', 'Otimizador.exe')) {
        $copia = Join-Path $env:ProgramData ('Otimizador\' + $arq)
        if (Test-Path -LiteralPath $copia) { Remove-Item -LiteralPath $copia -Force -ErrorAction SilentlyContinue }
    }
}

function Criar-LimpezaAgendada {
    $acao = Novo-AcaoOtimizador '-LimpezaAutomatica'
    $gatilho = New-ScheduledTaskTrigger -Weekly -WeeksInterval 4 -DaysOfWeek Monday -At '12:00'
    $principal = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
    $config = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 2)
    Register-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaNome -Action $acao -Trigger $gatilho -Principal $principal -Settings $config -Description 'Limpeza automática do Otimizador do Windows' -Force -ErrorAction Stop | Out-Null
    # Tarefa sem horário, disparada pela limpeza, que mostra o aviso para quem estiver usando o PC
    try {
        $ps = Join-Path $Sys32 'WindowsPowerShell\v1.0\powershell.exe'
        $acaoAviso = New-ScheduledTaskAction -Execute $ps -Argument ('-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -EncodedCommand {0}' -f (Novo-ComandoAviso))
        $usuarios = New-ScheduledTaskPrincipal -GroupId 'S-1-5-32-545' -RunLevel Limited      # grupo Usuários
        $configAviso = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
        Register-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaAviso -Action $acaoAviso -Principal $usuarios -Settings $configAviso -Description 'Mostra o resultado da limpeza automática do Otimizador do Windows' -Force -ErrorAction Stop | Out-Null
    } catch { Write-Log ('   (aviso da limpeza não configurado: {0})' -f $_.Exception.Message) }
}

function Remover-LimpezaAgendada {
    Unregister-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaNome -Confirm:$false -ErrorAction Stop
    Unregister-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaAviso -Confirm:$false -ErrorAction SilentlyContinue
    Remover-CopiasSemUso
}

# ---------- Seguir uma seleção da rede ----------

function Ler-Selecao([string]$caminho) {
    $bruto = Get-Content -LiteralPath $caminho -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
    return @($bruto | ForEach-Object { $_ } | Where-Object { $_.Tipo -and $_.Id -and $_.Acao })
}

function Chave-Item($tipo, $id, $acao) { return ('{0}|{1}|{2}' -f $tipo, $id, $acao) }

# Unidade mapeada (Z:\...) vira caminho de rede (\\PC\pasta\...), que a tarefa enxerga
function Resolver-CaminhoRede([string]$caminho) {
    if ($caminho -match '^([A-Za-z]):\\(.*)$') {
        $letra = $Matches[1] + ':'
        $resto = $Matches[2]
        $disco = Get-CimInstance -ClassName Win32_LogicalDisk -Filter ("DeviceID='{0}'" -f $letra) -ErrorAction SilentlyContinue
        if ($disco -and $disco.DriveType -eq 4 -and $disco.ProviderName) { return (Join-Path $disco.ProviderName $resto) }
    }
    return $caminho
}

# Limpezas rodam no máximo a cada 7 dias (leves) ou 30 dias (pesadas) no modo automático
function Limpeza-Vencida([string]$id) {
    $dias = 7
    if (@('DISM', 'CompactOS', 'Otimizar', 'WinOld', 'Hiber', 'Recall') -contains $id) { $dias = 30 }
    $ultima = [string](Ler-Reg (Join-Path $ChaveOtimizador 'UltimaLimpeza') $id)
    if (-not $ultima) { return $true }
    try { return (((Get-Date) - [datetime]::Parse($ultima, [Globalization.CultureInfo]::InvariantCulture)).TotalDays -ge $dias) }
    catch { return $true }
}

function Marcar-LimpezaFeita([string]$id) {
    Gravar-Reg (Join-Path $ChaveOtimizador 'UltimaLimpeza') $id ((Get-Date).ToString('o')) 'String'
}

function Test-TarefaRede {
    return [bool](Get-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaRede -ErrorAction SilentlyContinue)
}

# Roda na conta de quem está usando o PC (ex.: CAIXA), com privilégio elevado e sem
# guardar senha: usa as credenciais de rede do próprio usuário para ler a pasta, e os
# ajustes "por usuário" vão para a conta certa.
function Criar-TarefaRede([string]$caminho) {
    $acao = Novo-AcaoOtimizador ('-Selecao "{0}" -Silencioso' -f $caminho)
    $usuario = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $principal = New-ScheduledTaskPrincipal -UserId $usuario -LogonType Interactive -RunLevel Highest
    $aoEntrar = New-ScheduledTaskTrigger -AtLogOn -User $usuario
    $aoEntrar.Delay = 'PT5M'                    # dá tempo para a rede ficar pronta
    $diario = New-ScheduledTaskTrigger -Daily -At '06:00'
    $config = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Hours 3)
    Register-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaRede -Action $acao -Trigger @($aoEntrar, $diario) -Principal $principal -Settings $config -Description ('Otimizador do Windows: aplica a seleção {0}' -f $caminho) -Force -ErrorAction Stop | Out-Null
    Gravar-Reg $ChaveOtimizador 'SelecaoRede' $caminho 'String'
}

function Remover-TarefaRede {
    Unregister-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaRede -Confirm:$false -ErrorAction Stop
    Apagar-Reg $ChaveOtimizador 'SelecaoRede'
    Remover-CopiasSemUso
}

function Copiar-LogParaRede([string]$caminhoSelecao) {
    if (-not $caminhoSelecao.StartsWith('\\')) { return }
    try {
        $pasta = Join-Path (Split-Path -Parent $caminhoSelecao) 'logs'
        if (-not (Test-Path -LiteralPath $pasta)) { New-Item -ItemType Directory -Path $pasta -Force -ErrorAction Stop | Out-Null }
        $destino = Join-Path $pasta ('{0}.log' -f $env:COMPUTERNAME)
        Set-Content -LiteralPath $destino -Value $script:LinhasLog.ToArray() -Encoding UTF8 -ErrorAction Stop
    } catch {
        Write-Log ('   (não foi possível gravar o registro na pasta da rede: {0})' -f $_.Exception.Message)
    }
}

# Modo -Silencioso: lê a seleção, aplica só o que falta e devolve o código de saída
function Executar-SelecaoSilenciosa([string]$caminho, [bool]$mostrarResumo) {
    $script:Silencioso = $true
    $pastaLog = Join-Path $env:ProgramData 'Otimizador'
    if (-not (Test-Path -LiteralPath $pastaLog)) { New-Item -ItemType Directory -Path $pastaLog -Force | Out-Null }
    $script:LogArq = Join-Path $pastaLog 'selecao-rede.log'
    # Mantém o registro local com tamanho limitado (últimas 3000 linhas)
    if ((Test-Path -LiteralPath $script:LogArq) -and (Get-Item -LiteralPath $script:LogArq).Length -gt 1MB) {
        $ultimas = @(Get-Content -LiteralPath $script:LogArq -Encoding UTF8 -Tail 3000)
        Set-Content -LiteralPath $script:LogArq -Value $ultimas -Encoding UTF8
    }
    Write-Log '================ SELEÇÃO AUTOMÁTICA ================'
    Write-Log ('Arquivo: {0}' -f $caminho)
    Write-Log ('Computador: {0}   Conta: {1}' -f $env:COMPUTERNAME, [Security.Principal.WindowsIdentity]::GetCurrent().Name)

    # 1. Lê o arquivo (logo após ligar, a rede pode demorar a responder)
    $lista = $null
    for ($tentativa = 1; $tentativa -le 5; $tentativa++) {
        try { $lista = @(Ler-Selecao $caminho); break }
        catch {
            Write-Log ('   tentativa {0} de 5: não foi possível ler o arquivo ({1})' -f $tentativa, $_.Exception.Message)
            if ($tentativa -lt 5) { Start-Sleep -Seconds 60 }
        }
    }
    if ($null -eq $lista) {
        Write-Log '[FALHOU] Arquivo de seleção inacessível. Nada foi alterado.'
        return 1
    }

    # 2. Analisa só as abas que aparecem no arquivo e separa o que falta fazer
    $chaves = @{}
    foreach ($i in $lista) { $chaves[(Chave-Item $i.Tipo $i.Id $i.Acao)] = $true }
    $abasArquivo = @($lista | ForEach-Object { [string]$_.Aba } | Select-Object -Unique)
    $etapas = [ordered]@{
        Ajustes = { Get-ItensAjustes }; Servicos = { Get-ItensServicos }; Tarefas = { Get-ItensTarefas }
        Inicializacao = { Get-ItensInicio }; Apps = { Get-ItensApps }; Limpeza = { Get-ItensLimpeza }
    }
    $sel = [ordered]@{}
    $total = 0; $emDia = 0; $adiadas = 0
    foreach ($k in @($etapas.Keys)) {
        if ($abasArquivo -notcontains $k) { continue }
        $itens = @()
        try { $itens = @(& $etapas[$k]) }
        catch { Write-Log ('[FALHOU] Análise de {0}: {1}' -f $TitulosPadrao[$k], $_.Exception.Message); continue }
        $escolhidos = @()
        foreach ($it in $itens) {
            if (-not $it) { continue }
            if (-not $chaves.ContainsKey((Chave-Item $it.Tipo $it.Id $it.Acao))) { continue }
            if ($it.Estado) { $emDia++; continue }
            if ($it.Tipo -eq 'Limpeza' -and -not (Limpeza-Vencida $it.Id)) { $adiadas++; continue }
            $escolhidos += $it
        }
        if ($escolhidos.Count -gt 0) { $sel[$k] = $escolhidos; $total += $escolhidos.Count }
    }
    # Os itens já otimizados têm outra ação (Reativar/Reverter) e por isso não casam com o arquivo
    $casados = $total + $emDia + $adiadas
    $foraDoModo = @($lista | Where-Object { @('Programas', 'Arquivos') -contains [string]$_.Aba }).Count
    $emDia += [Math]::Max(0, $lista.Count - $casados - $foraDoModo)
    if ($foraDoModo -gt 0) { Write-Log ('   {0} item(ns) de Programas/Arquivos ignorados: só podem ser aplicados pela janela.' -f $foraDoModo) }
    Write-Log ('{0} item(ns) no arquivo: {1} a aplicar agora, {2} já em dia ou inexistentes neste PC, {3} limpeza(s) feita(s) há pouco (ficam para depois).' -f $lista.Count, $total, $emDia, $adiadas)

    $res = @{ Ok = 0; Falhas = 0; Pulados = 0; Ganho = [int64]0 }
    if ($total -gt 0) {
        $script:Canal = [hashtable]::Synchronized(@{
            Logs = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
            Cancelar = $false; N = 0; Item = ''; Dica = ''; Pct = -1; InicioItem = (Get-Date); Status = ''; Resultado = $null
        })
        # Ponto de restauração só quando há algo além de limpeza
        $criarPonto = (@($sel.Keys | Where-Object { $_ -ne 'Limpeza' }).Count -gt 0)
        & $RotinaAplicar -Sel $sel -Ordem $OrdemAplicacao -CriarPonto $criarPonto -Titulos $TitulosPadrao -Definitivo $false | Out-Null
        if ($script:Canal.Resultado) { $res = $script:Canal.Resultado }
        foreach ($it in @($sel['Limpeza'])) { if ($it) { Marcar-LimpezaFeita $it.Id } }
        if ($res.Ok -gt 0 -and $criarPonto) { Write-Log 'Reinicie o computador quando for conveniente para tudo ter efeito (o Otimizador nunca reinicia sozinho neste modo).' }
    } else {
        Write-Log 'Tudo em dia: nada a aplicar.'
    }
    Copiar-LogParaRede $caminho

    if (-not $mostrarResumo -and ($res.Ok -gt 0 -or $res.Falhas -gt 0)) {
        $aviso = 'Seleção da rede aplicada: {0} item(ns), {1} falha(s).' -f $res.Ok, $res.Falhas
        if ($res.Ok -gt 0 -and $criarPonto) { $aviso += ' Reinicie quando for conveniente.' }
        Mostrar-Notificacao 'Otimizador do Windows' $aviso
    }

    if ($mostrarResumo) {
        $texto = "Seleção aplicada neste computador.`r`n`r`n{0} item(ns) aplicado(s), {1} falha(s), {2} já estavam em dia.`r`nEspaço liberado: {3}`r`n`r`nRegistro: {4}" -f $res.Ok, $res.Falhas, $emDia, (Format-Tam $res.Ganho), $script:LogArq
        $manuais = @($res.Manuais | Where-Object { $_ })
        if ($manuais.Count -gt 0) { $texto += "`r`n`r`nO Windows não deixa programas mudarem estes itens. Faça à mão:`r`n- " + ($manuais -join "`r`n- ") }
        if ($res.Ok -gt 0) { $texto += "`r`n`r`nReinicie o computador quando for conveniente." }
        $icone = 'Information'
        if ($res.Falhas -gt 0) { $icone = 'Warning' }
        [System.Windows.Forms.MessageBox]::Show($texto, $TituloApp, 'OK', $icone) | Out-Null
    }
    if ($res.Falhas -gt 0) { return 2 }
    return 0
}

# ---------- Cache de navegadores ----------

# Pastas que grandes atualizações e o Assistente de Atualização deixam na raiz do disco
function Get-PastasSobrasUpgrade {
    foreach ($n in @('$WinREAgent', '$SysReset', '$Windows.~WS', '$GetCurrent')) {
        $p = Join-Path $env:SystemDrive $n
        if (Test-Path -LiteralPath $p) { $p }
    }
}

function Get-PastasCacheNavegador {
    $pastas = @()
    $bases = @(
        (Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\User Data'),
        (Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\User Data')
    )
    foreach ($base in $bases) {
        if (-not (Test-Path -LiteralPath $base)) { continue }
        foreach ($perfil in @(Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue)) {
            foreach ($sub in @('Cache', 'Code Cache', 'GPUCache')) {
                $p = Join-Path $perfil.FullName $sub
                if (Test-Path -LiteralPath $p) { $pastas += $p }
            }
        }
    }
    $ff = Join-Path $env:LOCALAPPDATA 'Mozilla\Firefox\Profiles'
    if (Test-Path -LiteralPath $ff) {
        foreach ($perfil in @(Get-ChildItem -LiteralPath $ff -Directory -ErrorAction SilentlyContinue)) {
            $p = Join-Path $perfil.FullName 'cache2'
            if (Test-Path -LiteralPath $p) { $pastas += $p }
        }
    }
    return $pastas
}

# Navegadores cujo cache o Otimizador limpa (nome do processo -> nome amigável)
$NavegadoresConhecidos = [ordered]@{ chrome = 'Google Chrome'; msedge = 'Microsoft Edge'; firefox = 'Mozilla Firefox'; brave = 'Brave' }

# Processos dos navegadores na sessão de quem está usando o PC (o cache limpo é o desta conta)
function Get-NavegadoresAbertos {
    $sessao = [System.Diagnostics.Process]::GetCurrentProcess().SessionId
    return @(Get-Process -Name @($NavegadoresConhecidos.Keys) -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $sessao })
}

# "Google Chrome", "Microsoft Edge (em segundo plano)"...
function Get-DescricaoNavegadores($processos) {
    $nomes = @()
    foreach ($g in @($processos | Group-Object -Property ProcessName)) {
        $nome = $NavegadoresConhecidos[$g.Name.ToLower()]
        if (-not $nome) { $nome = $g.Name }
        $comJanela = @($g.Group | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }).Count -gt 0
        if (-not $comJanela) { $nome += ' (em segundo plano)' }
        $nomes += $nome
    }
    return $nomes
}

# Fecha as janelas como se o usuário clicasse no X (o navegador salva a sessão);
# o que sobrar depois de 15 s, e os processos em segundo plano, são encerrados.
function Fechar-Navegadores {
    $limite = (Get-Date).AddSeconds(15)
    while ((Get-Date) -lt $limite) {
        $comJanela = @(Get-NavegadoresAbertos | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero })
        if ($comJanela.Count -eq 0) { break }
        foreach ($p in $comJanela) { try { [void]$p.CloseMainWindow() } catch { } }
        for ($i = 0; $i -lt 10; $i++) { Start-Sleep -Milliseconds 100; [System.Windows.Forms.Application]::DoEvents() }
    }
    foreach ($p in @(Get-NavegadoresAbertos)) { try { $p.Kill() } catch { } }
    for ($i = 0; $i -lt 30 -and @(Get-NavegadoresAbertos).Count -gt 0; $i++) {
        Start-Sleep -Milliseconds 100; [System.Windows.Forms.Application]::DoEvents()
    }
    return (@(Get-NavegadoresAbertos).Count -eq 0)
}

# ============================================================
#  VISÃO GERAL (diagnóstico de hardware, segurança e atualizações)
# ============================================================

function Add-Linha($lista, [string]$texto, $cor) { [void]$lista.Add(@($texto, $cor)) }
function Add-Rec($lista, [int]$sev, [string]$texto) { [void]$lista.Add(@($sev, $texto)) }

function Test-CpuWin11([string]$nome) {
    # Estimativa pelo nome do processador: $true / $false / $null (não deu para saber)
    if ($nome -match 'Core\(TM\) i[3579]-(\d{4,5})') {
        $num = $Matches[1]
        if ($num.Length -eq 5) { $ger = [int]$num.Substring(0, 2) }
        elseif ($num.StartsWith('1')) { $ger = 10 + [int]$num.Substring(1, 1) }   # ex.: i5-1035G1 (10a), i7-1165G7 (11a)
        else { $ger = [int]$num.Substring(0, 1) }
        return ($ger -ge 8)
    }
    if ($nome -match 'Core\(TM\) Ultra|Core\(TM\) [3579] ') { return $true }
    if ($nome -match 'Core\(TM\)2|Core\(TM\) i[3579] CPU|Pentium\(R\) (4|D|Dual)|Athlon\(tm\) (64|II)|Phenom') { return $false }
    if ($nome -match 'Ryzen (Threadripper )?\d* ?(PRO )?(\d)\d{3}') { return ([int]$Matches[3] -ge 2) }
    return $null
}

function Analisar-VisaoGeral {
    $recs = New-Object System.Collections.ArrayList
    $secoes = New-Object System.Collections.ArrayList
    $script:Diag = @{ TipoDiscoSistema = '?'; Notebook = $false; PathFaltando = @() }

    # ---------------- SISTEMA ----------------
    Set-Status 'Analisando: sistema...'
    $l = New-Object System.Collections.ArrayList
    $os  = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction SilentlyContinue
    $cs  = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue
    $cpu = Get-CimInstance -ClassName Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $cv  = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
    $script:Diag.Notebook = [bool](Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue)
    $build = [int]$cv.CurrentBuild
    $ehWin11 = ($build -ge 22000)
    $versao = [string]$cv.DisplayVersion
    if (-not $versao) { $versao = [string]$cv.ReleaseId }
    $edicao = [string]$cv.EditionID
    $cpuNome = ([string]$cpu.Name).Trim()

    Add-Linha $l ('Windows: {0}  (versão {1}, build {2}.{3})' -f $os.Caption, $versao, $cv.CurrentBuild, $cv.UBR) $CorTexto
    $tipoPc = 'computador de mesa'
    if ($script:Diag.Notebook) { $tipoPc = 'notebook' }
    Add-Linha $l ('Computador: {0} {1}  ({2})' -f $cs.Manufacturer, $cs.Model, $tipoPc) $CorTexto
    Add-Linha $l ('Processador: {0}  ({1} núcleos / {2} threads)' -f $cpuNome, $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors) $CorTexto

    # Memória
    $ramGB = [math]::Round([double]$cs.TotalPhysicalMemory / 1GB, 1)
    $livreRamGB = [math]::Round([double]$os.FreePhysicalMemory * 1KB / 1GB, 1)
    $usoRam = 0
    if ($ramGB -gt 0) { $usoRam = [math]::Round((1 - $livreRamGB / $ramGB) * 100) }
    $cor = $CorOk
    if ($ramGB -lt 3.5) {
        $cor = $CorRuim
        Add-Rec $recs 0 ('O computador tem só {0} GB de memória RAM, abaixo do mínimo para o Windows funcionar bem. Aumentar para 8 GB é barato e faz muita diferença.' -f $ramGB)
    } elseif ($ramGB -lt 7.5) {
        $cor = $CorAviso
        Add-Rec $recs 1 ('O computador tem {0} GB de memória RAM. Com 8 GB ou mais ele fica bem mais folgado com navegador e programas abertos ao mesmo tempo. É um upgrade barato.' -f $ramGB)
    }
    Add-Linha $l ('Memória RAM: {0} GB  ({1}% em uso agora)' -f $ramGB, $usoRam) $cor

    # Tempo ligado
    if ($os.LastBootUpTime) {
        $ligado = (Get-Date) - $os.LastBootUpTime
        $cor = $CorTexto
        if ($ligado.TotalDays -ge 7) {
            $cor = $CorAviso
            Add-Rec $recs 1 ('O computador está há {0} dias sem reiniciar. Reinicie de vez em quando (Reiniciar, não Desligar: com a Inicialização Rápida, desligar não limpa a memória).' -f [int][math]::Floor($ligado.TotalDays))
        }
        Add-Linha $l ('Ligado há: {0} dia(s) e {1} hora(s) desde o último reinício' -f [int][math]::Floor($ligado.TotalDays), $ligado.Hours) $cor
    }

    # Tempo de inicialização (registrado pelo próprio Windows)
    $tempos = @()
    try {
        $eventos = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100 } -MaxEvents 5 -ErrorAction Stop)
        foreach ($ev in $eventos) {
            $x = [xml]$ev.ToXml()
            $d = @($x.Event.EventData.Data | Where-Object { $_.Name -eq 'BootTime' })
            if ($d.Count -gt 0) { $tempos += ([double]$d[0].InnerText / 1000) }
        }
    } catch { }
    if ($tempos.Count -gt 0) {
        $ultimo = [math]::Round($tempos[0])
        $media = [math]::Round(($tempos | Measure-Object -Average).Average)
        $cor = $CorOk
        if ($media -gt 120) {
            $cor = $CorRuim
            Add-Rec $recs 1 ('A inicialização está levando cerca de {0} segundos. Desativar programas na aba Inicialização ajuda; com HD mecânico, trocar por SSD é o que mais resolve.' -f $media)
        } elseif ($media -gt 60) {
            $cor = $CorAviso
        }
        Add-Linha $l ('Tempo de inicialização: último {0} s, média das últimas {1}: {2} s' -f $ultimo, $tempos.Count, $media) $cor
    }

    # Compatibilidade com o Windows 11
    $compat = $null
    $motivos = @()
    $sbTexto = ''
    if (-not $ehWin11) {
        $tpm = $null
        try { $tpm = Get-CimInstance -Namespace 'root\cimv2\security\microsofttpm' -ClassName Win32_Tpm -ErrorAction Stop } catch { }
        if (-not $tpm) { $motivos += 'sem chip TPM (ou desligado na BIOS)' }
        elseif (-not ([string]$tpm.SpecVersion).StartsWith('2.0')) { $motivos += ('TPM versão {0} (precisa 2.0)' -f (([string]$tpm.SpecVersion) -split ',')[0]) }
        try {
            if (-not (Confirm-SecureBootUEFI -ErrorAction Stop)) { $sbTexto = 'A Inicialização Segura está desligada (dá para ligar na BIOS).' }
        } catch {
            $motivos += 'BIOS no modo antigo (Legacy), precisa UEFI'
        }
        if ($ramGB -lt 3.5) { $motivos += 'menos de 4 GB de RAM' }
        if ((New-Object System.IO.DriveInfo ($env:SystemDrive)).TotalSize -lt 60GB) { $motivos += 'disco menor que 64 GB' }
        $cpuOk = Test-CpuWin11 $cpuNome
        if ($cpuOk -eq $false) { $motivos += 'processador antigo demais' }
        if ($motivos.Count -gt 0) { $compat = $false }
        elseif ($null -eq $cpuOk) { $compat = $null }
        else { $compat = $true }
    }

    # Prazo de suporte
    $fim = $null
    if ($edicao -match 'Enterprise|Education|IoT|Server') {
        Add-Linha $l ('Suporte: edição {0} tem prazo próprio (não verificado aqui).' -f $edicao) $CorSuave
    } elseif (-not $ehWin11) {
        $fim = [datetime]'2025-10-14'
    } else {
        $tabela = @{ '21H2' = '2023-10-10'; '22H2' = '2024-10-08'; '23H2' = '2025-11-11'; '24H2' = '2026-10-13'; '25H2' = '2027-10-12' }
        if ($tabela.ContainsKey($versao)) { $fim = [datetime]$tabela[$versao] }
    }
    $semSuporte = $false
    if ($fim) {
        if ($fim -lt (Get-Date)) {
            $semSuporte = $true
            Add-Linha $l ('Suporte: TERMINOU em {0:dd/MM/yyyy}. Esta versão não recebe mais atualizações de segurança.' -f $fim) $CorRuim
            if (-not $ehWin11) {
                if ($compat -eq $true) {
                    Add-Rec $recs 0 'O Windows 10 não recebe mais atualizações de segurança desde 14/10/2025. Este PC parece compatível com o Windows 11: o upgrade é gratuito pelo Windows Update (Configurações > Atualização e Segurança).'
                } elseif ($compat -eq $false) {
                    Add-Rec $recs 0 'O Windows 10 não recebe mais atualizações de segurança desde 14/10/2025, e este PC não atende aos requisitos do Windows 11. Opções: o programa ESU da Microsoft (atualizações estendidas pagas, para empresas) ou planejar a troca do computador. Até lá, mantenha um antivírus ativo.'
                } else {
                    Add-Rec $recs 0 'O Windows 10 não recebe mais atualizações de segurança desde 14/10/2025. Confira se o PC aceita o Windows 11 com o app "Verificação de Integridade do PC" da Microsoft.'
                }
            } else {
                Add-Rec $recs 0 ('Esta versão do Windows 11 ({0}) não recebe mais atualizações de segurança. Instale a versão mais nova pelo Windows Update.' -f $versao)
            }
        } elseif (($fim - (Get-Date)).TotalDays -lt 120) {
            Add-Linha $l ('Suporte: termina em {0:dd/MM/yyyy}' -f $fim) $CorAviso
            Add-Rec $recs 1 ('O suporte desta versão do Windows termina em {0:dd/MM/yyyy}. Atualize para a versão mais nova antes disso.' -f $fim)
        } else {
            Add-Linha $l ('Suporte: com atualizações de segurança até {0:dd/MM/yyyy}' -f $fim) $CorOk
        }
    }
    if (-not $ehWin11) {
        if ($compat -eq $true) { Add-Linha $l 'Windows 11: provavelmente compatível (upgrade gratuito).' $CorOk }
        elseif ($compat -eq $false) { Add-Linha $l ('Windows 11: não compatível - {0}.' -f ($motivos -join '; ')) $CorRuim }
        else { Add-Linha $l ('Windows 11: requisitos básicos OK, mas não deu para confirmar o processador ({0}).' -f $cpuNome) $CorAviso }
        if ($sbTexto) { Add-Linha $l ('   ' + $sbTexto) $CorSuave }
    }
    [void]$secoes.Add(@('SISTEMA', $l))

    # ---------------- DISCOS ----------------
    Set-Status 'Analisando: discos...'
    $l = New-Object System.Collections.ArrayList
    $numSistema = $null
    try { $numSistema = (Get-Partition -DriveLetter ($env:SystemDrive.TrimEnd(':')) -ErrorAction Stop | Get-Disk -ErrorAction Stop).Number } catch { }
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object -Property DeviceId)) {
        $tipo = [string]$d.MediaType
        if (@('HDD', 'SSD', 'SCM') -notcontains $tipo) {
            if ($d.SpindleSpeed -eq 0) { $tipo = 'SSD' }
            elseif ($d.SpindleSpeed -gt 0 -and $d.SpindleSpeed -lt 20000) { $tipo = 'HDD' }
            else { $tipo = '?' }
        }
        if ($tipo -eq 'SCM') { $tipo = 'SSD' }
        $tipoTxt = @{ 'SSD' = 'SSD'; 'HDD' = 'HD mecânico'; '?' = 'tipo não identificado' }[$tipo]
        $ehSistema = ($null -ne $numSistema -and [string]$d.DeviceId -eq [string]$numSistema)
        if ($ehSistema) { $script:Diag.TipoDiscoSistema = $tipo }
        $saude = [string]$d.HealthStatus
        $saudeTxt = @{ 'Healthy' = 'saudável'; 'Warning' = 'ALERTA'; 'Unhealthy' = 'COM DEFEITO' }[$saude]
        if (-not $saudeTxt) { $saudeTxt = $saude }
        $cor = $CorOk
        if ($saude -and $saude -ne 'Healthy') { $cor = $CorRuim }
        $marca = ''
        if ($ehSistema) { $marca = '   [disco do Windows]' }
        Add-Linha $l ('{0}{1}' -f $d.FriendlyName, $marca) $CorTexto
        Add-Linha $l ('   {0}, {1}, conexão {2}, saúde: {3}' -f $tipoTxt, (Format-Tam ([double]$d.Size)), $d.BusType, $saudeTxt) $cor

        $rel = $null
        try { $rel = $d | Get-StorageReliabilityCounter -ErrorAction Stop } catch { }
        if ($rel) {
            $extras = @()
            if ($rel.Temperature -gt 0) { $extras += ('temperatura {0} °C' -f $rel.Temperature) }
            if ($rel.Wear -gt 0) { $extras += ('desgaste {0}%' -f $rel.Wear) }
            if ($rel.PowerOnHours -gt 0) { $extras += ('{0:N0} horas de uso' -f $rel.PowerOnHours) }
            if ($rel.ReadErrorsUncorrected -gt 0) { $extras += ('{0} erros de leitura' -f $rel.ReadErrorsUncorrected) }
            if ($extras.Count -gt 0) { Add-Linha $l ('   ' + ($extras -join ', ')) $CorSuave }
            if ($rel.ReadErrorsUncorrected -gt 0) {
                Add-Rec $recs 0 ('O disco "{0}" tem erros de leitura não corrigidos. Faça backup dos dados importantes agora e planeje trocar o disco.' -f $d.FriendlyName)
            }
            if ($rel.Wear -ge 80) {
                Add-Rec $recs 1 ('O SSD "{0}" está com {1}% de desgaste. Planeje a troca e mantenha backup em dia.' -f $d.FriendlyName, $rel.Wear)
            }
            if ($rel.Temperature -ge 60) {
                Add-Rec $recs 1 ('O disco "{0}" está quente ({1} °C). Verifique a ventilação do gabinete e a poeira.' -f $d.FriendlyName, $rel.Temperature)
            }
        }
        if ($saude -and $saude -ne 'Healthy') {
            Add-Rec $recs 0 ('O disco "{0}" está com saúde "{1}". Faça backup dos dados agora e troque o disco o quanto antes.' -f $d.FriendlyName, $saudeTxt)
        }
        if ($ehSistema -and $tipo -eq 'HDD') {
            Add-Rec $recs 1 'O Windows está num HD mecânico. Trocar por um SSD é a melhoria que mais deixa o computador rápido: o Windows e os programas passam a abrir várias vezes mais depressa. Um SSD de 240 a 480 GB custa pouco, e dá para clonar o disco atual sem reinstalar nada.'
        }
    }
    try {
        $falhas = @(Get-CimInstance -Namespace 'root\wmi' -ClassName MSStorageDriver_FailurePredictStatus -ErrorAction Stop | Where-Object { $_.PredictFailure })
        if ($falhas.Count -gt 0) {
            Add-Linha $l 'SMART: um disco está PREVENDO FALHA' $CorRuim
            Add-Rec $recs 0 'O próprio disco (SMART) está avisando que pode falhar em breve. Faça backup de tudo o que é importante HOJE e troque o disco.'
        } else {
            Add-Linha $l 'SMART: nenhum disco prevendo falha' $CorOk
        }
    } catch { }
    $di = New-Object System.IO.DriveInfo ($env:SystemDrive)
    $pctLivre = [math]::Round($di.AvailableFreeSpace / $di.TotalSize * 100)
    $cor = $CorOk
    if ($pctLivre -lt 10) {
        $cor = $CorRuim
        Add-Rec $recs 0 ('O disco {0} está quase cheio ({1}% livre). Com pouco espaço o Windows fica lento e as atualizações falham. Use as abas Limpeza de disco e Arquivos grandes.' -f $env:SystemDrive, $pctLivre)
    } elseif ($pctLivre -lt 20) {
        $cor = $CorAviso
        Add-Rec $recs 1 ('O disco {0} tem só {1}% livre. Use as abas Limpeza de disco e Arquivos grandes para liberar espaço.' -f $env:SystemDrive, $pctLivre)
    }
    Add-Linha $l ('Espaço livre em {0} {1} de {2} ({3}%)' -f $env:SystemDrive, (Format-Tam $di.AvailableFreeSpace), (Format-Tam $di.TotalSize), $pctLivre) $cor
    [void]$secoes.Add(@('DISCOS', $l))

    # ---------------- SEGURANÇA ----------------
    Set-Status 'Analisando: segurança...'
    $l = New-Object System.Collections.ArrayList
    $algumAtivo = $false
    foreach ($av in @(Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName AntiVirusProduct -ErrorAction SilentlyContinue)) {
        $hex = '{0:X6}' -f [int]$av.productState
        $hex = $hex.Substring($hex.Length - 6)
        $ativo = @('10', '11') -contains $hex.Substring(2, 2)
        $atualizado = ($hex.Substring(4, 2) -eq '00')
        if ($ativo) { $algumAtivo = $true }
        $txtA = 'DESLIGADO'
        if ($ativo) { $txtA = 'ligado' }
        $txtU = 'DESATUALIZADO'
        if ($atualizado) { $txtU = 'atualizado' }
        $cor = $CorOk
        if (-not $ativo) { $cor = $CorRuim } elseif (-not $atualizado) { $cor = $CorAviso }
        Add-Linha $l ('Antivírus {0}: {1}, {2}' -f $av.displayName, $txtA, $txtU) $cor
        if ($ativo -and -not $atualizado) {
            Add-Rec $recs 1 ('O antivírus {0} está desatualizado. Abra-o e atualize as definições de vírus.' -f $av.displayName)
        }
    }
    if (-not $algumAtivo) {
        Add-Linha $l 'Nenhum antivírus ligado' $CorRuim
        Add-Rec $recs 0 'Nenhum antivírus está ligado. Um computador sem proteção, ainda mais um que acessa a internet ou mexe com pagamentos, fica exposto a vírus e sequestro de dados. Religue o Windows Defender (botão "Abrir Segurança do Windows" abaixo > Proteção contra vírus e ameaças) ou instale outro antivírus.'
    }
    $fwDesligado = @(Get-NetFirewallProfile -ErrorAction SilentlyContinue | Where-Object { [string]$_.Enabled -eq 'False' } | ForEach-Object { $_.Name })
    if ($fwDesligado.Count -gt 0) {
        Add-Linha $l ('Firewall: DESLIGADO ({0})' -f ($fwDesligado -join ', ')) $CorRuim
        Add-Rec $recs 1 ('O Firewall do Windows está desligado ({0}). Ele bloqueia acessos indevidos pela rede e não deixa o PC mais lento: deixe ligado.' -f ($fwDesligado -join ', '))
    } else {
        Add-Linha $l 'Firewall: ligado' $CorOk
    }
    [void]$secoes.Add(@('SEGURANÇA', $l))

    # ---------------- ATUALIZAÇÕES E MANUTENÇÃO ----------------
    Set-Status 'Analisando: atualizações...'
    $l = New-Object System.Collections.ArrayList
    $wu = Get-Service -Name wuauserv -ErrorAction SilentlyContinue
    if ($wu -and [string]$wu.StartType -eq 'Disabled') {
        Add-Linha $l 'Windows Update: serviço DESATIVADO' $CorRuim
        Add-Rec $recs 0 'O serviço Windows Update está DESATIVADO: o computador não recebe correções de segurança. Para religar: tecla Windows + R, digite services.msc, abra "Windows Update" e mude o "Tipo de inicialização" para Manual.'
    } elseif ($wu) {
        Add-Linha $l 'Windows Update: serviço funcionando' $CorOk
    }
    $ultima = $null
    try { $ultima = Get-HotFix -ErrorAction Stop | Where-Object { $_.InstalledOn } | Sort-Object -Property InstalledOn -Descending | Select-Object -First 1 } catch { }
    if ($ultima) {
        $dias = [int]((Get-Date) - $ultima.InstalledOn).TotalDays
        $cor = $CorOk
        if ($dias -gt 60) {
            $cor = $CorAviso
            if (-not $semSuporte) { Add-Rec $recs 1 ('A última atualização do Windows foi instalada há {0} dias. Abra o Windows Update e instale o que estiver pendente.' -f $dias) }
        }
        Add-Linha $l ('Última atualização instalada: {0:dd/MM/yyyy} ({1}, há {2} dias)' -f $ultima.InstalledOn, $ultima.HotFixID, $dias) $cor
    }
    $reinicioPendente = (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or
                        (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')
    if ($reinicioPendente) {
        Add-Linha $l 'Há atualizações esperando o computador reiniciar' $CorAviso
        Add-Rec $recs 1 'Há atualizações esperando o computador reiniciar para terminar de instalar. Use Reiniciar (não Desligar).'
    }
    $script:Diag.PathFaltando = @(Get-PathFaltando)
    if ($script:Diag.PathFaltando.Count -gt 0) {
        Add-Linha $l ('PATH do sistema: faltam {0}' -f ($script:Diag.PathFaltando -join ', ')) $CorRuim
        Add-Rec $recs 1 'Faltam pastas do Windows na variável PATH do sistema. Por isso apareceu o erro "powershell não é reconhecido", e outros programas podem falhar igual. Use o botão "Corrigir PATH do sistema" abaixo.'
    } else {
        Add-Linha $l 'PATH do sistema: completo' $CorOk
    }
    if (Test-LimpezaAgendada) { Add-Linha $l 'Limpeza automática mensal: ativada' $CorOk }
    else { Add-Linha $l 'Limpeza automática mensal: não agendada (aba Privacidade e ajustes)' $CorSuave }
    [void]$secoes.Add(@('ATUALIZAÇÕES E MANUTENÇÃO', $l))

    return @{ Recs = $recs; Secoes = $secoes }
}

# ============================================================
#  ANÁLISE (cada função devolve a lista de itens de uma aba)
# ============================================================

function Get-ItensApps {
    $script:Perfis = Get-Perfis
    $itens = @()
    # Nome traduzido de cada app, como aparece no menu Iniciar (ex.: "Microsoft To Do")
    $nomesIniciar = @{}
    try {
        foreach ($a in @(Get-StartApps -ErrorAction Stop)) {
            if ([string]$a.AppID -match '^([^!\\]+_[a-z0-9]{13})!') {
                if (-not $nomesIniciar.ContainsKey($Matches[1])) { $nomesIniciar[$Matches[1]] = [string]$a.Name }
            }
        }
    } catch { }
    $pacotes = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object {
        -not $_.IsFramework -and -not $_.NonRemovable -and $_.SignatureKind -ne 'System'
    })
    foreach ($g in ($pacotes | Group-Object -Property Name)) {
        $nomePac = $g.Name
        if (Test-Casa $nomePac $AppsProtegidos) { continue }
        # Registro órfão de conta apagada não conta como instalado
        $temInfo = @($g.Group | Where-Object { $_.PackageUserInformation }).Count -gt 0
        if ($temInfo -and @(Get-ContasComApp $g.Group).Count -eq 0) { continue }
        $conhecido = $null
        foreach ($c in $CatalogoApps) { if ($nomePac -like $c[0]) { $conhecido = $c; break } }
        if ($conhecido) {
            $nome = $conhecido[1]; $desc = $conhecido[2]; $nivel = $conhecido[3]
        } else {
            $nome = $nomePac; $desc = 'App instalado que não está na lista de conhecidos. Remova só se tiver certeza.'; $nivel = 'Opcional'
            $familia = [string]$g.Group[0].PackageFamilyName
            if ($familia -and $nomesIniciar.ContainsKey($familia)) { $nome = $nomesIniciar[$familia] }
        }
        $itens += Novo-Item 'App' $nomePac $nome $desc $nomePac 'Remover' $nivel ($nivel -eq 'Recomendado') ([bool]$conhecido)
    }
    return $itens | Sort-Object -Property @{ Expression = { Ordem-Nivel $_.Nivel } }, Nome
}

function Get-ItensProgramas {
    $chaves = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $vistos = @{}
    $itens = @()
    foreach ($ch in $chaves) {
        foreach ($p in @(Get-ItemProperty -Path $ch -ErrorAction SilentlyContinue)) {
            $nome = [string]$p.DisplayName
            if (-not $nome -or -not $p.UninstallString) { continue }
            if ($p.SystemComponent -eq 1 -or $p.ParentKeyName) { continue }
            if (@('Update', 'Hotfix', 'Security Update') -contains $p.ReleaseType) { continue }
            if ($vistos.ContainsKey($nome)) { continue }
            $vistos[$nome] = $true

            $nivel = 'Opcional'
            $desc = ''
            foreach ($c in $CatalogoProgramas) { if ($nome -like $c[0]) { $desc = $c[1]; $nivel = $c[2]; break } }
            $partes = @()
            if ($p.Publisher) { $partes += [string]$p.Publisher }
            if ($p.DisplayVersion) { $partes += ('versão {0}' -f $p.DisplayVersion) }
            if ($desc) { $partes += $desc }
            $tam = ''
            $bytesPrograma = $null
            if ($p.EstimatedSize) { $bytesPrograma = [int64]([double]$p.EstimatedSize * 1KB); $tam = Format-Tam $bytesPrograma }
            # Programa "fantasma": continua na lista, mas o desinstalador não existe mais.
            # Programas MSI (msiexec) ficam de fora: o Windows Installer cuida deles.
            $desinst = [string]$p.UninstallString
            $aindaInstalado = $false
            foreach ($pista in @([string]$p.InstallLocation, ([string]$p.DisplayIcon -replace ',\s*-?\d+$', '').Trim('"'))) {
                if ($pista -and $pista -match '^[A-Za-z]:\\' -and (Test-Path -LiteralPath $pista)) { $aindaInstalado = $true }
            }
            if (-not $aindaInstalado -and $desinst -notmatch '(?i)msiexec' -and (Test-ComandoQuebrado $desinst)) {
                $chave = [string]$p.PSPath -replace '^Microsoft\.PowerShell\.Core\\Registry::HKEY_LOCAL_MACHINE', 'HKLM:' -replace '^Microsoft\.PowerShell\.Core\\Registry::HKEY_CURRENT_USER', 'HKCU:'
                $textoDesc = 'O desinstalador não existe mais: o programa já foi apagado, mas continua na lista de programas instalados.  ({0})' -f (@(Get-CandidatosComando $desinst)[0])
                $itens += Novo-Item 'Programa' $nome $nome $textoDesc 'Desinstalador não encontrado' $AcaoRemoverLista 'Recomendado' $true $chave
                continue
            }
            $itPrograma = Novo-Item 'Programa' $nome $nome ($partes -join '  -  ') $tam 'Desinstalar' $nivel ($nivel -eq 'Recomendado') $desinst
            $itPrograma.Bytes = $bytesPrograma
            $itens += $itPrograma
        }
    }
    return $itens | Sort-Object -Property @{ Expression = { Ordem-Nivel $_.Nivel } }, Nome
}

function Get-StartupAtivo($chaveAprov, $nome) {
    $v = Ler-Reg $chaveAprov $nome
    if ($v -is [byte[]] -and $v.Length -gt 0) { return (($v[0] -band 1) -eq 0) }
    return $true
}

function Set-StartupAtivo($chaveAprov, $nome, [bool]$ativo) {
    if (-not (Test-Path -Path $chaveAprov)) { New-Item -Path $chaveAprov -Force -ErrorAction Stop | Out-Null }
    if ($ativo) {
        $bytes = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    } else {
        $bytes = [byte[]](@(3, 0, 0, 0) + [BitConverter]::GetBytes([DateTime]::Now.ToFileTime()))
    }
    New-ItemProperty -Path $chaveAprov -Name $nome -Value $bytes -PropertyType Binary -Force -ErrorAction Stop | Out-Null
}

# O Edge recria a entrada MicrosoftEdgeAutoLaunch_* (ou a religa) toda vez que
# abre, enquanto a "Inicialização rápida" (Startup Boost) dele estiver ligada.
# A política StartupBoostEnabled = 0 desliga o recurso de vez.
function Test-InicializacaoRapidaEdgeDesligada {
    return ((Ler-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'StartupBoostEnabled') -eq 0)
}

function Set-InicializacaoRapidaEdge([bool]$ativa) {
    $chave = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
    if ($ativa) { Apagar-Reg $chave 'StartupBoostEnabled' }
    else { Gravar-Reg $chave 'StartupBoostEnabled' 0 'DWord' }
}

function Get-ItensInicio {
    $aprovBase = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
    $fontes = @(
        @{ Tipo = 'Reg';   Local = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run';             Aprov = "HKCU:\$aprovBase\Run";           Onde = 'Só este usuário' },
        @{ Tipo = 'Reg';   Local = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run';             Aprov = "HKLM:\$aprovBase\Run";           Onde = 'Todos os usuários' },
        @{ Tipo = 'Reg';   Local = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Aprov = "HKLM:\$aprovBase\Run32";         Onde = 'Todos os usuários (32 bits)' },
        @{ Tipo = 'Pasta'; Local = [Environment]::GetFolderPath('Startup');                           Aprov = "HKCU:\$aprovBase\StartupFolder"; Onde = 'Pasta Inicializar (este usuário)' },
        @{ Tipo = 'Pasta'; Local = [Environment]::GetFolderPath('CommonStartup');                     Aprov = "HKLM:\$aprovBase\StartupFolder"; Onde = 'Pasta Inicializar (todos)' }
    )
    $itens = @()
    foreach ($f in $fontes) {
        $entradas = @()
        if ($f.Tipo -eq 'Reg') {
            $chave = Get-Item -LiteralPath $f.Local -ErrorAction SilentlyContinue
            if (-not $chave) { continue }
            foreach ($n in $chave.GetValueNames()) {
                if ($n) { $entradas += ,@($n, [string]$chave.GetValue($n)) }
            }
        } else {
            if (-not $f.Local -or -not (Test-Path -LiteralPath $f.Local)) { continue }
            foreach ($arq in @(Get-ChildItem -LiteralPath $f.Local -File -Force -ErrorAction SilentlyContinue)) {
                if ($arq.Name -ne 'desktop.ini') { $entradas += ,@($arq.Name, $arq.FullName) }
            }
        }
        foreach ($e in $entradas) {
            $nome = $e[0]; $cmd = $e[1]
            if ((Test-Casa $nome $InicioOcultos) -or (Test-Casa $cmd $InicioOcultos)) { continue }
            $alvo = $cmd
            if ($f.Tipo -eq 'Pasta') { $alvo = Get-DestinoAtalho $cmd }
            # Compara com o nome da entrada e o nome do executável, nunca com o caminho
            # inteiro: '*AMD*' casava com "ProgramData" e marcava qualquer atalho da
            # pasta Inicializar como driver AMD.
            $exe = ''
            if ($alvo) { $exe = @(([string](Split-Comando $alvo)[0]) -split '[\\/]')[-1] }
            $nivel = 'Opcional'; $desc = ''
            foreach ($c in $CatalogoInicio) {
                if ($nome -like $c[0] -or ($exe -and $exe -like $c[0])) { $desc = $c[1]; $nivel = $c[2]; break }
            }
            $ativo = Get-StartupAtivo $f.Aprov $nome
            # O Edge religa a própria entrada enquanto a Inicialização rápida dele estiver ligada
            if ($nome -like '*EdgeAutoLaunch*' -and -not (Test-InicializacaoRapidaEdgeDesligada)) { $ativo = $true }
            $dados = @{ Aprov = $f.Aprov; Valor = $nome; Tipo = $f.Tipo; Local = $f.Local; Arquivo = $cmd }
            # Entrada quebrada: aponta para um programa que não existe mais
            if ($alvo -and (Test-ComandoQuebrado $alvo)) {
                $textoDesc = 'O programa não existe mais: a entrada só gera erro ou atraso ao ligar o PC.  {0}  -  {1}' -f $f.Onde, $alvo
                $itens += Novo-Item 'Inicio' $nome $nome $textoDesc 'Programa não encontrado' $AcaoRemoverEntrada 'Recomendado' $true $dados
                continue
            }
            if ($ativo) { $info = 'Ativado'; $acao = 'Desativar' } else { $info = 'Desativado'; $acao = 'Reativar' }
            $textoDesc = '{0}  -  {1}' -f $f.Onde, $cmd
            if ($desc) { $textoDesc = '{0}  -  {1}' -f $desc, $textoDesc }
            $itens += Novo-Item 'Inicio' $nome $nome $textoDesc $info $acao $nivel ($ativo -and $nivel -eq 'Recomendado') $dados
        }
    }
    return $itens | Sort-Object -Property @{ Expression = { Ordem-Nivel $_.Nivel } }, Nome
}

function Get-ItensServicos {
    $nomesTipo = @{ 'Automatic' = 'Automático'; 'Manual' = 'Manual'; 'Disabled' = 'Desativado' }
    $itens = @()
    foreach ($c in $CatalogoServicos) {
        $s = Get-Service -Name $c[0] -ErrorAction SilentlyContinue
        if (-not $s) { continue }
        $tipo = [string]$s.StartType
        $info = $nomesTipo[$tipo]
        if (-not $info) { $info = $tipo }
        if ($s.Status -eq 'Running') { $info += ' (rodando)' }
        if ($tipo -eq 'Disabled') {
            $acao = 'Reativar'
            $marcar = $false
        } else {
            $acao = 'Desativar'
            $marcar = ($c[3] -eq 'Recomendado')
        }
        $itens += Novo-Item 'Servico' $c[0] $c[1] ('{0}  ({1})' -f $c[2], $c[0]) $info $acao $c[3] $marcar $c[4]
    }
    return $itens
}

function Get-ItensTarefas {
    $itens = @()
    foreach ($c in $CatalogoTarefas) {
        $t = Get-ScheduledTask -TaskPath $c[0] -TaskName $c[1] -ErrorAction SilentlyContinue
        if (-not $t) { continue }
        $desativada = ([string]$t.State -eq 'Disabled')
        if ($desativada) { $info = 'Desativada'; $acao = 'Reativar' } else { $info = 'Ativa'; $acao = 'Desativar' }
        $itens += Novo-Item 'Tarefa' $c[1] $c[1] $c[2] $info $acao $c[3] ((-not $desativada) -and $c[3] -eq 'Recomendado') $c[0]
    }
    # Tarefas de outros programas na raiz do Agendador (normalmente atualizadores)
    foreach ($t in @(Get-ScheduledTask -TaskPath '\' -ErrorAction SilentlyContinue)) {
        $desativada = ([string]$t.State -eq 'Disabled')
        if ($desativada) { $info = 'Desativada'; $acao = 'Reativar' } else { $info = 'Ativa'; $acao = 'Desativar' }
        if ($t.TaskName -like 'MicrosoftEdgeUpdate*') {
            $nivel = 'Cuidado'; $desc = 'Atualizações de segurança do Edge. Melhor manter.'
        } else {
            $nivel = 'Opcional'; $desc = 'Tarefa de outro programa (geralmente verificação de atualizações).'
            if ($t.Author) { $desc = '{0} Autor: {1}' -f $desc, $t.Author }
        }
        $itens += Novo-Item 'Tarefa' $t.TaskName $t.TaskName $desc $info $acao $nivel $false '\'
    }
    return $itens
}

function Get-ItensAjustes {
    $itens = @()
    foreach ($a in $CatalogoAjustes) {
        if ($a.MinBuild -and $BuildWindows -lt $a.MinBuild) { continue }   # recurso que não existe nesta versão do Windows
        $nivel = $a.Nivel
        $desc = $a.Desc
        switch ($a.Tipo) {
            'Energia' {
                $aplicado = Test-AltoDesempenho
                if ($script:Diag.Notebook) { $nivel = 'Opcional'; $desc = $desc + ' Em notebook, gasta mais bateria.' }
            }
            'Agendamento' { $aplicado = Test-LimpezaAgendada }
            'MenuClassico' { $aplicado = Test-Path -LiteralPath (Join-Path $ClsidMenuClassico 'InprocServer32') }
            default {
                $aplicado = $true
                foreach ($v in $a.Itens) {
                    if (-not (Igual-Valor (Ler-Reg $v.P $v.N) $v.V)) { $aplicado = $false; break }
                }
                if (-not $aplicado -and $a.Alternativa -and (Igual-Valor (Ler-Reg $a.Alternativa.P $a.Alternativa.N) $a.Alternativa.V)) {
                    $aplicado = $true
                    $desc = $desc + ' Já está desligado pelas Configurações do Windows.'
                }
            }
        }
        if ($aplicado) { $info = 'Aplicado'; $acao = 'Reverter' } else { $info = 'Padrão do Windows'; $acao = 'Aplicar' }
        $itens += Novo-Item 'Ajuste' $a.Id $a.Nome $desc $info $acao $nivel ((-not $aplicado) -and $nivel -eq 'Recomendado') $a
    }
    return $itens
}

function Get-ItensLimpeza {
    $itens = @()
    $itens += Novo-ItemLimpeza 'TempUser' 'Temporários do usuário' 'Arquivos que os programas deixam para trás.' (Get-TamPasta $env:TEMP) 'Limpar' 'Recomendado' $true
    $itens += Novo-ItemLimpeza 'TempWin' 'Temporários do Windows' 'Pasta Windows\Temp.' (Get-TamPasta (Join-Path $env:windir 'Temp')) 'Limpar' 'Recomendado' $true
    $itens += Novo-ItemLimpeza 'WU' 'Downloads do Windows Update' 'Instaladores de atualizações já aplicadas.' (Get-TamPasta (Join-Path $env:windir 'SoftwareDistribution\Download')) 'Limpar' 'Recomendado' $true
    $itens += Novo-ItemLimpeza 'DO' 'Cache de Otimização de Entrega' 'Cópias de atualizações compartilhadas com outros PCs.' (Get-TamPasta (Join-Path $env:windir 'ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache')) 'Limpar' 'Recomendado' $true
    $wer = [int64]0
    foreach ($p in @('ReportArchive', 'ReportQueue')) { $wer += Get-TamPasta (Join-Path $env:ProgramData "Microsoft\Windows\WER\$p") }
    $itens += Novo-ItemLimpeza 'WER' 'Relatórios de erro' 'Relatórios de travamentos antigos.' $wer 'Limpar' 'Recomendado' $true
    $sobras = @(Get-PastasSobrasUpgrade)
    if ($sobras.Count -gt 0) {
        $tamSobras = [int64]0
        foreach ($p in $sobras) { $tamSobras += Get-TamPasta $p }
        $itens += Novo-ItemLimpeza 'Sobras' 'Sobras de atualizações do Windows' ('Pastas temporárias deixadas por atualizações grandes e pelo Assistente de Atualização: {0}.' -f (($sobras | ForEach-Object { Split-Path -Leaf $_ }) -join ', ')) $tamSobras 'Limpar' 'Recomendado' $true
    }
    $nav = [int64]0
    foreach ($p in @(Get-PastasCacheNavegador)) { $nav += Get-TamPasta $p }
    $itens += Novo-ItemLimpeza 'Navegadores' 'Cache dos navegadores' 'Cache do Chrome, Edge, Brave e Firefox. Senhas, histórico e logins NÃO são apagados. Se algum estiver aberto, o Otimizador pergunta se deve fechá-lo.' $nav 'Limpar' 'Opcional' $false
    $itens += Novo-ItemLimpeza 'Lixeira' 'Lixeira' 'Apaga de vez o que está na lixeira.' (Get-TamPasta (Join-Path $env:SystemDrive '$Recycle.Bin')) 'Esvaziar' 'Opcional' $false 1MB
    if ($itens[-1].Estado) { $itens[-1].Estado = 'Já vazia' }

    $recall = Join-Path $env:LOCALAPPDATA 'CoreAIPlatform.00'
    $temRecall = $false
    try { $temRecall = [bool](Get-WindowsOptionalFeature -Online -FeatureName 'Recall' -ErrorAction Stop | Where-Object { $_.State -ne 'DisabledWithPayloadRemoved' }) } catch { }
    if ($temRecall -or (Test-Path -LiteralPath $recall)) {
        $itens += Novo-Item 'Limpeza' 'Recall' 'Recall (recurso + capturas de tela)' 'Remove o Recall e as capturas de tela que ele salvou (Copilot+ PC).' (Format-Tam (Get-TamPasta $recall)) 'Remover' 'Recomendado' $true $null
    }
    $itens += Novo-Item 'Limpeza' 'DISM' 'Componentes antigos de atualizações' 'Versões antigas de arquivos do sistema (DISM). Seguro, mas demora de 5 a 30 minutos.' 'calculado ao limpar' 'Limpar' 'Opcional' $false $null
    $winOld = Join-Path $env:SystemDrive 'Windows.old'
    if (Test-Path -LiteralPath $winOld) {
        $itens += Novo-Item 'Limpeza' 'WinOld' 'Windows anterior (Windows.old)' 'Sem ele NÃO dá para voltar à versão anterior do Windows.' (Format-Tam (Get-TamPasta $winOld)) 'Apagar' 'Cuidado' $false $null
    }
    $hiber = Join-Path $env:SystemDrive 'hiberfil.sys'
    if (Test-Path -LiteralPath $hiber) {
        $itens += Novo-Item 'Limpeza' 'Hiber' 'Hibernação (hiberfil.sys)' 'Desliga a hibernação e a Inicialização Rápida. Para religar: powercfg /h on' (Format-Tam (Get-TamArquivo $hiber)) 'Desligar' 'Opcional' $false $null
    }
    $itCompact = Novo-Item 'Limpeza' 'CompactOS' 'Compactar arquivos do Windows' 'Comprime os arquivos do sistema (CompactOS) sem apagar nada. Pode levar de 10 a 30 minutos. Em PCs muito fracos pode deixar um pouco mais lento.' '2 a 4 GB (estimado)' 'Compactar' 'Opcional' $false $null
    # Compactar de novo não libera nada: avisa quando o Otimizador já fez
    $compactou = [string](Ler-Reg (Join-Path $ChaveOtimizador 'UltimaLimpeza') 'CompactOS')
    if ($compactou) {
        try {
            $quando = [datetime]::Parse($compactou, [Globalization.CultureInfo]::InvariantCulture)
            $itCompact.Info = 'compactado em {0:dd/MM/yyyy}' -f $quando
            $itCompact.Estado = 'Já compactado'
        } catch { }
    }
    $itens += $itCompact
    switch ($script:Diag.TipoDiscoSistema) {
        'HDD'   { $infoOtm = 'Desfragmentar (HD)'; $descOtm = 'Reorganiza os arquivos no HD mecânico para a leitura ficar mais rápida. Pode levar horas em discos cheios.' }
        'SSD'   { $infoOtm = 'TRIM (SSD)'; $descOtm = 'Avisa o SSD sobre o espaço livre (TRIM), mantendo a velocidade de gravação. Rápido.' }
        default { $infoOtm = 'Otimizar disco'; $descOtm = 'Desfragmenta (HD) ou faz TRIM (SSD), conforme o tipo de disco.' }
    }
    $itens += Novo-Item 'Limpeza' 'Otimizar' ('Otimizar a unidade {0}' -f $env:SystemDrive) ($descOtm + ' O Windows já faz isso toda semana, a não ser que a tarefa esteja desligada.') $infoOtm 'Otimizar' 'Opcional' $false $null
    return $itens
}

function Get-ItensArquivos {
    $limite = 100MB
    $raizUsuarios = Join-Path $env:SystemDrive 'Users'
    $ignorar = @('Public', 'Default', 'Default User', 'All Users')
    $achados = @()
    foreach ($u in @(Get-ChildItem -LiteralPath $raizUsuarios -Directory -Force -ErrorAction SilentlyContinue)) {
        if ($ignorar -contains $u.Name) { continue }
        if ($u.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { continue }
        $pastas = @('Desktop', 'Documents', 'Downloads', 'Videos', 'Pictures', 'Music') | ForEach-Object { Join-Path $u.FullName $_ }
        $pastas += @(Get-ChildItem -LiteralPath $u.FullName -Directory -Filter 'OneDrive*' -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
        foreach ($p in $pastas) {
            if (-not (Test-Path -LiteralPath $p)) { continue }
            Set-Status ('Procurando arquivos grandes em {0}...' -f $p)
            $achados += @(Get-ChildItem -LiteralPath $p -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object {
                $_.Length -ge $limite -and
                -not ([int]$_.Attributes -band 0x400000) -and                                   # arquivo só na nuvem (OneDrive)
                -not ($_.Attributes -band [System.IO.FileAttributes]::Offline)
            })
        }
    }
    $itens = @()
    foreach ($f in @($achados | Sort-Object -Property Length -Descending | Select-Object -First 50)) {
        $idade = [int]((Get-Date) - $f.LastWriteTime).TotalDays
        $desc = '{0}  -  modificado há {1} dias' -f $f.DirectoryName, $idade
        if ($f.DirectoryName -like '*\Downloads*' -and @('.exe', '.msi', '.iso', '.zip', '.rar', '.7z') -contains $f.Extension.ToLower() -and $idade -gt 30) {
            $desc = 'Instalador/arquivo antigo na pasta Downloads.  ' + $desc
        }
        $itArquivo = Novo-Item 'Arquivo' $f.FullName $f.Name $desc (Format-Tam $f.Length) $AcaoLixeira 'Opcional' $false $null
        $itArquivo.Bytes = [int64]$f.Length
        $itens += $itArquivo
    }
    return $itens
}

# ============================================================
#  EXECUÇÃO
# ============================================================

function Remover-App($nome) {
    if (-not $script:Perfis) { $script:Perfis = Get-Perfis }
    $meuSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $erros = @()
    foreach ($p in @(Get-AppxPackage -AllUsers -Name $nome -ErrorAction SilentlyContinue)) {
        # Plano A: remover de todas as contas de uma vez
        try {
            Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction Stop
            continue
        } catch {
            $erros += Resumir-Erro $_.Exception.Message
        }
        # Plano B: conta por conta. Contorna o erro 0x80070002 causado por
        # contas apagadas que deixaram o registro do app para trás.
        try { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop } catch { }
        foreach ($u in @($p.PackageUserInformation)) {
            if (-not $u) { continue }
            $sid = [string]$u.UserSecurityId.Sid
            if (-not $sid -or $sid -eq $meuSid -or [string]$u.InstallState -ne 'Installed') { continue }
            if ($script:Perfis.Count -gt 0 -and -not $script:Perfis.ContainsKey($sid)) { continue }
            try { Remove-AppxPackage -Package $p.PackageFullName -User $sid -ErrorAction Stop }
            catch { $erros += ('conta {0}: {1}' -f $sid, (Resumir-Erro $_.Exception.Message)) }
        }
    }
    # Impede que o app volte em contas novas
    if ($null -eq $script:Provisionados) {
        $script:Provisionados = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue)
    }
    foreach ($pp in @($script:Provisionados | Where-Object { $_.DisplayName -eq $nome })) {
        try { Remove-AppxProvisionedPackage -Online -PackageName $pp.PackageName -ErrorAction Stop | Out-Null } catch { }
    }
    # Confere de verdade: continua instalado em alguma conta que existe?
    $restantes = @(Get-ContasComApp @(Get-AppxPackage -AllUsers -Name $nome -ErrorAction SilentlyContinue))
    if ($restantes.Count -gt 0) {
        $detalhe = ''
        if ($erros.Count -gt 0) { $detalhe = ' - ' + $erros[-1] }
        throw ('continua instalado em {0} conta(s){1}' -f $restantes.Count, $detalhe)
    }
    if ($erros.Count -gt 0) {
        Write-Log '   (remoção geral falhou por registro de conta apagada; removido conta por conta)'
    }
}

function Desinstalar-Programa([string]$comando) {
    $partes = Split-Comando $comando
    $exe = $partes[0]; $arg = $partes[1]
    if ($exe -match '(?i)msiexec') { $arg = $arg -replace '(?i)/I(?=\s*\{)', '/X' }
    Write-Log ('   abrindo o desinstalador: {0} {1}' -f $exe, $arg)
    Write-Log '   siga as telas do desinstalador; o otimizador continua quando ele fechar.'
    if ($arg) { $proc = Start-Process -FilePath $exe -ArgumentList $arg -PassThru -ErrorAction Stop }
    else      { $proc = Start-Process -FilePath $exe -PassThru -ErrorAction Stop }
    Aguardar-Processo $proc
}

function Executar-Limpeza($id) {
    switch ($id) {
        'TempUser' { Limpar-Conteudo $env:TEMP }
        'TempWin'  { Limpar-Conteudo (Join-Path $env:windir 'Temp') }
        'WU' {
            Stop-Service -Name wuauserv, bits -Force -ErrorAction SilentlyContinue
            Limpar-Conteudo (Join-Path $env:windir 'SoftwareDistribution\Download')
            Start-Service -Name bits, wuauserv -ErrorAction SilentlyContinue
        }
        'DO' {
            if (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue) {
                Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue | Out-Null
            }
        }
        'WER' {
            foreach ($p in @('ReportArchive', 'ReportQueue')) { Limpar-Conteudo (Join-Path $env:ProgramData "Microsoft\Windows\WER\$p") }
        }
        'Sobras' {
            foreach ($p in @(Get-PastasSobrasUpgrade)) { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue }
        }
        'Navegadores' {
            $abertos = @(Get-NavegadoresAbertos)
            if ($abertos.Count -gt 0) {
                Write-Log ('   aviso: navegador aberto ({0}); arquivos em uso são pulados' -f ((Get-DescricaoNavegadores $abertos) -join ', '))
            }
            foreach ($p in @(Get-PastasCacheNavegador)) { Limpar-Conteudo $p }
        }
        'Lixeira' { Clear-RecycleBin -DriveLetter ($env:SystemDrive.TrimEnd(':')) -Force -ErrorAction SilentlyContinue }
        'Recall' {
            try {
                $f = Get-WindowsOptionalFeature -Online -FeatureName 'Recall' -ErrorAction Stop
                if ($f -and $f.State -ne 'DisabledWithPayloadRemoved') {
                    Disable-WindowsOptionalFeature -Online -FeatureName 'Recall' -Remove -NoRestart -ErrorAction Stop | Out-Null
                }
            } catch { Write-Log ('   aviso (recurso Recall): {0}' -f $_.Exception.Message) }
            $pasta = Join-Path $env:LOCALAPPDATA 'CoreAIPlatform.00'
            if (Test-Path -LiteralPath $pasta) { Remove-Item -LiteralPath $pasta -Recurse -Force -ErrorAction SilentlyContinue }
        }
        'DISM' {
            Write-Log '   DISM em andamento, pode demorar bastante...'
            $codigo = Executar-Externo (Join-Path $Sys32 'dism.exe') '/Online /Cleanup-Image /StartComponentCleanup' $true
            if (@(0, 3010) -notcontains $codigo) { throw ('DISM terminou com código {0}' -f $codigo) }
        }
        'WinOld' {
            $chave = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\Previous Installations'
            New-ItemProperty -Path $chave -Name 'StateFlags4242' -Value 2 -PropertyType DWord -Force -ErrorAction Stop | Out-Null
            $proc = Start-Process -FilePath (Join-Path $Sys32 'cleanmgr.exe') -ArgumentList '/sagerun:4242' -PassThru
            Aguardar-Processo $proc
            Remove-ItemProperty -Path $chave -Name 'StateFlags4242' -ErrorAction SilentlyContinue
        }
        'Hiber' {
            $proc = Start-Process -FilePath $PowerCfg -ArgumentList '/hibernate off' -WindowStyle Hidden -PassThru
            Aguardar-Processo $proc
        }
        'CompactOS' {
            Write-Log '   compactando arquivos do Windows, pode levar de 10 a 30 minutos...'
            # O compact.exe não informa porcentagem: a tela mostra só o tempo decorrido
            [void](Executar-Externo (Join-Path $Sys32 'compact.exe') '/compactos:always' $false)
        }
        'Otimizar' {
            Write-Log '   otimizando a unidade, pode demorar...'
            # /U mostra a porcentagem e /V detalha; o progresso vem da saída
            [void](Executar-Externo (Join-Path $Sys32 'defrag.exe') ('{0} /O /U /V' -f $env:SystemDrive) $true)
        }
    }
}

function Executar-Item($it) {
    switch ($it.Tipo) {
        'Ajuste' {
            $a = $it.Dados
            $aplicar = ($it.Acao -eq 'Aplicar')
            switch ($a.Tipo) {
                'Energia' {
                    if ($aplicar) { Set-PlanoAltoDesempenho }
                    else { & $PowerCfg /setactive $GuidEquilibrado 2>&1 | Out-Null }
                }
                'Agendamento' {
                    if ($aplicar) { Na-Janela 'Criar-LimpezaAgendada' } else { Na-Janela 'Remover-LimpezaAgendada' }
                }
                'MenuClassico' {
                    if ($aplicar) {
                        $chave = Join-Path $ClsidMenuClassico 'InprocServer32'
                        if (-not (Test-Path -LiteralPath $chave)) { New-Item -Path $chave -Force -ErrorAction Stop | Out-Null }
                        Set-ItemProperty -LiteralPath $chave -Name '(default)' -Value '' -ErrorAction Stop
                    } elseif (Test-Path -LiteralPath $ClsidMenuClassico) {
                        Remove-Item -LiteralPath $ClsidMenuClassico -Recurse -Force -ErrorAction Stop
                    }
                }
                default {
                    foreach ($v in $a.Itens) {
                        try {
                            if ($aplicar)           { Gravar-Reg $v.P $v.N $v.V $v.T }
                            elseif ($null -eq $v.D) { Apagar-Reg $v.P $v.N }
                            else                    { Gravar-Reg $v.P $v.N $v.D $v.T }
                        } catch {
                            # O Windows 11 (driver UCPD) bloqueia alguns valores para qualquer
                            # programa, mesmo como administrador: vira instrução para fazer à mão
                            $ex = $_.Exception
                            $negado = ($ex -is [System.UnauthorizedAccessException]) -or ($ex.InnerException -is [System.UnauthorizedAccessException]) -or
                                      ($ex.Message -match 'não autorizada|unauthorized operation')
                            if ($negado -and $aplicar -and $a.Manual) { throw ('MANUAL|' + $a.Manual) }
                            throw
                        }
                    }
                }
            }
        }
        'Servico' {
            if ($it.Acao -eq 'Desativar') {
                Stop-Service -Name $it.Id -Force -ErrorAction SilentlyContinue
                Set-Service -Name $it.Id -StartupType Disabled -ErrorAction Stop
            } else {
                Set-Service -Name $it.Id -StartupType $it.Dados -ErrorAction Stop
                if ($it.Dados -eq 'Automatic') { Start-Service -Name $it.Id -ErrorAction SilentlyContinue }
            }
        }
        'Tarefa' {
            Na-Janela 'Set-TarefaAtiva' @([string]$it.Dados, [string]$it.Id, ($it.Acao -ne 'Desativar'))
        }
        'Inicio'   {
            if ($it.Acao -eq $AcaoRemoverEntrada) { Remover-EntradaInicio $it.Dados }
            else {
                Set-StartupAtivo $it.Dados.Aprov $it.Dados.Valor ($it.Acao -eq 'Reativar')
                if ($it.Id -like '*EdgeAutoLaunch*') { Set-InicializacaoRapidaEdge ($it.Acao -eq 'Reativar') }
            }
        }
        'App'      { Remover-App $it.Id }
        'Programa' {
            if ($it.Acao -eq $AcaoRemoverLista) { Remove-Item -LiteralPath $it.Dados -Recurse -Force -ErrorAction Stop }
            else { Desinstalar-Programa $it.Dados }
        }
        'Limpeza'  { Executar-Limpeza $it.Id }
        'Arquivo'  {
            if (-not (Test-Path -LiteralPath $it.Id)) { throw 'o arquivo não existe mais' }
            if ($it.Acao -eq $AcaoExcluir) {
                $arq = Get-Item -LiteralPath $it.Id -Force -ErrorAction Stop
                if ($arq.IsReadOnly) { $arq.IsReadOnly = $false }
                [System.IO.File]::Delete($it.Id)
            } else {
                [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($it.Id,
                    [Microsoft.VisualBasic.FileIO.UIOption]::AllDialogs,
                    [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin)
            }
        }
    }
}

# Executa um comando na sessão principal (a da janela). Os cmdlets do módulo
# ScheduledTasks falham dentro do trabalhador em segundo plano ("Não é possível
# recuperar parâmetros dinâmicos"); o trabalhador tem a própria versão desta
# função, que pede para a janela executar e espera a resposta.
function Na-Janela([string]$comando, [object[]]$argumentos = @()) {
    & $comando @argumentos | Out-Null
}

function Set-TarefaAtiva([string]$caminho, [string]$nome, [bool]$ativa) {
    if ($ativa) { Enable-ScheduledTask -TaskPath $caminho -TaskName $nome -ErrorAction Stop | Out-Null }
    else        { Disable-ScheduledTask -TaskPath $caminho -TaskName $nome -ErrorAction Stop | Out-Null }
}

# Serviços de que a Restauração do Sistema depende (e as dependências deles)
# que estão desativados
function Get-ServicosPontoDesativados {
    $lista = @()
    foreach ($n in @('VSS', 'swprv', 'SDRSVC')) {
        $s = Get-Service -Name $n -ErrorAction SilentlyContinue
        if (-not $s) { continue }
        $lista += $s
        $lista += @($s.ServicesDependedOn)
    }
    return @($lista | Where-Object { $_ -and [string]$_.StartType -eq 'Disabled' } | Sort-Object -Property Name -Unique)
}

# Pergunta e reativa (modo Manual) os serviços desativados. $false = usuário recusou.
function Reativar-ServicosPonto($desativados) {
    $nomes = ($desativados | ForEach-Object { '- {0} ({1})' -f $_.DisplayName, $_.Name }) -join "`r`n"
    $texto = "Para criar o ponto de restauração, o Windows precisa destes serviços, que estão DESATIVADOS neste computador:`r`n`r`n{0}`r`n`r`nReativar em modo Manual? É o padrão do Windows: eles só ligam quando são necessários." -f $nomes
    if ((Msg $texto 'YesNo' 'Question') -ne [System.Windows.Forms.DialogResult]::Yes) { return $false }
    foreach ($sv in $desativados) {
        try {
            Set-Service -Name $sv.Name -StartupType Manual -ErrorAction Stop
            Write-Log ('[OK]     Serviço {0} reativado (Manual)' -f $sv.Name)
        } catch {
            Write-Log ('[FALHOU] Serviço {0}: {1}' -f $sv.Name, (Resumir-Erro $_.Exception.Message))
        }
    }
    return $true
}

# Linha de diagnóstico para o registro: como estão os serviços da restauração
function Get-DiagnosticoPonto {
    $partes = @()
    foreach ($n in @('VSS', 'swprv', 'SDRSVC')) {
        $s = Get-Service -Name $n -ErrorAction SilentlyContinue
        if ($s) { $partes += ('{0}={1}/{2}' -f $n, $s.StartType, $s.Status) } else { $partes += ('{0}=não existe' -f $n) }
    }
    return ($partes -join ', ')
}

function Tentar-Checkpoint {
    try {
        Checkpoint-Computer -Description 'Otimizador do Windows' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
        return $null
    } catch {
        return $_.Exception.Message
    }
}

function Criar-Ponto {
    Set-Status 'Criando ponto de restauração (pode levar alguns minutos, a janela pode parecer travada)...'
    Write-Log 'Criando ponto de restauração...'

    if ((Ler-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore' 'DisableSR') -eq 1) {
        Write-Log '[FALHOU] Ponto de restauração: bloqueado por política do computador (DisableSR)'
        return $false
    }

    # 1. Serviços que a Restauração do Sistema precisa
    $desativados = @(Get-ServicosPontoDesativados)
    if ($desativados.Count -gt 0) {
        if (-not (Reativar-ServicosPonto $desativados)) {
            Write-Log '[FALHOU] Ponto de restauração: serviços necessários continuam desativados'
            return $false
        }
    }

    $chave = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    try {
        New-ItemProperty -Path $chave -Name 'SystemRestorePointCreationFrequency' -Value 0 -PropertyType DWord -Force | Out-Null
        $erro = Tentar-Checkpoint

        # 2. Erro de serviço desativado que não estava na lista acima
        if ($erro -and $erro -match 'desabilitad|disabled|0x80070422') {
            Write-Log ('   primeira tentativa falhou: {0}' -f (Resumir-Erro $erro))
            Write-Log ('   serviços: {0}' -f (Get-DiagnosticoPonto))
            $desativados = @(Get-ServicosPontoDesativados)
            if ($desativados.Count -gt 0 -and (Reativar-ServicosPonto $desativados)) {
                $erro = Tentar-Checkpoint
            }
        }

        # 3. Proteção do Sistema desligada no disco
        if ($erro) {
            Write-Log ('   tentativa falhou: {0}' -f (Resumir-Erro $erro))
            $texto = "Não foi possível criar o ponto de restauração. Provavelmente a Proteção do Sistema está desligada no disco {0}.`r`n`r`nLigar a Proteção do Sistema? Ela vai usar no máximo 5% do disco para guardar os pontos de restauração." -f $env:SystemDrive
            if ((Msg $texto 'YesNo' 'Question') -eq [System.Windows.Forms.DialogResult]::Yes) {
                Enable-ComputerRestore -Drive ('{0}\' -f $env:SystemDrive) -ErrorAction Stop
                $proc = Start-Process -FilePath (Join-Path $Sys32 'vssadmin.exe') -ArgumentList ('Resize ShadowStorage /For={0} /On={0} /MaxSize=5%' -f $env:SystemDrive) -WindowStyle Hidden -PassThru
                Aguardar-Processo $proc
                Write-Log '[OK]     Proteção do Sistema ligada (máximo 5% do disco)'
                $erro = Tentar-Checkpoint
            }
        }

        if ($erro) {
            Write-Log ('[FALHOU] Ponto de restauração: {0}' -f (Resumir-Erro $erro))
            if ($erro -match 'desabilitad|disabled|0x80070422') {
                Write-Log ('   serviços: {0}. Algum serviço do Windows que a Restauração do Sistema usa está desativado (comum depois de outros otimizadores). Veja em services.msc os que estão como "Desativado".' -f (Get-DiagnosticoPonto))
            }
            return $false
        }
        Write-Log '[OK]     Ponto de restauração criado'
        return $true
    } catch {
        Write-Log ('[FALHOU] Ponto de restauração: {0}' -f (Resumir-Erro $_.Exception.Message))
        return $false
    } finally {
        Remove-ItemProperty -Path $chave -Name 'SystemRestorePointCreationFrequency' -ErrorAction SilentlyContinue
    }
}

function Backup-Registro($sel) {
    # Exporta as chaves do registro que serão alteradas, para dar para voltar com dois cliques
    $chaves = New-Object System.Collections.ArrayList
    if ($sel.Contains('Ajustes')) {
        foreach ($it in $sel['Ajustes']) {
            if ($it.Dados.Tipo -ne 'Reg') { continue }
            foreach ($v in $it.Dados.Itens) { if (-not $chaves.Contains($v.P)) { [void]$chaves.Add($v.P) } }
        }
    }
    if ($sel.Contains('Servicos')) {
        foreach ($it in $sel['Servicos']) {
            $c = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $it.Id
            if (-not $chaves.Contains($c)) { [void]$chaves.Add($c) }
        }
    }
    if ($sel.Contains('Inicializacao')) {
        foreach ($it in $sel['Inicializacao']) {
            if (-not $chaves.Contains($it.Dados.Aprov)) { [void]$chaves.Add($it.Dados.Aprov) }
            if ($it.Dados.Tipo -eq 'Reg' -and -not $chaves.Contains($it.Dados.Local)) { [void]$chaves.Add($it.Dados.Local) }
            $politicaEdge = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
            if ($it.Id -like '*EdgeAutoLaunch*' -and -not $chaves.Contains($politicaEdge)) { [void]$chaves.Add($politicaEdge) }
        }
    }
    if ($sel.Contains('Programas')) {
        foreach ($it in $sel['Programas']) {
            if ($it.Acao -eq $AcaoRemoverLista -and -not $chaves.Contains($it.Dados)) { [void]$chaves.Add($it.Dados) }
        }
    }
    if ($chaves.Count -eq 0) { return }

    $pasta = Join-Path (Get-PastaBackup) ('backup-registro-{0:yyyyMMdd-HHmmss}' -f (Get-Date))
    New-Item -ItemType Directory -Path $pasta -Force | Out-Null
    $reg = Join-Path $Sys32 'reg.exe'
    $n = 0
    foreach ($c in $chaves) {
        if (-not (Test-Path -Path $c)) { continue }
        $nativo = $c -replace '^HKLM:\\', 'HKEY_LOCAL_MACHINE\' -replace '^HKCU:\\', 'HKEY_CURRENT_USER\'
        $n++
        & $reg export $nativo (Join-Path $pasta ('{0:D2}.reg' -f $n)) /y 2>&1 | Out-Null
    }
    $leia = @(
        'Backup do registro feito pelo Otimizador do Windows antes de aplicar as alterações.',
        '',
        'Para voltar uma configuração ao que era antes: dê dois cliques no arquivo .reg e confirme.',
        'Normalmente não é preciso: o próprio Otimizador desfaz os ajustes (ação Reverter/Reativar).'
    )
    Set-Content -LiteralPath (Join-Path $pasta 'LEIA-ME.txt') -Value $leia -Encoding UTF8
    Write-Log ('[OK]     Backup de {0} chave(s) do registro em {1}' -f $n, $pasta)
}

function Executar-LimpezaAutomatica {
    # Chamado pela tarefa agendada (sem janela, como SYSTEM)
    $pastaLog = Join-Path $env:ProgramData 'Otimizador'
    if (-not (Test-Path -LiteralPath $pastaLog)) { New-Item -ItemType Directory -Path $pastaLog -Force | Out-Null }
    $script:LogArq = Join-Path $pastaLog 'limpeza-automatica.log'
    Write-Log '================ LIMPEZA AUTOMÁTICA ================'
    $antes = Get-Livre
    foreach ($id in @('TempWin', 'WU', 'DO', 'WER', 'Sobras')) {
        try { Executar-Limpeza $id; Write-Log ('[OK]     {0}' -f $id) }
        catch { Write-Log ('[FALHOU] {0}: {1}' -f $id, (Resumir-Erro $_.Exception.Message)) }
    }
    # Temporários de todos os usuários, só os com mais de 7 dias
    $limite = (Get-Date).AddDays(-7)
    foreach ($u in @(Get-ChildItem -LiteralPath (Join-Path $env:SystemDrive 'Users') -Directory -Force -ErrorAction SilentlyContinue)) {
        $tmp = Join-Path $u.FullName 'AppData\Local\Temp'
        if (-not (Test-Path -LiteralPath $tmp)) { continue }
        Get-ChildItem -LiteralPath $tmp -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt $limite } |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Log ('[OK]     Temporários dos usuários (mais de 7 dias)')
    $liberado = Format-Tam ((Get-Livre) - $antes)
    Write-Log ('Liberado: {0}' -f $liberado)
    # Esta tarefa roda como SYSTEM, sem tela: o aviso aparece pela tarefa "Aviso da limpeza",
    # que roda na sessão de quem está usando o computador.
    try {
        Set-Content -LiteralPath (Join-Path $pastaLog 'ultima-limpeza.txt') -Value ('Limpeza automática concluída: {0} liberados.' -f $liberado) -Encoding UTF8
        Start-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaAviso -ErrorAction Stop
    } catch { Write-Log ('   (aviso na tela não enviado: {0})' -f $_.Exception.Message) }
}

# ---------- Modo automático (tarefa agendada): sem janela ----------
if ($LimpezaAutomatica) {
    Executar-LimpezaAutomatica
    exit 0
}

# ============================================================
#  INTERFACE
# ============================================================

# Administrador
$principalAtual = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $principalAtual.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Fechar-Abertura
    [System.Windows.Forms.MessageBox]::Show('Execute como administrador (pelo Otimizador.exe ou pelo Otimizador.cmd).', $TituloApp, 'OK', 'Error') | Out-Null
    exit 0
}

Status-Abertura 'Montando a janela...'

$script:Grades = [ordered]@{}
$script:Abas = @{}
$script:TitulosAbas = @{}
$script:Resumos = @{}
$script:Preenchendo = $false
$script:Provisionados = $null
$script:Perfis = @{}
$script:Controlaveis = New-Object System.Collections.ArrayList
$script:Barras = @{}
$script:LinhasLog = New-Object System.Collections.Generic.List[string]
$script:Canal = $null       # comunicação com o trabalhador em segundo plano
$script:Trabalho = $null    # execução em andamento (PowerShell + runspace)

function Escrever-Rt([string]$texto, $cor, [bool]$negrito = $false, [float]$tamanho = 9.5) {
    $rt = $script:RtVisao
    $estilo = [System.Drawing.FontStyle]::Regular
    if ($negrito) { $estilo = [System.Drawing.FontStyle]::Bold }
    $rt.SelectionStart = $rt.TextLength
    $rt.SelectionLength = 0
    $rt.SelectionFont = New-Object System.Drawing.Font('Segoe UI', $tamanho, $estilo)
    $rt.SelectionColor = $cor
    $rt.SelectedText = $texto + "`n"
}

function Mostrar-VisaoGeral($dados) {
    # Se alguma chamada escreveu algo extra na saída, o resultado vira lista: pega o último (o relatório)
    if ($dados -is [array]) { $dados = $dados[-1] }
    $rt = $script:RtVisao
    $rt.Clear()
    Escrever-Rt 'RESUMO' $CorTitulo $true 12
    $n = 0
    foreach ($sev in @(0, 1)) {
        foreach ($r in $dados.Recs) {
            if ($r[0] -ne $sev) { continue }
            $n++
            if ($sev -eq 0) { Escrever-Rt ('[URGENTE]  ' + $r[1]) $CorRuim $true }
            else            { Escrever-Rt ('[ATENÇÃO]  ' + $r[1]) $CorAviso }
        }
    }
    if ($n -eq 0) { Escrever-Rt 'Nenhum problema importante encontrado.' $CorOk $true }
    foreach ($s in $dados.Secoes) {
        Escrever-Rt '' $CorTexto
        Escrever-Rt $s[0] $CorTitulo $true 11
        foreach ($linha in $s[1]) { Escrever-Rt $linha[0] $linha[1] }
    }
    $rt.SelectionStart = 0
    $rt.ScrollToCaret()
}

function Nova-Grade {
    $g = New-Object System.Windows.Forms.DataGridView
    $g.Dock = 'Fill'
    $g.AllowUserToAddRows = $false
    $g.AllowUserToDeleteRows = $false
    $g.AllowUserToResizeRows = $false
    $g.RowHeadersVisible = $false
    $g.SelectionMode = 'FullRowSelect'
    $g.MultiSelect = $false
    $g.BackgroundColor = [System.Drawing.Color]::White
    $g.BorderStyle = 'None'
    $g.ColumnHeadersHeightSizeMode = 'AutoSize'
    $g.RowTemplate.Height = 26

    # A caixinha é somente leitura para o componente: quem marca/desmarca é
    # o evento CellClick abaixo, igual para qualquer coluna da linha.
    $c = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
    $c.Name = 'Sel'; $c.HeaderText = ''; $c.Width = 32; $c.AutoSizeMode = 'None'; $c.ReadOnly = $true
    $g.Columns.Add($c) | Out-Null
    $colunas = @(
        @('Nome', 'Item', 230, 'None'),
        @('Descricao', 'Descrição', 300, 'Fill'),
        @('Info', 'Estado / tamanho', 150, 'None'),
        @('Acao', 'Ação', 110, 'None'),
        @('Nivel', 'Recomendação', 105, 'None')
    )
    foreach ($d in $colunas) {
        $t = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
        $t.Name = $d[0]; $t.HeaderText = $d[1]; $t.Width = $d[2]; $t.AutoSizeMode = $d[3]; $t.ReadOnly = $true
        $g.Columns.Add($t) | Out-Null
    }
    $g.Add_CellValueChanged({ Atualizar-Contagem })
    # Clique em qualquer parte da linha (inclusive na caixinha) marca/desmarca
    $g.Add_CellClick({
        param($s, $e)
        if ($e.RowIndex -ge 0 -and $e.ColumnIndex -ge 0) { Alternar-Linha $s.Rows[$e.RowIndex] }
    })
    # Barra de espaço marca/desmarca a linha atual
    $g.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Space -and $s.CurrentRow) {
            $e.Handled = $true
            Alternar-Linha $s.CurrentRow
        }
    })
    # Duplo clique num arquivo grande abre a pasta dele
    $g.Add_CellDoubleClick({
        param($s, $e)
        if ($e.RowIndex -lt 0) { return }
        $it = $s.Rows[$e.RowIndex].Tag
        if ($it -and $it.Tipo -eq 'Arquivo' -and (Test-Path -LiteralPath $it.Id)) {
            Start-Process -FilePath 'explorer.exe' -ArgumentList ('/select,"{0}"' -f $it.Id)
        }
    })
    return $g
}

function Alternar-Linha($linha) {
    $cel = $linha.Cells['Sel']
    $novo = -not [bool]$cel.Value
    $it = $linha.Tag
    if ($novo -and $it -and $it.Otimizado) {
        if ($it.Acao -eq 'Reverter') { $efeito = 'voltar ao padrão do Windows' } else { $efeito = 'reativar' }
        $texto = ("""{0}"" já está otimizado.`r`n`r`nMarcar este item vai DESFAZER a otimização ({1}).`r`n`r`nMarcar mesmo assim?" -f $it.Nome, $efeito)
        if ((Msg $texto 'YesNo' 'Warning' 2) -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    }
    $cel.Value = $novo
}

function Preencher-Grade($grade, $itens) {
    if (-not $script:FonteEstado) { $script:FonteEstado = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold) }
    $script:Preenchendo = $true
    $grade.Rows.Clear()
    $todos = @(@($itens) | Where-Object { $_ })
    # O que ainda falta fazer vem primeiro; o que já está otimizado vai para o fim
    $ordenados = @($todos | Where-Object { -not $_.Estado }) + @($todos | Where-Object { $_.Estado })
    foreach ($it in $ordenados) {
        $acaoTxt = $it.Acao
        if ($it.Otimizado) { $acaoTxt = 'Desfazer ({0})' -f $it.Acao.ToLower() }
        $recTxt = $it.Nivel
        if ($it.Estado) { $recTxt = $it.Estado }
        $i = $grade.Rows.Add($it.Marcar, $it.Nome, $it.Descricao, $it.Info, $acaoTxt, $recTxt)
        $linha = $grade.Rows[$i]
        $it | Add-Member -NotePropertyName Busca -NotePropertyValue (Sem-Acento ('{0} {1} {2} {3}' -f $it.Nome, $it.Descricao, $it.Info, $recTxt)) -Force
        $linha.Tag = $it
        $cel = $linha.Cells['Nivel']
        if ($it.Estado) {
            $linha.DefaultCellStyle.ForeColor = $CorSuave
            $linha.DefaultCellStyle.BackColor = $CorFundoFeito
            $cel.Style.ForeColor = $CorOk
            $cel.Style.Font = $script:FonteEstado
            continue
        }
        switch ($it.Nivel) {
            'Recomendado' { $cel.Style.ForeColor = $CorOk }
            'Cuidado'     { $cel.Style.ForeColor = $CorRuim; $linha.DefaultCellStyle.BackColor = $CorFundoCuidado }
            default       { $cel.Style.ForeColor = $CorSuave }
        }
    }
    $script:Preenchendo = $false
}

# Mostra só as linhas que contêm o texto buscado (em todas as abas)
function Aplicar-Filtro {
    $termo = ''
    if ($script:TxtBusca) { $termo = Sem-Acento $script:TxtBusca.Text.Trim() }
    $achados = 0
    foreach ($k in @($script:Grades.Keys)) {
        $g = $script:Grades[$k]
        $g.CurrentCell = $null
        foreach ($r in $g.Rows) {
            $vis = (-not $termo) -or ([string]$r.Tag.Busca).Contains($termo)
            if ($r.Visible -ne $vis) { $r.Visible = $vis }
            if ($vis) { $achados++ }
        }
    }
    if ($script:LblBusca) {
        if ($termo) { $script:LblBusca.Text = ('{0} item(ns) encontrado(s) em todas as abas. Os botões "Marcar" agem só nos itens visíveis. Esc limpa a busca.' -f $achados) }
        else        { $script:LblBusca.Text = 'Procura pelo nome e pela descrição em todas as abas.' }
    }
}

function Marcar-Grade($grade, $modo) {
    $script:Preenchendo = $true
    $marcados = 0; $feitos = 0
    foreach ($r in $grade.Rows) {
        if (-not $r.Visible) { continue }      # com busca ativa, só os itens visíveis
        switch ($modo) {
            'rec'    { $v = [bool]$r.Tag.Marcar }
            'todos'  { $v = (($r.Tag.Nivel -ne 'Cuidado') -and -not $r.Tag.Estado) }
            default  { $v = $false }
        }
        $r.Cells['Sel'].Value = $v
        if ($v) { $marcados++ }
        if ($r.Tag.Estado) { $feitos++ }
    }
    $script:Preenchendo = $false
    Atualizar-Contagem
    if ($modo -ne 'nenhum' -and $marcados -eq 0) {
        if ($feitos -gt 0) {
            Msg ("Nada para marcar: {0} item(ns) desta aba já estão otimizados e não há outros pendentes." -f $feitos) | Out-Null
        } elseif ($grade.Rows.Count -gt 0) {
            Msg 'Esta aba não tem itens recomendados. Marque à mão só o que você tem certeza de que não usa.' | Out-Null
        }
    }
}

function Marcar-PorPerfil([string]$perfil, [string]$aba, $it) {
    # Nunca marca automaticamente: desfazer otimizações, itens "Cuidado" e arquivos
    if ($it.Estado) { return $false }     # já otimizado / já limpo
    if ($it.Nivel -eq 'Cuidado') { return $false }
    if ($aba -eq 'Arquivos') { return $false }
    if ($aba -eq 'Programas') { return [bool]$it.Marcar }
    switch ($perfil) {
        'Basico' {
            if (@('Ajustes', 'Tarefas', 'Limpeza', 'Inicializacao') -notcontains $aba) { return $false }
            return [bool]$it.Marcar
        }
        'Loja' {
            if ($it.Marcar) { return $true }
            return (@('Energia', 'Visuais', 'Transparencia', 'LimpezaMensal', 'Navegadores', 'DISM') -contains [string]$it.Id)
        }
        'Completo' {
            if ($it.Nivel -eq 'Recomendado') { return $true }
            switch ($aba) {
                'Apps'          { return [bool]$it.Dados }           # só os conhecidos do catálogo
                'Inicializacao' { return $false }                      # podem ser programas do trabalho
                'Tarefas'       { return ($it.Dados -ne '\') }         # só as do catálogo
                'Limpeza'       { return ($it.Id -ne 'Lixeira') }
                default         { return $true }
            }
        }
    }
    return [bool]$it.Marcar
}

function Aplicar-Perfil {
    $perfil = $PerfisMarcacao[$script:CmbPerfil.SelectedIndex][0]
    $script:Preenchendo = $true
    foreach ($k in @($script:Grades.Keys)) {
        foreach ($r in $script:Grades[$k].Rows) { $r.Cells['Sel'].Value = [bool](Marcar-PorPerfil $perfil $k $r.Tag) }
    }
    $script:Preenchendo = $false
    Atualizar-Contagem
}

function Atualizar-Contagem {
    if ($script:Preenchendo -or $script:AtualizandoAcao) { return }
    Atualizar-AcaoArquivos
    $total = 0
    $libera = [int64]0; $lixeira = [int64]0; $semTamanho = 0
    foreach ($k in @($script:Grades.Keys)) {
        $g = $script:Grades[$k]
        $n = 0
        $feitos = 0; $pendentes = 0
        foreach ($r in $g.Rows) {
            if ($r.Cells['Sel'].Value -eq $true) {
                $n++
                $it = $r.Tag
                if ($null -ne $it.Bytes) {
                    if ($it.Tipo -eq 'Arquivo' -and $it.Acao -eq $AcaoLixeira) { $lixeira += [int64]$it.Bytes }
                    else { $libera += [int64]$it.Bytes }
                } elseif (@('App', 'Limpeza', 'Programa') -contains $it.Tipo -and $it.Acao -ne $AcaoRemoverLista) {
                    $semTamanho++
                }
            }
            if ($r.Tag.Estado) { $feitos++ } elseif ($r.Tag.Nivel -eq 'Recomendado') { $pendentes++ }
        }
        $script:Abas[$k].Text = '{0} ({1}/{2})' -f $script:TitulosAbas[$k], $n, $g.Rows.Count
        $total += $n
        $lbl = $script:Resumos[$k]
        if ($lbl) {
            if ($g.Rows.Count -eq 0) {
                $lbl.Text = ''
            } elseif ($feitos -gt 0 -and $pendentes -eq 0) {
                $lbl.Text = ('Tudo o que é recomendado nesta aba já foi feito ({0} item(ns) já otimizado(s)).' -f $feitos)
                $lbl.ForeColor = $CorOk
            } else {
                $lbl.Text = ('{0} recomendado(s) pendente(s)   |   {1} já otimizado(s)' -f $pendentes, $feitos)
                $lbl.ForeColor = $CorSuave
            }
        }
    }
    $txtLibera = ''
    if ($libera -gt 0 -or $lixeira -gt 0 -or $semTamanho -gt 0) {
        $txtLibera = '   |   Vai liberar cerca de {0}' -f (Format-Tam $libera)
        if ($semTamanho -gt 0) { $txtLibera += ' ou mais' }
        if ($lixeira -gt 0) { $txtLibera += (' (+ {0} na Lixeira, liberados ao esvaziá-la)' -f (Format-Tam $lixeira)) }
    }
    Set-Status ('{0} item(ns) selecionado(s){1}   |   Espaço livre em {2} {3}' -f $total, $txtLibera, $env:SystemDrive, (Format-Tam (Get-Livre)))
}

function Novo-Botao([string]$texto, [scriptblock]$acao) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $texto
    $b.AutoSize = $true
    $b.Height = 30
    $b.Padding = New-Object System.Windows.Forms.Padding(6, 0, 6, 0)
    $b.Tag = $acao
    $b.Add_Click({
        try { & $this.Tag }
        catch {
            Write-Log ('ERRO: {0}' -f $_.Exception.Message)
            Msg ('Erro: {0}' -f $_.Exception.Message) 'OK' 'Error' | Out-Null
            Set-Botoes $true
        }
    })
    [void]$script:Controlaveis.Add($b)
    return $b
}

function Nova-Aba($chave, $titulo, $dica) {
    $aba = New-Object System.Windows.Forms.TabPage
    $aba.Text = $titulo
    $aba.Padding = New-Object System.Windows.Forms.Padding(6)

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $dica
    $lbl.Dock = 'Top'
    $lbl.Height = 42
    $lbl.ForeColor = [System.Drawing.Color]::FromArgb(60, 60, 60)
    $lbl.Padding = New-Object System.Windows.Forms.Padding(2, 4, 2, 0)

    $grade = Nova-Grade

    $barra = New-Object System.Windows.Forms.FlowLayoutPanel
    $barra.Dock = 'Bottom'
    $barra.Height = 40
    $barra.Padding = New-Object System.Windows.Forms.Padding(0, 4, 0, 0)
    foreach ($b in @(@('Marcar recomendados', 'rec'), @('Marcar todos (menos "Cuidado")', 'todos'), @('Desmarcar todos', 'nenhum'))) {
        $btn = New-Object System.Windows.Forms.Button
        $btn.Text = $b[0]
        $btn.AutoSize = $true
        $btn.Height = 28
        $btn.Tag = @{ Grade = $grade; Modo = $b[1] }
        $btn.Add_Click({ Marcar-Grade $this.Tag.Grade $this.Tag.Modo })
        $barra.Controls.Add($btn)
        [void]$script:Controlaveis.Add($btn)
    }
    $resumo = New-Object System.Windows.Forms.Label
    $resumo.AutoSize = $true
    $resumo.Margin = New-Object System.Windows.Forms.Padding(16, 9, 0, 0)
    $barra.Controls.Add($resumo)
    $script:Resumos[$chave] = $resumo
    $script:Barras[$chave] = $barra

    $aba.Controls.Add($grade)
    $aba.Controls.Add($lbl)
    $aba.Controls.Add($barra)
    $grade.BringToFront()

    $script:Grades[$chave] = $grade
    $script:Abas[$chave] = $aba
    $script:TitulosAbas[$chave] = $titulo
    $script:Tabs.TabPages.Add($aba)
}

function Set-Botoes([bool]$ativo) {
    foreach ($c in $script:Controlaveis) { $c.Enabled = $ativo }
    foreach ($g in $script:Grades.Values) { $g.Enabled = $ativo }
    if ($ativo -and $script:BtnPath) { $script:BtnPath.Enabled = (@($script:Diag.PathFaltando).Count -gt 0) }
}

function Analisar-Tudo {
    Set-Botoes $false
    $inicio = Get-Date
    $passos = 9
    Mostrar-Progresso $true $false
    $script:BarraGeral.Maximum = $passos
    $script:BarraGeral.Value = 0
    $script:BarraItem.Style = 'Marquee'
    $script:LblProg.Text = 'Analisando o computador (1 de {0}): visão geral...' -f $passos
    $script:LblTempoItem.Text = 'Nada é alterado durante a análise.'
    $script:LblTempoGeral.Text = ''
    [System.Windows.Forms.Application]::DoEvents()
    try {
        try { Mostrar-VisaoGeral (Analisar-VisaoGeral) }
        catch { Write-Log ('Erro na visão geral: {0}' -f $_.Exception.Message) }
        $etapas = [ordered]@{
            Apps          = { Get-ItensApps }
            Programas     = { Get-ItensProgramas }
            Inicializacao = { Get-ItensInicio }
            Servicos      = { Get-ItensServicos }
            Tarefas       = { Get-ItensTarefas }
            Ajustes       = { Get-ItensAjustes }
            Limpeza       = { Get-ItensLimpeza }
            Arquivos      = { Get-ItensArquivos }
        }
        $passo = 1
        foreach ($k in @($etapas.Keys)) {
            $passo++
            $script:BarraGeral.Value = [Math]::Min($passos, $passo - 1)
            $script:LblProg.Text = 'Analisando o computador ({0} de {1}): {2}...' -f $passo, $passos, $script:TitulosAbas[$k]
            $script:LblTempoGeral.Text = 'Total: {0}' -f (Format-Duracao ((Get-Date) - $inicio))
            Set-Status ('Analisando: {0}...' -f $script:TitulosAbas[$k])
            $itens = @()
            try { $itens = & $etapas[$k] }
            catch { Write-Log ('Erro ao analisar {0}: {1}' -f $script:TitulosAbas[$k], $_.Exception.Message) }
            Preencher-Grade $script:Grades[$k] $itens
        }
        Atualizar-AcaoArquivos
        if ($script:TxtBusca -and $script:TxtBusca.Text) { Aplicar-Filtro }
    } finally {
        Mostrar-Progresso $false
        Set-Botoes $true
    }
    if ($script:CmbPerfil.SelectedIndex -gt 0) { Aplicar-Perfil } else { Atualizar-Contagem }
}

function Reparar-Windows {
    $aviso = ''
    $wu = Get-Service -Name wuauserv -ErrorAction SilentlyContinue
    if ($wu -and [string]$wu.StartType -eq 'Disabled') {
        $aviso = "`r`n`r`nATENÇÃO: o Windows Update está desativado. O DISM usa ele para baixar os arquivos corretos e pode falhar."
    }
    $texto = "Vai verificar e reparar os arquivos do Windows em duas etapas:`r`n`r`n1. DISM: conserta a imagem do Windows (precisa de internet)`r`n2. SFC: verifica e substitui arquivos corrompidos`r`n`r`nLeva de 15 a 60 minutos. Uma janela preta mostra o progresso; no final, pressione uma tecla para fechá-la.{0}`r`n`r`nContinuar?" -f $aviso
    if ((Msg $texto 'YesNo' 'Question') -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    Iniciar-Log
    Set-Botoes $false
    try {
        Write-Log 'Reparo do Windows iniciado (DISM + SFC)...'
        Set-Status 'Reparando o Windows: acompanhe na janela preta...'
        $linha = '/c title Reparando o Windows & echo ETAPA 1 de 2 - DISM (pode parar um tempo em 20 ou 62 por cento, e normal) & echo. & %SystemRoot%\System32\Dism.exe /Online /Cleanup-Image /RestoreHealth & echo. & echo ETAPA 2 de 2 - SFC & echo. & %SystemRoot%\System32\sfc.exe /scannow & echo. & echo Reparo concluido. Pressione uma tecla para fechar esta janela. & pause >nul'
        $proc = Start-Process -FilePath (Join-Path $Sys32 'cmd.exe') -ArgumentList $linha -PassThru
        Aguardar-Processo $proc
        Write-Log '[OK]     Reparo concluído. Detalhes em C:\Windows\Logs\CBS\CBS.log e C:\Windows\Logs\DISM\dism.log'
    } finally {
        Set-Botoes $true
        Atualizar-Contagem
    }
}

function Corrigir-PathUI {
    $faltando = @(Get-PathFaltando)
    if ($faltando.Count -eq 0) { Msg 'O PATH do sistema já está completo.' | Out-Null; return }
    $texto = "Adicionar estas pastas do Windows na variável PATH do sistema?`r`n`r`n{0}`r`n`r`nO valor atual é salvo num arquivo de backup antes da alteração." -f ($faltando -join "`r`n")
    if ((Msg $texto 'YesNo' 'Question') -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    Iniciar-Log
    $backup = Join-Path (Get-PastaBackup) ('backup-path-{0:yyyyMMdd-HHmmss}.txt' -f (Get-Date))
    Set-Content -LiteralPath $backup -Value (Get-PathSistema) -Encoding UTF8
    Corrigir-Path $faltando
    Write-Log ('[OK]     PATH corrigido: adicionado {0}. Valor anterior salvo em {1}' -f ($faltando -join ';'), $backup)
    $script:Diag.PathFaltando = @(Get-PathFaltando)
    $script:BtnPath.Enabled = ($script:Diag.PathFaltando.Count -gt 0)
    Msg 'PATH corrigido. Programas abertos a partir de agora já enxergam a correção (alguns só depois de reiniciar o computador).' | Out-Null
}

function Verificar-Atualizacoes {
    Set-Botoes $false
    Set-Status 'Procurando atualizações no Windows Update (pode levar alguns minutos, a janela pode parecer travada)...'
    try {
        $sessao = New-Object -ComObject 'Microsoft.Update.Session'
        $busca = $sessao.CreateUpdateSearcher()
        $resultado = $busca.Search("IsInstalled=0 and IsHidden=0 and Type='Software'")
        $titulos = @()
        foreach ($u in $resultado.Updates) { $titulos += ('- ' + $u.Title) }
        if ($titulos.Count -eq 0) {
            Msg 'Nenhuma atualização pendente.' | Out-Null
        } else {
            $texto = "{0} atualização(ões) pendente(s):`r`n`r`n{1}`r`n`r`nAbrir o Windows Update para instalar?" -f $titulos.Count, (($titulos | Select-Object -First 15) -join "`r`n")
            if ((Msg $texto 'YesNo' 'Question') -eq [System.Windows.Forms.DialogResult]::Yes) { Start-Process 'ms-settings:windowsupdate' }
        }
    } catch {
        Msg ("Não foi possível consultar o Windows Update:`r`n{0}`r`n`r`nCostuma acontecer quando o serviço Windows Update está desativado ou sem internet." -f (Resumir-Erro $_.Exception.Message)) 'OK' 'Warning' | Out-Null
    } finally {
        Set-Botoes $true
        Atualizar-Contagem
    }
}

function Copiar-Relatorio {
    if (-not $script:RtVisao.Text) { return }
    [System.Windows.Forms.Clipboard]::SetText($script:RtVisao.Text)
    Msg 'Relatório copiado. Cole (Ctrl+V) onde quiser, por exemplo numa mensagem.' | Out-Null
}

# O que já foi feito neste PC, na forma de "otimizar" (para outros PCs ficarem iguais)
function Get-ItensModelo {
    $itens = @()
    $instalados = @{}
    foreach ($k in @($script:Grades.Keys)) {
        if (@('Arquivos', 'Programas') -contains $k) { continue }
        foreach ($r in $script:Grades[$k].Rows) {
            $it = $r.Tag
            if ($k -eq 'Apps') { $instalados[[string]$it.Id] = $true }
            if ($r.Cells['Sel'].Value -eq $true) { continue }     # já entra como marcado
            $acao = $null
            if ($it.Acao -eq 'Reativar') { $acao = 'Desativar' }
            elseif ($it.Acao -eq 'Reverter') { $acao = 'Aplicar' }
            elseif ($it.Estado -eq 'Já limpo' -and $it.Nivel -eq 'Recomendado') { $acao = $it.Acao }
            if ($acao) { $itens += [pscustomobject]@{ Aba = $k; Tipo = $it.Tipo; Id = [string]$it.Id; Acao = $acao; Nome = $it.Nome } }
        }
    }
    # Apps removidos não aparecem mais na lista: entram os recomendados do catálogo que não estão aqui
    foreach ($c in $CatalogoApps) {
        if ($c[3] -ne 'Recomendado' -or $c[0] -match '[\*\?]' -or $instalados.ContainsKey($c[0])) { continue }
        $itens += [pscustomobject]@{ Aba = 'Apps'; Tipo = 'App'; Id = $c[0]; Acao = 'Remover'; Nome = $c[1] }
    }
    return $itens
}

function Salvar-Selecao {
    $dlg = New-Object System.Windows.Forms.SaveFileDialog
    $dlg.Filter = 'Seleção do Otimizador (*.json)|*.json'
    $dlg.FileName = 'selecao-otimizador.json'
    $dlg.InitialDirectory = $PastaApp
    if ($dlg.ShowDialog($script:Form) -ne [System.Windows.Forms.DialogResult]::OK) { return }
    $lista = New-Object System.Collections.ArrayList
    foreach ($k in @($script:Grades.Keys)) {
        if ($k -eq 'Arquivos') { continue }   # arquivos são diferentes em cada PC
        foreach ($r in $script:Grades[$k].Rows) {
            if ($r.Cells['Sel'].Value -eq $true) {
                [void]$lista.Add([pscustomobject]@{ Aba = $k; Tipo = $r.Tag.Tipo; Id = [string]$r.Tag.Id; Acao = $r.Tag.Acao; Nome = $r.Tag.Nome })
            }
        }
    }
    $marcados = $lista.Count

    # Este PC como modelo: o que já foi feito aqui também vai para o arquivo
    $modelo = @(Get-ItensModelo)
    $usouModelo = $false
    if ($modelo.Count -gt 0) {
        $apps = @($modelo | Where-Object { $_.Aba -eq 'Apps' })
        $outros = $modelo.Count - $apps.Count
        $exemplos = @($apps | Select-Object -First 6 | ForEach-Object { $_.Nome }) -join ', '
        if ($apps.Count -gt 6) { $exemplos += (' e mais {0}' -f ($apps.Count - 6)) }
        $pergunta = @(
            'Usar este PC como MODELO para os outros?',
            '',
            ('- {0} item(ns) já otimizado(s) aqui (ajustes, serviços, tarefas, inicialização e limpezas)' -f $outros),
            ('- {0} app(s) recomendado(s) que não estão instalados aqui (provavelmente já removidos){1}' -f $apps.Count, $(if ($exemplos) { ': ' + $exemplos } else { '' })),
            '',
            'Sim = incluir tudo isso: os outros PCs ficam iguais a este (o que não existir neles é pulado)',
            ('Não = salvar só os {0} item(ns) marcados agora' -f $marcados)
        ) -join "`r`n"
        if ((Msg $pergunta 'YesNo' 'Question') -eq [System.Windows.Forms.DialogResult]::Yes) {
            foreach ($m in $modelo) { [void]$lista.Add($m) }
            $usouModelo = $true
        }
    }
    if ($lista.Count -eq 0) {
        Msg 'Nada para salvar: nenhum item marcado. Marque os itens (ou escolha um perfil) e tente de novo.' 'OK' 'Warning' | Out-Null
        return
    }

    $json = ConvertTo-Json -InputObject @($lista.ToArray()) -Depth 3
    Set-Content -LiteralPath $dlg.FileName -Value $json -Encoding UTF8
    $texto = "{0} item(ns) salvos em:`r`n{1}`r`n`r`nEm outro computador: use ""Carregar seleção"", o atalho de dois cliques ou o botão ""Seguir pela rede""." -f $lista.Count, $dlg.FileName
    if ($usouModelo) { $texto = $texto.Replace(' item(ns) salvos', (' item(ns) salvos ({0} marcados + {1} do modelo)' -f $marcados, ($lista.Count - $marcados))) }
    if (-not $ModoExe) { Msg $texto | Out-Null; return }

    # Atalho "Aplicar <nome>.cmd" + cópia do Otimizador.exe na mesma pasta (pendrive ou pasta da rede)
    $pasta = Split-Path -Parent $dlg.FileName
    $nome = [System.IO.Path]::GetFileName($dlg.FileName)
    $nomeCmd = 'Aplicar {0}.cmd' -f [System.IO.Path]::GetFileNameWithoutExtension($nome)
    $r = Msg ($texto + "`r`n`r`nCriar também nesta pasta um atalho para aplicar a seleção com dois cliques em outros PCs?`r`n`r`n- Otimizador.exe (cópia deste programa)`r`n- {0}" -f $nomeCmd) 'YesNo' 'Question'
    if ($r -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    if ($nome -match '[^\x20-\x7E]') {
        Msg 'O atalho não foi criado: o nome do arquivo tem acentos ou caracteres especiais, que o .cmd não aceita. Salve com um nome simples, como loja.json.' 'OK' 'Warning' | Out-Null
        return
    }
    try {
        $exeDestino = Join-Path $pasta 'Otimizador.exe'
        if ($ExeAtual -ne $exeDestino) { Copy-Item -LiteralPath $ExeAtual -Destination $exeDestino -Force -ErrorAction Stop }
        $cmd = @(
            '@echo off',
            ('rem Gerado pelo Otimizador do Windows: aplica a selecao "{0}" neste computador.' -f $nome),
            'rem Programas e arquivos grandes ficam de fora (precisam da janela). O PC nao e reiniciado.',
            ('"%~dp0Otimizador.exe" -Selecao "%~dp0{0}" -Silencioso -Resumo' -f $nome)
        )
        [System.IO.File]::WriteAllText((Join-Path $pasta $nomeCmd), (($cmd -join "`r`n") + "`r`n"), [System.Text.Encoding]::ASCII)
        Msg ("Atalho criado em:`r`n{0}`r`n`r`nNo outro computador, dê dois cliques em ""{1}"" e clique em Sim no UAC. O resultado aparece no final e fica em C:\ProgramData\Otimizador\selecao-rede.log." -f $pasta, $nomeCmd) | Out-Null
    } catch {
        Msg ('Não foi possível criar o atalho: {0}' -f $_.Exception.Message) 'OK' 'Error' | Out-Null
    }
}

# Botão "Seguir pela rede": este PC passa a aplicar sozinho uma seleção de uma pasta compartilhada
function Configurar-Rede {
    if (Test-TarefaRede) {
        $caminho = [string](Ler-Reg $ChaveOtimizador 'SelecaoRede')
        $ultima = 'ainda não rodou'
        $info = Get-ScheduledTaskInfo -TaskPath $TarefaPasta -TaskName $TarefaRede -ErrorAction SilentlyContinue
        if ($info -and $info.LastRunTime -and $info.LastRunTime.Year -gt 2000) {
            $resultado = 'sem falhas'
            if ($info.LastTaskResult -eq 1) { $resultado = 'arquivo inacessível' }
            elseif ($info.LastTaskResult -eq 2) { $resultado = 'com falhas, veja o registro' }
            elseif ($info.LastTaskResult -ne 0) { $resultado = 'código {0}' -f $info.LastTaskResult }
            $ultima = '{0:dd/MM/yyyy HH:mm} ({1})' -f $info.LastRunTime, $resultado
        }
        $texto = ("Este computador já segue a seleção:`r`n{0}`r`n`r`nÚltima execução: {1}`r`nRegistro: C:\ProgramData\Otimizador\selecao-rede.log`r`n`r`nSim = aplicar agora`r`nNão = parar de seguir (remove a tarefa)`r`nCancelar = fechar" -f $caminho, $ultima)
        $r = Msg $texto 'YesNoCancel' 'Information' 3
        if ($r -eq [System.Windows.Forms.DialogResult]::Yes) {
            Start-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaRede -ErrorAction Stop
            Msg 'Aplicação iniciada em segundo plano. Acompanhe em C:\ProgramData\Otimizador\selecao-rede.log.' | Out-Null
        } elseif ($r -eq [System.Windows.Forms.DialogResult]::No) {
            if ((Msg 'Parar de seguir a seleção da rede neste computador? O que já foi aplicado continua como está.' 'YesNo' 'Question' 2) -eq [System.Windows.Forms.DialogResult]::Yes) {
                Remover-TarefaRede
                Write-Log '[OK]     Este computador deixou de seguir a seleção da rede'
                Msg 'Pronto: este computador não segue mais a seleção da rede.' | Out-Null
            }
        }
        return
    }

    $explica = @(
        'Este computador vai seguir sozinho uma seleção salva numa PASTA COMPARTILHADA da rede (ex.: \\ESCRITORIO\Otimizador\loja.json).',
        '',
        '- Quando: 5 minutos depois de entrar no Windows e todo dia às 6h (ou assim que ligar).',
        '- O que faz: aplica só o que ainda falta; o que já está otimizado é pulado.',
        '- Limpezas: no máximo a cada 7 dias (DISM e compactação a cada 30).',
        '- Programas e arquivos grandes ficam de fora. O PC nunca é reiniciado.',
        ('- Roda na conta {0}, que precisa conseguir abrir a pasta da rede.' -f [Security.Principal.WindowsIdentity]::GetCurrent().Name),
        '- O resultado vai para a subpasta "logs" da pasta da rede (se ela permitir gravar).',
        '',
        'Para mudar o que todos os PCs fazem, basta trocar o arquivo .json na pasta.',
        '',
        'Escolher o arquivo agora?'
    ) -join "`r`n"
    if ((Msg $explica 'YesNo' 'Question') -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Filter = 'Seleção do Otimizador (*.json)|*.json'
    $dlg.Title = 'Escolha a seleção na pasta da rede (ex.: \\ESCRITORIO\Otimizador\loja.json)'
    if ($dlg.ShowDialog($script:Form) -ne [System.Windows.Forms.DialogResult]::OK) { return }
    $caminho = Resolver-CaminhoRede $dlg.FileName
    if (-not $caminho.StartsWith('\\')) {
        $aviso = "O arquivo escolhido não está numa pasta de rede:`r`n{0}`r`n`r`nAssim só este computador consegue lê-lo. Para vários PCs, compartilhe a pasta e escolha o arquivo pelo caminho de rede (\\NOME-DO-PC\pasta\arquivo.json).`r`n`r`nUsar este arquivo mesmo assim?" -f $caminho
        if ((Msg $aviso 'YesNo' 'Warning' 2) -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    }
    try { $itens = @(Ler-Selecao $caminho) }
    catch { Msg ('Não foi possível ler a seleção: {0}' -f $_.Exception.Message) 'OK' 'Error' | Out-Null; return }
    if ($itens.Count -eq 0) { Msg 'O arquivo não tem nenhum item. Marque os itens, use "Salvar seleção" e tente de novo.' 'OK' 'Warning' | Out-Null; return }
    Criar-TarefaRede $caminho
    Write-Log ('[OK]     Este computador passa a seguir a seleção {0}' -f $caminho)
    $r = Msg ("Pronto. Este computador segue a seleção ({0} itens):`r`n{1}`r`n`r`nAplicar agora também? (roda em segundo plano)" -f $itens.Count, $caminho) 'YesNo' 'Question'
    if ($r -eq [System.Windows.Forms.DialogResult]::Yes) { Start-ScheduledTask -TaskPath $TarefaPasta -TaskName $TarefaRede -ErrorAction Stop }
}

function Carregar-Selecao([string]$caminho) {
    if (-not $caminho) {
        $dlg = New-Object System.Windows.Forms.OpenFileDialog
        $dlg.Filter = 'Seleção do Otimizador (*.json)|*.json'
        $dlg.InitialDirectory = $PastaApp
        if ($dlg.ShowDialog($script:Form) -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $caminho = $dlg.FileName
    }
    try { $itens = @(Ler-Selecao $caminho) }
    catch { Msg ('Não foi possível ler a seleção:{0}{1}{0}{0}{2}' -f [Environment]::NewLine, $caminho, $_.Exception.Message) 'OK' 'Error' | Out-Null; return }
    $chaves = @{}
    foreach ($i in $itens) { $chaves[(Chave-Item $i.Tipo $i.Id $i.Acao)] = $true }
    $achados = 0
    $script:Preenchendo = $true
    foreach ($k in @($script:Grades.Keys)) {
        foreach ($r in $script:Grades[$k].Rows) {
            $marcar = $chaves.ContainsKey((Chave-Item $r.Tag.Tipo $r.Tag.Id $r.Tag.Acao))
            $r.Cells['Sel'].Value = $marcar
            if ($marcar) { $achados++ }
        }
    }
    $script:Preenchendo = $false
    Atualizar-Contagem
    $texto = '{0} item(ns) da seleção foram marcados.' -f $achados
    $faltam = $itens.Count - $achados
    if ($faltam -gt 0) { $texto += "`r`n{0} item(ns) não existem neste computador ou já estão otimizados." -f $faltam }
    Msg $texto | Out-Null
}

# Janela "Pastas de backup e log": onde salvar o backup do registro e o log
function Configurar-Pastas {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Pastas de backup e log'
    $f.FormBorderStyle = 'FixedDialog'
    $f.MaximizeBox = $false; $f.MinimizeBox = $false; $f.ShowIcon = $false; $f.ShowInTaskbar = $false
    $f.StartPosition = 'CenterParent'
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9.5)
    $f.ClientSize = New-Object System.Drawing.Size(640, 300)

    $info = New-Object System.Windows.Forms.Label
    $info.Text = 'O ponto de restauração é guardado pelo próprio Windows, numa pasta protegida do disco ' + $env:SystemDrive + ' (System Volume Information), e não dá para mudar o lugar. Aqui você escolhe onde o Otimizador salva os arquivos dele:'
    $info.Location = New-Object System.Drawing.Point(16, 14)
    $info.Size = New-Object System.Drawing.Size(608, 58)

    $campos = @{}
    $y = 80
    foreach ($def in @(@('PastaBackup', 'Backup do registro (arquivos .reg para desfazer):'), @('PastaLog', 'Registro do que foi feito (arquivo .log):'))) {
        $lbl = New-Object System.Windows.Forms.Label
        $lbl.Text = $def[1]
        $lbl.AutoSize = $true
        $lbl.Location = New-Object System.Drawing.Point(16, $y)
        $txt = New-Object System.Windows.Forms.TextBox
        $txt.ReadOnly = $true
        $txt.BackColor = [System.Drawing.Color]::White
        $txt.Text = Get-PastaConfigurada $def[0]
        $txt.Location = New-Object System.Drawing.Point(16, ($y + 24))
        $txt.Size = New-Object System.Drawing.Size(500, 26)
        $btn = New-Object System.Windows.Forms.Button
        $btn.Text = 'Procurar...'
        $btn.Location = New-Object System.Drawing.Point(524, ($y + 22))
        $btn.Size = New-Object System.Drawing.Size(100, 30)
        $btn.Tag = $txt
        $btn.Add_Click({
            param($s, $e)
            $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
            $dlg.Description = 'Escolha a pasta'
            $dlg.SelectedPath = $s.Tag.Text
            if ($dlg.ShowDialog($s.FindForm()) -eq [System.Windows.Forms.DialogResult]::OK) { $s.Tag.Text = $dlg.SelectedPath }
            $dlg.Dispose()
        })
        $f.Controls.AddRange(@($lbl, $txt, $btn))
        $campos[$def[0]] = $txt
        $y += 70
    }

    $padrao = New-Object System.Windows.Forms.Button
    $padrao.Text = 'Usar a pasta do programa'
    $padrao.AutoSize = $true
    $padrao.Location = New-Object System.Drawing.Point(16, 252)
    $padrao.Add_Click({ foreach ($t in $campos.Values) { $t.Text = $PastaApp } }.GetNewClosure())
    $salvar = New-Object System.Windows.Forms.Button
    $salvar.Text = 'Salvar'
    $salvar.Size = New-Object System.Drawing.Size(100, 30)
    $salvar.Location = New-Object System.Drawing.Point(416, 252)
    $salvar.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $cancelar = New-Object System.Windows.Forms.Button
    $cancelar.Text = 'Cancelar'
    $cancelar.Size = New-Object System.Drawing.Size(100, 30)
    $cancelar.Location = New-Object System.Drawing.Point(524, 252)
    $cancelar.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $f.Controls.AddRange(@($info, $padrao, $salvar, $cancelar))
    $f.AcceptButton = $salvar
    $f.CancelButton = $cancelar

    if ($f.ShowDialog($script:Form) -eq [System.Windows.Forms.DialogResult]::OK) {
        foreach ($nome in @($campos.Keys)) {
            $valor = $campos[$nome].Text
            try {
                if (-not $valor -or $valor -eq $PastaApp) { Apagar-Reg $ChaveOtimizador $nome }
                else { Gravar-Reg $ChaveOtimizador $nome $valor 'String' }
            } catch {
                Msg ('Não foi possível salvar a pasta: {0}' -f $_.Exception.Message) 'OK' 'Error' | Out-Null
            }
        }
        Set-Status ('Backup do registro em {0}   |   Log em {1}' -f (Get-PastaBackup), (Get-PastaLog))
    }
    $f.Dispose()
}

# Caixa de mensagem com botões de texto livre. Devolve o índice do botão
# clicado, ou -1 se a janela for fechada pelo X.
function Escolher-Opcao([string]$texto, [string[]]$botoes, [int]$padrao = 0, $icone = [System.Drawing.SystemIcons]::Question) {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = $TituloApp
    $f.FormBorderStyle = 'FixedDialog'
    $f.MaximizeBox = $false
    $f.MinimizeBox = $false
    $f.ShowIcon = $false
    $f.ShowInTaskbar = $false
    $f.StartPosition = 'CenterParent'
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9.5)
    $f.BackColor = [System.Drawing.Color]::White
    $f.Tag = -1

    $img = New-Object System.Windows.Forms.PictureBox
    $img.Image = $icone.ToBitmap()
    $img.SizeMode = 'AutoSize'
    $img.Location = New-Object System.Drawing.Point(20, 22)

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $texto
    $lbl.AutoSize = $true
    $lbl.MaximumSize = New-Object System.Drawing.Size(470, 0)
    $lbl.Location = New-Object System.Drawing.Point(68, 22)

    $rodape = New-Object System.Windows.Forms.FlowLayoutPanel
    $rodape.Dock = 'Bottom'
    $rodape.FlowDirection = 'RightToLeft'
    $rodape.Height = 54
    $rodape.Padding = New-Object System.Windows.Forms.Padding(10, 10, 10, 10)
    $rodape.BackColor = [System.Drawing.Color]::FromArgb(240, 240, 240)
    for ($i = $botoes.Count - 1; $i -ge 0; $i--) {
        $b = New-Object System.Windows.Forms.Button
        $b.Text = $botoes[$i]
        $b.AutoSize = $true
        $b.MinimumSize = New-Object System.Drawing.Size(120, 32)
        $b.Padding = New-Object System.Windows.Forms.Padding(6, 0, 6, 0)
        $b.Tag = $i
        $b.Add_Click({ param($s, $e) $s.FindForm().Tag = [int]$s.Tag; $s.FindForm().Close() })
        $rodape.Controls.Add($b)
        if ($i -eq $padrao) { $f.AcceptButton = $b }
    }

    $f.Controls.AddRange(@($img, $lbl, $rodape))
    $altura = [Math]::Max($lbl.PreferredSize.Height, 32) + 22 + 24 + $rodape.Height
    $f.ClientSize = New-Object System.Drawing.Size(560, $altura)
    if ($f.AcceptButton) { $f.Add_Shown({ param($s, $e) $s.AcceptButton.Focus() }) }
    if ($script:Form) { [void]$f.ShowDialog($script:Form) } else { [void]$f.ShowDialog() }
    $r = [int]$f.Tag
    $f.Dispose()
    return $r
}

# Antes de limpar o cache: se houver navegador aberto, o usuário escolhe
# fechar ele mesmo, deixar o Otimizador fechar ou limpar assim mesmo.
# Devolve $false se a aplicação inteira deve ser cancelada.
function Resolver-NavegadoresAbertos {
    $script:NotaNavegadores = $null
    $botoes = @('Fechar para mim', 'Vou fechar eu mesmo', 'Limpar assim mesmo')
    $primeira = $true
    while ($true) {
        $abertos = @(Get-NavegadoresAbertos)
        if ($abertos.Count -eq 0) {
            if (-not $primeira) { $script:NotaNavegadores = 'Navegadores fechados pelo usuário antes da limpeza do cache.' }
            return $true
        }
        $lista = (@(Get-DescricaoNavegadores $abertos) | ForEach-Object { '    - ' + $_ }) -join [Environment]::NewLine
        $nl = [Environment]::NewLine
        if ($primeira) {
            $texto = 'Para limpar o cache, o navegador precisa estar fechado. Estes estão abertos agora:' + $nl + $nl + $lista + $nl + $nl +
                'Salve o que estiver fazendo (formulários, downloads) antes. Depois, as abas costumam voltar com Ctrl+Shift+T.' + $nl + $nl +
                '- Fechar para mim: o Otimizador fecha os navegadores agora.' + $nl +
                '- Vou fechar eu mesmo: feche e depois clique em "Já fechei".' + $nl +
                '- Limpar assim mesmo: limpa só o que não estiver em uso.' + $nl + $nl +
                'Fechar esta janela cancela a aplicação.'
            $escolha = Escolher-Opcao $texto $botoes 1 ([System.Drawing.SystemIcons]::Warning)
        } else {
            $texto = 'Feche estes navegadores e depois clique em "Já fechei":' + $nl + $nl + $lista + $nl + $nl +
                'Navegadores "em segundo plano" continuam rodando mesmo sem janela. Feche pelo ícone perto do relógio ou deixe o Otimizador fechar.' + $nl + $nl +
                'Fechar esta janela cancela a aplicação.'
            $escolha = Escolher-Opcao $texto @('Já fechei', 'Fechar para mim', 'Limpar assim mesmo') 0 ([System.Drawing.SystemIcons]::Warning)
            # mesmos significados da primeira pergunta
            $escolha = @{ 0 = 1; 1 = 0; 2 = 2; -1 = -1 }[$escolha]
        }
        $primeira = $false
        switch ($escolha) {
            0 {
                Set-Status 'Fechando os navegadores...'
                $nomes = (@(Get-DescricaoNavegadores $abertos)) -join ', '
                if (Fechar-Navegadores) { $script:NotaNavegadores = ('Navegadores fechados pelo Otimizador: {0}.' -f $nomes) }
                else { $script:NotaNavegadores = 'Alguns navegadores não fecharam; os arquivos em uso serão pulados.' }
                Set-Status ''
                return $true
            }
            1 { continue }
            2 { $script:NotaNavegadores = 'Navegador aberto: limpeza do cache feita assim mesmo (arquivos em uso pulados).'; return $true }
            default { return $false }
        }
    }
}

function Aplicar-Selecionados {
    $sel = [ordered]@{}
    $total = 0
    foreach ($k in @($script:Grades.Keys)) {
        $lista = @()
        foreach ($r in $script:Grades[$k].Rows) { if ($r.Cells['Sel'].Value -eq $true) { $lista += $r.Tag } }
        if ($lista.Count -gt 0) { $sel[$k] = $lista; $total += $lista.Count }
    }
    if ($total -eq 0) { Msg 'Nenhum item marcado.' | Out-Null; return }

    $qtdDefinitivo = @($sel['Arquivos'] | Where-Object { $_ -and $_.Acao -eq $AcaoExcluir }).Count
    $qtdLixeira = @($sel['Arquivos'] | Where-Object { $_ -and $_.Acao -eq $AcaoLixeira }).Count
    $definitivo = ($qtdDefinitivo -gt 0)
    $linhas = @('Os seguintes itens serão processados:', '')
    foreach ($k in @($sel.Keys)) {
        $nomes = @($sel[$k] | Select-Object -First 6 | ForEach-Object { '{0} ({1})' -f $_.Nome, $_.Acao })
        $resto = $sel[$k].Count - $nomes.Count
        $txt = $nomes -join ', '
        if ($resto -gt 0) { $txt = '{0} e mais {1}' -f $txt, $resto }
        $linhas += ('- {0}: {1}' -f $script:TitulosAbas[$k], $txt)
    }
    $linhas += ''
    if ($sel.Contains('Apps'))      { $linhas += 'Apps removidos só voltam se forem instalados de novo pela Microsoft Store.' }
    if (@($sel['Programas'] | Where-Object { $_ -and $_.Acao -eq 'Desinstalar' }).Count -gt 0) { $linhas += 'Os desinstaladores dos programas abrem um de cada vez: siga as telas de cada um.' }
    if (@($sel['Programas'] | Where-Object { $_ -and $_.Acao -eq $AcaoRemoverLista }).Count -gt 0) { $linhas += 'Programas "fantasma" só saem da lista (o programa já não existe). Há backup do registro.' }
    if ($definitivo) {
        $linhas += ('ATENÇÃO: {0} arquivo(s) grande(s) serão EXCLUÍDOS DEFINITIVAMENTE. Eles NÃO vão para a Lixeira e não podem ser recuperados.' -f $qtdDefinitivo)
    }
    if ($qtdLixeira -gt 0) {
        $linhas += ('{0} arquivo(s) grande(s) vão para a Lixeira (dá para recuperar).' -f $qtdLixeira)
    }
    $cuidado = @($sel.Values | ForEach-Object { $_ } | Where-Object { $_.Nivel -eq 'Cuidado' }).Count
    if ($cuidado -gt 0) { $linhas += ('ATENÇÃO: {0} item(ns) marcado(s) como "Cuidado".' -f $cuidado) }
    $desfazer = @($sel.Values | ForEach-Object { $_ } | Where-Object { $_.Otimizado })
    if ($desfazer.Count -gt 0) {
        $linhas += ('ATENÇÃO: {0} item(ns) vão DESFAZER otimizações já feitas: {1}' -f $desfazer.Count, ((@($desfazer | Select-Object -First 5 | ForEach-Object { $_.Nome })) -join ', '))
    }
    $linhas += ''
    $linhas += 'Você pode acompanhar o progresso e cancelar os itens restantes a qualquer momento.'
    $linhas += ''
    $linhas += 'Continuar?'
    $icone = 'Question'
    $padrao = 1
    if ($cuidado -gt 0 -or $desfazer.Count -gt 0 -or $definitivo) { $icone = 'Warning' }
    if ($definitivo) { $padrao = 2 }
    if ((Msg ($linhas -join [Environment]::NewLine) 'YesNo' $icone $padrao) -ne [System.Windows.Forms.DialogResult]::Yes) { return }

    $limparNavegadores = @($sel.Values | ForEach-Object { $_ } | Where-Object { $_.Tipo -eq 'Limpeza' -and $_.Id -eq 'Navegadores' }).Count -gt 0
    $script:NotaNavegadores = $null
    if ($limparNavegadores -and -not (Resolver-NavegadoresAbertos)) { Set-Status 'Aplicação cancelada.'; return }

    $script:LogArq = Join-Path (Get-PastaLog) ('otimizador-{0:yyyyMMdd-HHmmss}.log' -f (Get-Date))
    $script:Provisionados = $null
    Set-Botoes $false
    $script:Tabs.SelectedTab = $script:AbaLog
    Write-Log '================ INÍCIO ================'
    if ($script:NotaNavegadores) { Write-Log ('[INFO]   {0}' -f $script:NotaNavegadores) }
    Set-Status 'Preparando a execução em segundo plano...'

    $ordem = $OrdemAplicacao
    try {
        $rs = Novo-Trabalhador
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript($RotinaAplicar.ToString())
        [void]$ps.AddParameter('Sel', $sel).AddParameter('Ordem', $ordem).AddParameter('CriarPonto', [bool]$script:ChkPonto.Checked)
        [void]$ps.AddParameter('Titulos', $script:TitulosAbas).AddParameter('Definitivo', $definitivo)
        $script:Trabalho = @{
            PS = $ps; RS = $rs; Handle = $ps.BeginInvoke(); Inicio = (Get-Date)
            Total = $total; Definitivo = $definitivo; TemArquivos = ($qtdLixeira -gt 0)
        }
    } catch {
        Write-Log ('[FALHOU] Não foi possível iniciar a execução: {0}' -f $_.Exception.Message)
        $script:Trabalho = $null
        Set-Botoes $true
        Msg ('Não foi possível iniciar a execução:{0}{1}' -f [Environment]::NewLine, $_.Exception.Message) 'OK' 'Error' | Out-Null
        return
    }

    $script:BarraGeral.Maximum = $total * 100
    $script:BarraGeral.Value = 0
    $script:BtnCancelar.Text = 'Cancelar'
    $script:BtnCancelar.Enabled = $true
    Mostrar-Progresso $true $true
    $script:Relogio.Start()
}

# ---------- Execução em segundo plano ----------
# A janela continua respondendo (barra de progresso, cronômetro e botão
# Cancelar) enquanto um runspace separado aplica os itens.

# Versões destas funções para o trabalhador: não mexem na janela direto,
# mandam tudo pelo $Canal, que a janela lê a cada 400 ms.
$FuncoesTrabalhador = @'
function Write-Log([string]$msg) {
    $linha = '{0:HH:mm:ss}  {1}' -f (Get-Date), $msg
    if ($LogArq) { Add-Content -LiteralPath $LogArq -Value $linha -Encoding UTF8 -ErrorAction SilentlyContinue }
    $Canal.Logs.Enqueue($linha)
}
function Set-Status([string]$msg) { $Canal.Status = $msg }
function Aguardar-Processo($proc) {
    $null = $proc.Handle
    while (-not $proc.HasExited) { Start-Sleep -Milliseconds 300 }
}
function Msg($texto, $botoes = 'OK', $icone = 'Information', [int]$botaoPadrao = 1) {
    $Canal.Resposta = $null
    $Canal.Pergunta = @{ Texto = $texto; Botoes = $botoes; Icone = $icone; Padrao = $botaoPadrao }
    while ($null -eq $Canal.Resposta) { Start-Sleep -Milliseconds 150 }
    $r = $Canal.Resposta
    $Canal.Resposta = $null
    return $r
}
function Na-Janela([string]$comando, [object[]]$argumentos = @()) {
    $Canal.RespostaJanela = $null
    $Canal.PedidoJanela = @{ Comando = $comando; Argumentos = $argumentos }
    while ($null -eq $Canal.RespostaJanela) { Start-Sleep -Milliseconds 100 }
    $r = $Canal.RespostaJanela
    $Canal.RespostaJanela = $null
    if ($r.Erro) { throw $r.Erro }
}
'@

function Novo-Trabalhador {
    $script:Canal = [hashtable]::Synchronized(@{
        Logs = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
        Cancelar = $false; N = 0; Item = 'Preparando...'; Dica = ''; Pct = -1; InicioItem = (Get-Date)
        Status = ''; Pergunta = $null; Resposta = $null; Resultado = $null; PedidoJanela = $null; RespostaJanela = $null
    })
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'STA'          # caixas de diálogo do Windows (Lixeira) e COM
    $rs.ThreadOptions = 'ReuseThread'
    $rs.Open()
    $pular = @('_', 'PSItem', 'args', 'input', 'this', 'Matches', 'Canal', 'FuncsIniciais', 'VarsIniciais')
    foreach ($v in @(Get-Variable -Scope Script)) {
        if ($script:VarsIniciais -contains $v.Name -or $pular -contains $v.Name) { continue }
        try { $rs.SessionStateProxy.SetVariable($v.Name, $v.Value) } catch { }
    }
    $rs.SessionStateProxy.SetVariable('Canal', $script:Canal)
    $funcs = @(Get-ChildItem -Path function: | Where-Object { $script:FuncsIniciais -notcontains $_.Name })
    $defs = ($funcs | ForEach-Object { "function {0} {{`n{1}`n}}" -f $_.Name, $_.Definition }) -join "`n"
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    try {
        [void]$ps.AddScript($defs + "`n" + $FuncoesTrabalhador).Invoke()
        if ($ps.Streams.Error.Count -gt 0) { throw $ps.Streams.Error[0].Exception }
    } finally { $ps.Dispose() }
    return $rs
}

# Roda dentro do trabalhador. Resultado vai em $Canal.Resultado.
$RotinaAplicar = {
    param($Sel, $Ordem, [bool]$CriarPonto, $Titulos, [bool]$Definitivo)
    $res = @{ Ok = 0; Falhas = 0; Pulados = 0; Ganho = [int64]0; Interrompido = $false; Manuais = @() }
    try {
        $livreAntes = Get-Livre
        if ($CriarPonto) {
            $Canal.Item = 'Criando ponto de restauração'; $Canal.Dica = 'normalmente de 15 segundos a 2 minutos'
            $Canal.Pct = -1; $Canal.InicioItem = Get-Date
            if (-not (Criar-Ponto)) {
                $r = Msg ("Não foi possível criar o ponto de restauração.`r`n`r`nContinuar mesmo assim? (O backup do registro continua sendo feito.)") 'YesNo' 'Warning'
                if ($r -ne [System.Windows.Forms.DialogResult]::Yes) {
                    Write-Log 'Cancelado pelo usuário.'
                    $res.Interrompido = $true
                    return
                }
            }
            $usoPonto = $livreAntes - (Get-Livre)
            if ($usoPonto -gt 50MB) { Write-Log ('   o ponto de restauração ocupou {0} (o Windows apaga os pontos antigos sozinho)' -f (Format-Tam $usoPonto)) }
        }
        $Canal.Item = 'Backup do registro'; $Canal.Dica = ''; $Canal.Pct = -1; $Canal.InicioItem = Get-Date
        try { Backup-Registro $Sel } catch { Write-Log ('[FALHOU] Backup do registro: {0}' -f (Resumir-Erro $_.Exception.Message)) }

        $n = 0
        foreach ($k in $Ordem) {
            if (-not $Sel.Contains($k)) { continue }
            foreach ($it in $Sel[$k]) {
                if ($Canal.Cancelar) { $res.Pulados++; continue }
                $n++
                $Canal.N = $n; $Canal.Item = $it.Nome; $Canal.Dica = (Dica-Item $it)
                $Canal.Pct = -1; $Canal.InicioItem = Get-Date; $Canal.Status = ''
                $antes = Get-Livre
                try {
                    Executar-Item $it | Out-Null
                    $res.Ok++
                    $ganho = (Get-Livre) - $antes
                    if ($ganho -gt 0) { $res.Ganho += $ganho }
                    if ($it.Tipo -eq 'Limpeza') { try { Marcar-LimpezaFeita $it.Id } catch { } }
                    $extra = ''
                    if ($ganho -gt 1MB) { $extra = ' - {0} liberados' -f (Format-Tam $ganho) }
                    Write-Log ('[OK]     {0} / {1}: {2}{3}' -f $Titulos[$k], $it.Acao, $it.Nome, $extra)
                } catch {
                    $msgErro = [string]$_.Exception.Message
                    if ($msgErro.StartsWith('MANUAL|')) {
                        $comoFazer = $msgErro.Substring(7)
                        $res.Manuais += ('{0}: {1}' -f $it.Nome, $comoFazer)
                        Write-Log ('[MANUAL] {0} / {1}: {2} - o Windows não deixa programas mudarem isso. Faça à mão: {3}' -f $Titulos[$k], $it.Acao, $it.Nome, $comoFazer)
                    } else {
                        $res.Falhas++
                        Write-Log ('[FALHOU] {0} / {1}: {2} - {3}' -f $Titulos[$k], $it.Acao, $it.Nome, (Resumir-Erro $msgErro))
                    }
                }
            }
        }
        if ($res.Pulados -gt 0) { Write-Log ('Cancelado pelo usuário: {0} item(ns) não foram aplicados.' -f $res.Pulados) }
        $txtManuais = ''
        if ($res.Manuais.Count -gt 0) { $txtManuais = ', {0} para fazer à mão' -f $res.Manuais.Count }
        Write-Log ('================ FIM: {0} ok, {1} falha(s){2}, {3} liberados ================' -f $res.Ok, $res.Falhas, $txtManuais, (Format-Tam $res.Ganho))
        Write-Log ('Registro salvo em: {0}' -f $LogArq)
    } catch {
        $res.Interrompido = $true
        Write-Log ('ERRO inesperado na execução: {0}' -f $_.Exception.Message)
    } finally {
        $Canal.Resultado = $res
    }
}

function Drenar-Log {
    if (-not $script:Canal) { return }
    $linhas = New-Object System.Collections.Generic.List[string]
    $l = $null
    while ($script:Canal.Logs.TryDequeue([ref]$l)) { $linhas.Add($l) }
    if ($linhas.Count -gt 0) { Add-LinhasLog $linhas.ToArray() }
}

function Mostrar-Progresso([bool]$visivel, [bool]$cancelavel = $false) {
    $script:BtnCancelar.Visible = $cancelavel
    $script:PainelProg.Visible = $visivel
}

# Chamado pelo relógio da janela a cada 400 ms enquanto há execução
function Atualizar-Progresso {
    $t = $script:Trabalho
    if (-not $t) { $script:Relogio.Stop(); return }
    $c = $script:Canal
    Drenar-Log
    if ($c.Pergunta) {
        $q = $c.Pergunta
        $c.Pergunta = $null
        $script:Relogio.Stop()
        try { $c.Resposta = (Msg $q.Texto $q.Botoes $q.Icone $q.Padrao) }
        catch { $c.Resposta = [System.Windows.Forms.DialogResult]::No }
        $script:Relogio.Start()
    }
    if ($c.PedidoJanela) {
        $p = $c.PedidoJanela
        $c.PedidoJanela = $null
        $script:Relogio.Stop()
        try {
            $argsJanela = @($p.Argumentos)
            & $p.Comando @argsJanela | Out-Null
            $c.RespostaJanela = @{ Erro = $null }
        } catch {
            $c.RespostaJanela = @{ Erro = [string]$_.Exception.Message }
        }
        $script:Relogio.Start()
    }
    try {
        $agora = Get-Date
        $n = [int]$c.N
        $pct = [int]$c.Pct
        if ($n -gt 0) { $script:LblProg.Text = 'Aplicando {0} de {1}: {2}' -f $n, $t.Total, $c.Item }
        else          { $script:LblProg.Text = [string]$c.Item }
        $parcial = 0
        if ($pct -ge 0) { $parcial = $pct }
        $script:BarraGeral.Value = [Math]::Min($script:BarraGeral.Maximum, [Math]::Max(0, $n - 1) * 100 + $parcial)
        if ($pct -ge 0) {
            if ($script:BarraItem.Style -ne 'Continuous') { $script:BarraItem.Style = 'Continuous' }
            $script:BarraItem.Value = [Math]::Min(100, $pct)
        } elseif ($script:BarraItem.Style -ne 'Marquee') {
            $script:BarraItem.Style = 'Marquee'
        }
        $decorrido = $agora - [datetime]$c.InicioItem
        $txt = 'Este item: {0}' -f (Format-Duracao $decorrido)
        if ($pct -ge 3 -and $pct -lt 100 -and $decorrido.TotalSeconds -ge 5) {
            $restante = [TimeSpan]::FromSeconds($decorrido.TotalSeconds * (100 - $pct) / $pct)
            $txt += '  |  {0}%  |  faltam cerca de {1} (estimativa)' -f $pct, (Format-Duracao $restante)
        } elseif ($pct -ge 0) {
            $txt += '  |  {0}%' -f $pct
        } elseif ($c.Dica) {
            $txt += '  |  ' + $c.Dica
        }
        $script:LblTempoItem.Text = $txt
        $script:LblTempoGeral.Text = 'Total: {0}' -f (Format-Duracao ($agora - $t.Inicio))
        if ($c.Cancelar) { Set-Status 'Cancelando: o item atual termina e os demais são pulados.' }
        elseif ($c.Status) { Set-Status ([string]$c.Status) }
        else { Set-Status ('Aplicando {0} de {1}...' -f $n, $t.Total) }
    } catch { }
    if ($t.Handle.IsCompleted) { Concluir-Trabalho }
}

function Concluir-Trabalho {
    $script:Relogio.Stop()
    $t = $script:Trabalho
    $script:Trabalho = $null
    try { [void]$t.PS.EndInvoke($t.Handle) }
    catch { Write-Log ('ERRO na execução: {0}' -f $_.Exception.Message) }
    Drenar-Log
    $res = $script:Canal.Resultado
    try { $t.PS.Dispose(); $t.RS.Close(); $t.RS.Dispose() } catch { }
    Mostrar-Progresso $false
    Set-Botoes $true
    if (-not $res) { $res = @{ Ok = 0; Falhas = 0; Pulados = 0; Ganho = [int64]0; Interrompido = $true } }
    if ($res.Interrompido -and $res.Ok -eq 0 -and $res.Falhas -eq 0) {
        Set-Status 'Nada foi aplicado.'
        return
    }

    Set-Status 'Atualizando a análise...'
    Analisar-Tudo
    $script:Tabs.SelectedTab = $script:AbaLog

    $fim = "Concluído.`r`n`r`n{0} item(ns) aplicado(s), {1} falha(s).`r`nEspaço liberado: {2}`r`nTempo total: {3}" -f $res.Ok, $res.Falhas, (Format-Tam $res.Ganho), (Format-Duracao ((Get-Date) - $t.Inicio))
    if ($res.Pulados -gt 0) { $fim += "`r`n`r`nCancelado: {0} item(ns) não foram aplicados e continuam marcados para depois." -f $res.Pulados }
    $manuais = @($res.Manuais | Where-Object { $_ })
    if ($manuais.Count -gt 0) {
        $fim += "`r`n`r`nO Windows não deixa programas mudarem estes itens. Faça à mão:`r`n- " + ($manuais -join "`r`n- ")
    }
    if ($t.TemArquivos -and -not $t.Definitivo) { $fim += "`r`n`r`nOs arquivos grandes foram para a Lixeira: o espaço só é liberado quando você esvaziar a Lixeira." }
    $fim += "`r`n`r`nReinicie o computador para tudo ter efeito. Reiniciar agora?"
    if ((Msg $fim 'YesNo' 'Information') -eq [System.Windows.Forms.DialogResult]::Yes) {
        Restart-Computer -Force
    }
}

function Cancelar-Trabalho {
    if (-not $script:Trabalho -or -not $script:Canal) { return }
    $script:Canal.Cancelar = $true
    $script:BtnCancelar.Enabled = $false
    $script:BtnCancelar.Text = 'Cancelando...'
    Write-Log 'Cancelamento pedido: o item atual vai terminar e os demais serão pulados.'
}

# Com "Excluir definitivamente" ligado, só os arquivos MARCADOS mudam para
# exclusão definitiva; os outros continuam como "Mover p/ Lixeira".
function Atualizar-AcaoArquivos {
    $g = $script:Grades['Arquivos']
    if (-not $g -or -not $script:ChkDefinitivo -or $script:AtualizandoAcao) { return }
    $script:AtualizandoAcao = $true
    try {
        foreach ($r in $g.Rows) {
            $acao = $AcaoLixeira
            if ($script:ChkDefinitivo.Checked -and $r.Cells['Sel'].Value -eq $true) { $acao = $AcaoExcluir }
            if ($r.Tag.Acao -ne $acao -or [string]$r.Cells['Acao'].Value -ne $acao) {
                $r.Tag.Acao = $acao
                $r.Cells['Acao'].Value = $acao
                if ($acao -eq $AcaoExcluir) { $r.Cells['Acao'].Style.ForeColor = $CorRuim }
                else { $r.Cells['Acao'].Style.ForeColor = [System.Drawing.Color]::Empty }
            }
        }
    } finally { $script:AtualizandoAcao = $false }
}

# ---------- Modo -Silencioso: aplica a seleção sem janela ----------
if ($Silencioso) {
    if (-not $Selecao) {
        [System.Windows.Forms.MessageBox]::Show('O modo -Silencioso precisa de -Selecao "arquivo.json".', $TituloApp, 'OK', 'Error') | Out-Null
        exit 1
    }
    $codigo = 1
    try { $codigo = [int](@(Executar-SelecaoSilenciosa ([System.IO.Path]::GetFullPath($Selecao)) $Resumo.IsPresent)[-1]) }
    catch { Write-Log ('ERRO inesperado: {0}' -f $_.Exception.Message) }
    exit $codigo
}

# ---------- Janela principal ----------

try {
    $script:Form = New-Object System.Windows.Forms.Form
    $Form.Text = $TituloApp
    if ($script:VersaoApp) { $Form.Text = '{0} {1}' -f $TituloApp, $script:VersaoApp }
    if ($script:IconeApp) { $Form.Icon = $script:IconeApp }
    $Form.Size = New-Object System.Drawing.Size(1240, 780)
    $Form.MinimumSize = New-Object System.Drawing.Size(980, 600)
    $Form.StartPosition = 'CenterScreen'
    $Form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

    # Cabeçalho
    $topo = New-Object System.Windows.Forms.Panel
    $topo.Dock = 'Top'
    $topo.Height = 66
    $topo.BackColor = $CorTitulo
    $lblTitulo = New-Object System.Windows.Forms.Label
    $lblTitulo.Text = $TituloApp
    $lblTitulo.Font = New-Object System.Drawing.Font('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
    $lblTitulo.ForeColor = [System.Drawing.Color]::White
    $lblTitulo.Location = New-Object System.Drawing.Point(16, 8)
    $lblTitulo.AutoSize = $true
    $lblSub = New-Object System.Windows.Forms.Label
    $lblSub.Text = 'Comece pela Visão geral. Depois marque o que deseja remover, desativar ou limpar e clique em "Aplicar selecionados". Recomendados já vêm marcados; o que já foi feito aparece como "Já otimizado".'
    $lblSub.ForeColor = [System.Drawing.Color]::FromArgb(200, 210, 225)
    $lblSub.Location = New-Object System.Drawing.Point(18, 40)
    $lblSub.AutoSize = $true
    $topo.Controls.Add($lblTitulo)
    $topo.Controls.Add($lblSub)

    # Busca em todas as abas
    $barraBusca = New-Object System.Windows.Forms.FlowLayoutPanel
    $barraBusca.Dock = 'Top'
    $barraBusca.Height = 34
    $barraBusca.WrapContents = $false
    $barraBusca.Padding = New-Object System.Windows.Forms.Padding(10, 5, 10, 0)
    $lblBuscar = New-Object System.Windows.Forms.Label
    $lblBuscar.Text = 'Buscar:'
    $lblBuscar.AutoSize = $true
    $lblBuscar.Margin = New-Object System.Windows.Forms.Padding(0, 5, 4, 0)
    $script:TxtBusca = New-Object System.Windows.Forms.TextBox
    $TxtBusca.Width = 260
    $TxtBusca.Add_TextChanged({ Aplicar-Filtro })
    $TxtBusca.Add_KeyDown({
        param($s, $e)
        if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) { $s.Text = ''; $e.SuppressKeyPress = $true }
    })
    $script:LblBusca = New-Object System.Windows.Forms.Label
    $LblBusca.AutoSize = $true
    $LblBusca.ForeColor = $CorSuave
    $LblBusca.Margin = New-Object System.Windows.Forms.Padding(10, 5, 0, 0)
    $LblBusca.Text = 'Procura pelo nome e pela descrição em todas as abas.'
    $barraBusca.Controls.Add($lblBuscar)
    $barraBusca.Controls.Add($TxtBusca)
    $barraBusca.Controls.Add($LblBusca)

    # Abas
    $script:Tabs = New-Object System.Windows.Forms.TabControl
    $Tabs.Dock = 'Fill'
    $Tabs.Padding = New-Object System.Drawing.Point(10, 5)

    # Aba Visão geral (relatório + botões de manutenção)
    $script:AbaVisao = New-Object System.Windows.Forms.TabPage
    $AbaVisao.Text = 'Visão geral'
    $AbaVisao.Padding = New-Object System.Windows.Forms.Padding(8)
    $script:RtVisao = New-Object System.Windows.Forms.RichTextBox
    $RtVisao.Dock = 'Fill'
    $RtVisao.ReadOnly = $true
    $RtVisao.BackColor = [System.Drawing.Color]::White
    $RtVisao.BorderStyle = 'None'
    $RtVisao.DetectUrls = $false
    $barraVisao = New-Object System.Windows.Forms.FlowLayoutPanel
    $barraVisao.Dock = 'Bottom'
    $barraVisao.Height = 44
    $barraVisao.Padding = New-Object System.Windows.Forms.Padding(0, 6, 0, 0)
    $barraVisao.Controls.Add((Novo-Botao 'Copiar relatório' { Copiar-Relatorio }))
    $barraVisao.Controls.Add((Novo-Botao 'Reparar Windows (DISM + SFC)' { Reparar-Windows }))
    $script:BtnPath = Novo-Botao 'Corrigir PATH do sistema' { Corrigir-PathUI }
    $barraVisao.Controls.Add($BtnPath)
    $barraVisao.Controls.Add((Novo-Botao 'Procurar atualizações pendentes' { Verificar-Atualizacoes }))
    $barraVisao.Controls.Add((Novo-Botao 'Abrir Segurança do Windows' { Start-Process 'windowsdefender:' }))
    $AbaVisao.Controls.Add($RtVisao)
    $AbaVisao.Controls.Add($barraVisao)
    $RtVisao.BringToFront()
    $Tabs.TabPages.Add($AbaVisao)

    Nova-Aba 'Apps' 'Apps pré-instalados' 'Apps da Microsoft Store que vêm com o Windows ou com o computador. Apps essenciais (Loja, codecs, Segurança do Windows) não aparecem aqui. Um app removido volta se for instalado de novo pela Microsoft Store.'
    Nova-Aba 'Programas' 'Programas instalados' 'Programas tradicionais. Marcar um item abre o desinstalador dele, onde você confirma. "Remover da lista" aparece para programas já apagados cujo desinstalador não existe mais. Itens "Cuidado" são drivers e bibliotecas.'
    Nova-Aba 'Inicializacao' 'Inicialização' 'Programas que abrem sozinhos quando o Windows liga. Desativar deixa o computador iniciar mais rápido. O programa continua instalado e pode ser reativado aqui. "Remover entrada" aparece quando o programa não existe mais.'
    Nova-Aba 'Servicos' 'Serviços' 'Serviços do Windows que ficam rodando em segundo plano. Se você usa o recurso descrito, deixe ativado. A ação "Reativar" volta o serviço ao padrão do Windows.'
    Nova-Aba 'Tarefas' 'Tarefas agendadas' 'Tarefas que o Windows e outros programas executam sozinhos (telemetria, atualizadores). Podem ser reativadas aqui mesmo.'
    Nova-Aba 'Ajustes' 'Privacidade e ajustes' 'Privacidade, propagandas, IA, desempenho (plano de energia, efeitos visuais) e limpeza automática. Itens já otimizados mostram a ação "Reverter", que volta ao padrão do Windows.'
    Nova-Aba 'Limpeza' 'Limpeza de disco' 'Arquivos que podem ser apagados para liberar espaço, compactação do Windows e otimização do disco. Os tamanhos são estimativas.'
    Nova-Aba 'Arquivos' 'Arquivos grandes' 'Os 50 maiores arquivos (acima de 100 MB) nas pastas dos usuários: Área de Trabalho, Documentos, Downloads, Vídeos, Imagens, Músicas e OneDrive. Nada vem marcado. Por padrão vão para a Lixeira (dá para recuperar); com "Excluir definitivamente os marcados", só os arquivos marcados são apagados de vez. Dois cliques numa linha abrem a pasta.'

    # Arquivos grandes: o usuário escolhe entre Lixeira e exclusão definitiva
    $script:ChkDefinitivo = New-Object System.Windows.Forms.CheckBox
    $ChkDefinitivo.Text = 'Excluir definitivamente os marcados (sem passar pela Lixeira; não dá para recuperar)'
    $ChkDefinitivo.AutoSize = $true
    $ChkDefinitivo.ForeColor = $CorRuim
    $ChkDefinitivo.Margin = New-Object System.Windows.Forms.Padding(16, 7, 0, 0)
    $ChkDefinitivo.Add_CheckedChanged({
        if ($this.Checked) {
            $r = Msg ("Os arquivos MARCADOS (agora e os que você marcar depois) serão APAGADOS DE VEZ, sem passar pela Lixeira, e não poderão ser recuperados. Os desmarcados continuam como ""Mover p/ Lixeira"".`r`n`r`nUsar a exclusão definitiva?") 'YesNo' 'Warning' 2
            if ($r -ne [System.Windows.Forms.DialogResult]::Yes) { $this.Checked = $false; return }
        }
        Atualizar-Contagem
    })
    $script:Barras['Arquivos'].Controls.Add($ChkDefinitivo)
    $script:Barras['Arquivos'].Controls.SetChildIndex($ChkDefinitivo, 3)
    [void]$script:Controlaveis.Add($ChkDefinitivo)

    $script:AbaLog = New-Object System.Windows.Forms.TabPage
    $AbaLog.Text = 'Registro'
    $script:TxtLog = New-Object System.Windows.Forms.TextBox
    $TxtLog.Multiline = $true
    $TxtLog.ReadOnly = $true
    $TxtLog.ScrollBars = 'Vertical'
    $TxtLog.Dock = 'Fill'
    $TxtLog.Font = New-Object System.Drawing.Font('Consolas', 9)
    $TxtLog.BackColor = [System.Drawing.Color]::White
    $TxtLog.Text = 'Nada foi aplicado ainda. Ao clicar em "Aplicar selecionados", cada passo aparece aqui (e também no arquivo otimizador-*.log, na pasta do programa).'
    $AbaLog.Controls.Add($TxtLog)
    $Tabs.TabPages.Add($AbaLog)
    $Tabs.Add_SelectedIndexChanged({
        if ($script:Tabs.SelectedTab -eq $script:AbaLog -and $script:LinhasLog.Count -gt 0) {
            $script:TxtLog.SelectionStart = $script:TxtLog.TextLength
            $script:TxtLog.ScrollToCaret()
        }
    })

    # Painel de progresso (aparece durante a análise e ao aplicar)
    $script:PainelProg = New-Object System.Windows.Forms.Panel
    $PainelProg.Dock = 'Bottom'
    $PainelProg.Height = 100
    $PainelProg.Padding = New-Object System.Windows.Forms.Padding(10, 6, 10, 4)
    $PainelProg.BackColor = [System.Drawing.Color]::FromArgb(245, 248, 252)
    $PainelProg.Visible = $false
    $tl = New-Object System.Windows.Forms.TableLayoutPanel
    $tl.Dock = 'Fill'
    $tl.ColumnCount = 3
    $tl.RowCount = 3
    # Barras com 40% da largura e textos com 60%: em telas menores o texto
    # do item quebra em duas linhas em vez de ser cortado com "..."
    [void]$tl.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 40)))
    [void]$tl.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 60)))
    [void]$tl.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Absolute', 120)))
    [void]$tl.RowStyles.Add((New-Object System.Windows.Forms.RowStyle('Absolute', 24)))
    [void]$tl.RowStyles.Add((New-Object System.Windows.Forms.RowStyle('Absolute', 24)))
    [void]$tl.RowStyles.Add((New-Object System.Windows.Forms.RowStyle('Absolute', 38)))
    $script:LblProg = New-Object System.Windows.Forms.Label
    $LblProg.Dock = 'Fill'
    $LblProg.AutoEllipsis = $true
    $LblProg.TextAlign = 'MiddleLeft'
    $LblProg.Font = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
    $script:BarraGeral = New-Object System.Windows.Forms.ProgressBar
    $BarraGeral.Dock = 'Fill'
    $BarraGeral.Margin = New-Object System.Windows.Forms.Padding(3, 5, 8, 5)
    $script:LblTempoGeral = New-Object System.Windows.Forms.Label
    $LblTempoGeral.Dock = 'Fill'
    $LblTempoGeral.TextAlign = 'MiddleLeft'
    $script:BarraItem = New-Object System.Windows.Forms.ProgressBar
    $BarraItem.Dock = 'Fill'
    $BarraItem.Margin = New-Object System.Windows.Forms.Padding(3, 5, 8, 19)
    $BarraItem.MarqueeAnimationSpeed = 30
    $script:LblTempoItem = New-Object System.Windows.Forms.Label
    $LblTempoItem.Dock = 'Fill'
    $LblTempoItem.AutoEllipsis = $true
    $LblTempoItem.TextAlign = 'TopLeft'
    $LblTempoItem.Padding = New-Object System.Windows.Forms.Padding(0, 4, 0, 0)
    $script:BtnCancelar = New-Object System.Windows.Forms.Button
    $BtnCancelar.Text = 'Cancelar'
    $BtnCancelar.Dock = 'Fill'
    $BtnCancelar.Margin = New-Object System.Windows.Forms.Padding(4, 12, 0, 12)
    $BtnCancelar.Add_Click({ Cancelar-Trabalho })
    $tl.Controls.Add($LblProg, 0, 0)
    $tl.SetColumnSpan($LblProg, 2)
    $tl.Controls.Add($BarraGeral, 0, 1)
    $tl.Controls.Add($LblTempoGeral, 1, 1)
    $tl.Controls.Add($BarraItem, 0, 2)
    $tl.Controls.Add($LblTempoItem, 1, 2)
    $tl.Controls.Add($BtnCancelar, 2, 0)
    $tl.SetRowSpan($BtnCancelar, 3)
    $PainelProg.Controls.Add($tl)

    # Relógio que acompanha a execução em segundo plano
    $script:Relogio = New-Object System.Windows.Forms.Timer
    $Relogio.Interval = 400
    $Relogio.Add_Tick({
        try { Atualizar-Progresso }
        catch { $script:Relogio.Stop(); Write-Log ('ERRO ao acompanhar a execução: {0}' -f $_.Exception.Message) }
    })

    # Rodapé: perfil + ponto de restauração (esquerda), botões (direita)
    $rodape = New-Object System.Windows.Forms.Panel
    $rodape.Dock = 'Bottom'
    $rodape.Height = 50
    $rodape.Padding = New-Object System.Windows.Forms.Padding(8, 6, 8, 6)

    $esquerda = New-Object System.Windows.Forms.FlowLayoutPanel
    $esquerda.Dock = 'Fill'
    $esquerda.WrapContents = $false
    $lblPerfil = New-Object System.Windows.Forms.Label
    $lblPerfil.Text = 'Perfil:'
    $lblPerfil.AutoSize = $true
    $lblPerfil.Margin = New-Object System.Windows.Forms.Padding(0, 9, 4, 0)
    $script:CmbPerfil = New-Object System.Windows.Forms.ComboBox
    $CmbPerfil.DropDownStyle = 'DropDownList'
    $CmbPerfil.Width = 210
    $CmbPerfil.Margin = New-Object System.Windows.Forms.Padding(0, 5, 16, 0)
    foreach ($p in $PerfisMarcacao) { [void]$CmbPerfil.Items.Add($p[1]) }
    $CmbPerfil.SelectedIndex = 0
    $CmbPerfil.Add_SelectedIndexChanged({ Aplicar-Perfil })
    [void]$script:Controlaveis.Add($CmbPerfil)
    $script:ChkPonto = New-Object System.Windows.Forms.CheckBox
    $ChkPonto.Text = 'Criar ponto de restauração antes'
    $ChkPonto.Checked = $true
    $ChkPonto.AutoSize = $true
    $ChkPonto.Margin = New-Object System.Windows.Forms.Padding(0, 8, 0, 0)
    $lnkPastas = New-Object System.Windows.Forms.LinkLabel
    $lnkPastas.Text = 'Pastas de backup e log...'
    $lnkPastas.AutoSize = $true
    $lnkPastas.Margin = New-Object System.Windows.Forms.Padding(14, 10, 0, 0)
    $lnkPastas.Add_LinkClicked({ Configurar-Pastas })
    [void]$script:Controlaveis.Add($lnkPastas)
    $esquerda.Controls.Add($lblPerfil)
    $esquerda.Controls.Add($CmbPerfil)
    $esquerda.Controls.Add($ChkPonto)
    $esquerda.Controls.Add($lnkPastas)

    $direita = New-Object System.Windows.Forms.FlowLayoutPanel
    $direita.Dock = 'Right'
    $direita.Width = 700
    $direita.FlowDirection = 'RightToLeft'
    $direita.WrapContents = $false
    $script:BtnAplicar = Novo-Botao 'Aplicar selecionados' { Aplicar-Selecionados }
    $BtnAplicar.Font = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
    $BtnAplicar.BackColor = [System.Drawing.Color]::FromArgb(0, 103, 192)
    $BtnAplicar.ForeColor = [System.Drawing.Color]::White
    $BtnAplicar.FlatStyle = 'Flat'
    $BtnAplicar.Height = 34
    $direita.Controls.Add($BtnAplicar)
    $direita.Controls.Add((Novo-Botao 'Analisar novamente' { Analisar-Tudo }))
    $direita.Controls.Add((Novo-Botao 'Salvar seleção' { Salvar-Selecao }))
    $direita.Controls.Add((Novo-Botao 'Carregar seleção' { Carregar-Selecao }))
    $direita.Controls.Add((Novo-Botao 'Seguir pela rede...' { Configurar-Rede }))

    $rodape.Controls.Add($direita)
    $rodape.Controls.Add($esquerda)
    $esquerda.BringToFront()

    # Barra de status
    $barraStatus = New-Object System.Windows.Forms.StatusStrip
    $script:LblStatus = New-Object System.Windows.Forms.ToolStripStatusLabel
    $LblStatus.Spring = $true
    $LblStatus.TextAlign = 'MiddleLeft'
    [void]$barraStatus.Items.Add($LblStatus)

    # A ordem importa para o encaixe: progresso fica logo acima do rodapé
    $Form.Controls.Add($Tabs)
    $Form.Controls.Add($barraBusca)
    $Form.Controls.Add($topo)
    $Form.Controls.Add($PainelProg)
    $Form.Controls.Add($rodape)
    $Form.Controls.Add($barraStatus)
    $Tabs.BringToFront()

    # Não deixa fechar a janela no meio da execução
    $Form.Add_FormClosing({
        param($s, $e)
        if ($script:Trabalho) {
            $e.Cancel = $true
            Msg 'Ainda há itens sendo aplicados. Clique em "Cancelar" e espere o item atual terminar antes de fechar.' 'OK' 'Warning' | Out-Null
        }
    })

    $Form.Add_Shown({
        Fechar-Abertura
        # Garantia: se a janela ainda passar da área útil da tela (barra de
        # tarefas, resolução baixa), maximiza para nada ficar escondido
        $wa = [System.Windows.Forms.Screen]::FromControl($script:Form).WorkingArea
        if ($script:Form.WindowState -eq 'Normal' -and ($script:Form.Bottom -gt $wa.Bottom -or $script:Form.Right -gt $wa.Right -or $script:Form.Top -lt $wa.Top)) {
            $script:Form.WindowState = 'Maximized'
        }
        $script:Form.Activate()
        try { Analisar-Tudo }
        catch { Msg ('Erro ao analisar: {0}' -f $_.Exception.Message) 'OK' 'Error' | Out-Null; Set-Botoes $true }
        if ($Selecao) { Carregar-Selecao ([System.IO.Path]::GetFullPath($Selecao)) }
    })
    # Tamanho conforme a tela: usa a área útil (sem a barra de tarefas) do
    # monitor onde o programa foi aberto. Se 1240x780 não couber, abre maximizada.
    $area = [System.Windows.Forms.Screen]::FromPoint([System.Windows.Forms.Cursor]::Position).WorkingArea
    $Form.MinimumSize = New-Object System.Drawing.Size([Math]::Min(980, $area.Width), [Math]::Min(600, $area.Height))
    if ($area.Width -lt ($Form.Width + 40) -or $area.Height -lt ($Form.Height + 40)) {
        $Form.StartPosition = 'Manual'
        $Form.Location = $area.Location
        $Form.Size = $area.Size
        $Form.WindowState = 'Maximized'
    } else {
        $Form.StartPosition = 'Manual'
        $Form.Location = New-Object System.Drawing.Point(
            ($area.X + [int](($area.Width - $Form.Width) / 2)),
            ($area.Y + [int](($area.Height - $Form.Height) / 2)))
    }

    # Application.Run em vez de ShowDialog: o ShowDialog sem dono adota a janela
    # ativa (a tela de abertura) como dona, e fechar a abertura fechava tudo.
    [System.Windows.Forms.Application]::Run($Form)
} catch {
    Fechar-Abertura
    [Otimizador.Janela]::ShowWindow([Otimizador.Janela]::GetConsoleWindow(), 5) | Out-Null
    $erro = 'Erro inesperado: {0}{1}{2}' -f $_.Exception.Message, [Environment]::NewLine, $_.InvocationInfo.PositionMessage
    [System.Windows.Forms.MessageBox]::Show($erro, $TituloApp, 'OK', 'Error') | Out-Null
}
exit 0
