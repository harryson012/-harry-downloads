# ---------- Tutoriais ----------
$TutMeta = @(
    @{ File = '01-baixar-videos-e-musicas.mp4'; Title = '1. Baixar vídeos e músicas'; Desc = 'Prévia do link, formato, qualidade, fila e aviso quando terminar.'; Dur = '1:50' },
    @{ File = '02-musicas-do-spotify.mp4'; Title = '2. Músicas do Spotify'; Desc = 'Músicas, álbuns e playlists, inclusive as com mais de 100 músicas.'; Dur = '1:11' },
    @{ File = '03-fila-playlists-e-trechos.mp4'; Title = '3. Fila, playlists e trechos'; Desc = 'Vários links de uma vez, escolher vídeos da playlist e baixar só um trecho.'; Dur = '0:55' },
    @{ File = '04-historico.mp4'; Title = '4. Histórico'; Desc = 'Procurar, tocar aqui dentro, abrir e baixar de novo o que você já baixou.'; Dur = '1:05' },
    @{ File = '05-filmes-e-series-livres.mp4'; Title = '5. Filmes e séries livres'; Desc = 'Buscar, baixar o .torrent ou o vídeo, e a legenda em português.'; Dur = '1:13' },
    @{ File = '06-onde-assistir.mp4'; Title = '6. Onde assistir'; Desc = 'Em quais serviços um filme, série ou anime está no Brasil.'; Dur = '0:40' },
    @{ File = '07-configuracoes-e-atualizacoes.mp4'; Title = '7. Configurações e atualizações'; Desc = 'Downloads ao mesmo tempo, cores, relógio, atualizações e backup.'; Dur = '1:36' },
    @{ File = '08-canais-seguidos.mp4'; Title = '8. Canais seguidos'; Desc = 'Siga canais e playlists e receba os vídeos novos sozinho.'; Dur = '1:03' },
    @{ File = '09-enviar-arquivos.mp4'; Title = '9. Enviar arquivos'; Desc = 'Mande arquivos grandes para qualquer pessoa por um link.'; Dur = '1:22' },
    @{ File = '10-ferramentas-de-pdf.mp4'; Title = '10. Ferramentas de PDF'; Desc = 'Juntar, separar, numerar e editar PDFs, PDF em imagens, JPG, PNG e Word em PDF, e senha.'; Dur = '1:51' },
    @{ File = '11-converter-agendar-e-atalhos.mp4'; Title = '11. Converter, agendar e atalhos'; Desc = 'Converter e diminuir vídeos, fila agendada, busca Ctrl+K e botão direito do mouse.'; Dur = '2:05' },
    @{ File = '12-livros-gratis.mp4'; Title = '12. Livros grátis'; Desc = 'Buscar e baixar livros em domínio público, em EPUB, PDF ou texto.'; Dur = '0:59' }
)
function Get-TutDir {
    foreach ($d in @((Join-Path $AppDir 'tutoriais'), (Join-Path $PSScriptRoot 'tutoriais'))) {
        if (Test-Path -LiteralPath (Join-Path $d $TutMeta[0].File)) { return $d }
    }
    return (Join-Path $AppDir 'tutoriais')
}
function Ensure-Tutorials {
    $dir = Get-TutDir
    $falta = @($TutMeta | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path $dir $_.File)) -or
        -not (Test-Path -LiteralPath (Join-Path $dir ([IO.Path]::ChangeExtension($_.File, '.json'))))
    })
    if ($falta.Count -eq 0) { return }
    $dirs = @((Split-Path (Get-DefaultOut) -Parent), [Environment]::GetFolderPath('Desktop')) | Select-Object -Unique
    $zips = @(foreach ($d in $dirs) { Get-ChildItem -LiteralPath $d -File -Filter 'HarryDownloads*.zip' -ErrorAction SilentlyContinue }) | Sort-Object LastWriteTime -Descending
    foreach ($z in $zips) { if ((Extract-Tutorials $z.FullName) -gt 0) { break } }
}
function Load-Tutorials {
    $dir = Get-TutDir
    $items = @(foreach ($t in $TutMeta) {
        $p = Join-Path $dir $t.File
        $pn = [IO.Path]::ChangeExtension($p, '.narrado.mp4')
        if (Test-Path -LiteralPath $p) {
            $usar = $p; $dur = $t.Dur
            if ((Test-Path -LiteralPath $pn) -and (Get-Item -LiteralPath $pn).LastWriteTime -gt (Get-Item -LiteralPath $p).LastWriteTime) { $usar = $pn; $dur = "$($t.Dur)   •   com narração" }
            [pscustomobject]@{ Title = $t.Title; Desc = $t.Desc; Dur = $dur; Path = $usar; Orig = $p }
        }
    })
    $ui.TutList.ItemsSource = $items
    if ($items.Count -eq 0) {
        $ui.TutHint.Text = 'Os vídeos tutoriais não foram encontrados. Baixe o HarryDownloads.zip mais recente para a pasta Downloads e abra o programa de novo.'
    }
}
function Need-Narration {
    $dir = Get-TutDir
    foreach ($t in $TutMeta) {
        $p = Join-Path $dir $t.File
        $pn = [IO.Path]::ChangeExtension($p, '.narrado.mp4')
        $js = [IO.Path]::ChangeExtension($p, '.json')
        if ((Test-Path -LiteralPath $p) -and (Test-Path -LiteralPath $js)) {
            if (-not (Test-Path -LiteralPath $pn)) { return $true }
            if ((Get-Item -LiteralPath $pn).LastWriteTime -le (Get-Item -LiteralPath $p).LastWriteTime) { return $true }
        }
    }
    return $false
}
function Start-Narration([bool]$force) {
    if ($script:narrRunning) { return }
    if ($force) {
        try { $ui.Player.Stop(); $ui.Player.Close(); $ui.Player.Source = $null } catch {}
        $script:playing = $false
        Set-Btn $ui.TutPlayBtn 0xE768 'Assistir'
        $ui.TutHint.Visibility = 'Visible'
        $ui.TutHint.Text = 'Gravando a narração...'
    }
    $script:narrRunning = $true
    $ui.TutNarrBtn.IsEnabled = $false
    $ui.TutNarrInfo.Text = 'Preparando a narração dos tutoriais (só na primeira vez, leva alguns minutos)...'
    Start-Bg $JobNarrate @{ Files = @($TutMeta | ForEach-Object { $_.File }); Dir = (Get-TutDir); Force = $force }
}
function Format-Time([double]$sec) {
    $ts = [TimeSpan]::FromSeconds([Math]::Max(0, $sec))
    return ('{0}:{1:00}' -f [int][Math]::Floor($ts.TotalMinutes), $ts.Seconds)
}

function Save-Config {
    New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
    $enc = ''
    if ($script:Os.Pass) { $enc = ConvertTo-SecureString $script:Os.Pass -AsPlainText -Force | ConvertFrom-SecureString }
    @{ Out = $script:Out; OsApiKey = $script:Os.ApiKey; OsUser = $script:Os.User; OsPass = $enc; Tmdb = $script:Tmdb
       Theme = $script:Cfg.Theme; Notify = $script:Cfg.Notify; ClipWatch = $script:Cfg.ClipWatch; GhRepo = $script:Cfg.GhRepo; AutoUpd = $script:Cfg.AutoUpd
       ToolsUpd = $script:Cfg.ToolsUpd; DenoUpd = $script:Cfg.DenoUpd; LastSeen = $script:Cfg.LastSeen
       Parallel = $script:Cfg.Parallel; Organize = $script:Cfg.Organize; DupCheck = $script:Cfg.DupCheck; Accent = $script:Cfg.Accent
       TrayClose = $script:Cfg.TrayClose; Autostart = $script:Cfg.Autostart; TrayTip = $script:Cfg.TrayTip; CanvaTip = $script:Cfg.CanvaTip; Owner = $script:Cfg.Owner; Wizard = $script:Cfg.Wizard; CtxMenu = $script:Cfg.CtxMenu; SchedAt = $script:Cfg.SchedAt } | ConvertTo-Json | Set-Content -LiteralPath $ConfigPath -Encoding UTF8
}
function Update-FolderUi {
    $ui.FolderText.Text = $script:Out
    $ui.SetFolderText.Text = $script:Out
}
function Show-Msg([string]$text, [string]$icon = 'Information', [string]$buttons = 'OK') {
    if ($SelfTest) { try { $script:selfLog.Add("MENSAGEM: $($text -replace '\s+', ' ')") } catch {}; return 'OK' }
    return [System.Windows.MessageBox]::Show($win, $text, $AppName, $buttons, $icon)
}
$LogDir = Join-Path $AppDir 'logs'
$LogFile = Join-Path $LogDir 'harry.log'
$script:logCount = 0
function Write-LogFile([string]$t) {
    try {
        if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Force -Path $LogDir | Out-Null }
        $script:logCount++
        if (($script:logCount % 200) -eq 1 -and (Test-Path -LiteralPath $LogFile) -and (Get-Item -LiteralPath $LogFile).Length -gt 2MB) {
            Move-Item -LiteralPath $LogFile -Destination "$LogFile.old" -Force
        }
        [IO.File]::AppendAllText($LogFile, ('[{0:dd/MM HH:mm:ss}] {1}' -f (Get-Date), $t) + "`r`n", [Text.Encoding]::UTF8)
    } catch {}
}
function Add-Log([string]$t) {
    $ui.LogBox.AppendText($t + "`r`n")
    if ($ui.LogBox.Text.Length -gt 300000) { $ui.LogBox.Text = $ui.LogBox.Text.Substring($ui.LogBox.Text.Length - 200000) }
    $ui.LogBox.ScrollToEnd()
    Write-LogFile $t
}
function Update-DetButtons {
    $d = $script:det
    $free = -not $script:busy
    $ui.DetTorrentBtn.IsEnabled = $free -and $d -and $d.Torrent
    $ui.DetSubsBtn.IsEnabled    = $free -and $d
    $ui.DetSiteBtn.Content      = if ($d -and $d.Src -eq 'yt') { 'Ver no YouTube' } else { 'Ver no archive.org' }
    $ui.DetSubsBtn.Content      = if ($d -and @($d.Subs).Count -eq 0) { 'Buscar legenda em português' } else { 'Baixar legendas' }
    $ui.DetVideoBtn.IsEnabled   = $free -and $d -and $d.Video
    $ui.DetSiteBtn.IsEnabled    = [bool]$d
}
function Is-Downloading { return ($script:dlRunning -or $script:running.Count -gt 0) }
function Set-Busy([bool]$b) {
    $script:busy = $b -or (Is-Downloading)
    $b = $script:busy
    if ((Is-Downloading) -or $script:schedAt) { Set-Btn $ui.DownloadBtn 0xE710 'Adicionar à fila' } else { Set-Btn $ui.DownloadBtn 0xE896 'Baixar agora' }
    $ui.UpdateToolsBtn.IsEnabled = -not $b
    $ui.CancelBtn.IsEnabled = $b
    Update-DetButtons
}

$script:running = @{}
function Start-Bg([string]$body, [hashtable]$vars, [string]$kind = 'bg', [int]$jid = 0) {
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'STA'
    $rs.Open()
    $rs.SessionStateProxy.SetVariable('sync', $sync)
    $rs.SessionStateProxy.SetVariable('Tools', $Tools)
    $rs.SessionStateProxy.SetVariable('AppDir', $AppDir)
    if ($vars) { foreach ($k in $vars.Keys) { $rs.SessionStateProxy.SetVariable($k, $vars[$k]) } }
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($Common + "`n" + $body)
    $h = $ps.BeginInvoke()
    [void]$script:jobs.Add(@{ PS = $ps; H = $h; RS = $rs; Kind = $kind; Jid = $jid })
}

$script:dlRunning = $false
function Start-Download([string]$body, [hashtable]$vars) {
    if ($script:running.Count -gt 0) { [void](Show-Msg 'Espere a fila de downloads terminar (ou cancele) antes de baixar daqui.' 'Warning'); return }
    $script:dlRunning = $true
    $sync.Cancel = $false
    Set-Busy $true
    $ui.Progress.IsIndeterminate = $true
    $ui.StatusText.Text = 'Iniciando...'
    Start-Bg $body $vars 'dl'
}

# ---------- Tema (claro/escuro) ----------
$script:AccHex = '#6C4DF6'
# Cores de destaque: Acc, Hover, Text (menu) e, para claro/escuro: fundo do botão secundário, texto dele, item selecionado
$Accents = [ordered]@{
    roxo     = @{ Acc = '#6C4DF6'; Hover = '#B9A9FB'; Text = '#A08BFF'; Light = @('#ECE9FE', '#4B33C9', '#F3F0FF'); Dark = @('#2D2650', '#CFC4FF', '#2A2346') }
    azul     = @{ Acc = '#2563EB'; Hover = '#93B4F8'; Text = '#7FA8FF'; Light = @('#E3EDFE', '#1D4ED8', '#EFF5FF'); Dark = @('#1E2A4A', '#BFD3FF', '#1A2440') }
    verde    = @{ Acc = '#16A34A'; Hover = '#86D9A5'; Text = '#6EE7A0'; Light = @('#DDF5E6', '#15803D', '#EEFAF2'); Dark = @('#183A2A', '#B4F0CB', '#15301F') }
    vermelho = @{ Acc = '#DC2626'; Hover = '#F2A0A0'; Text = '#FF8A8A'; Light = @('#FDE4E4', '#B91C1C', '#FEF2F2'); Dark = @('#4A1D22', '#FFC4C4', '#3A181C') }
    laranja  = @{ Acc = '#EA580C'; Hover = '#F7B48C'; Text = '#FFA570'; Light = @('#FDEBDD', '#C2410C', '#FFF6EE'); Dark = @('#4A2A18', '#FFD0B0', '#3A2216') }
    rosa     = @{ Acc = '#DB2777'; Hover = '#F0A1C6'; Text = '#FF8CC0'; Light = @('#FCE4F0', '#BE185D', '#FDF2F8'); Dark = @('#4A1C33', '#FFC2DE', '#3A1729') }
}
$Palettes = @{
    light = @{ BgBrush = '#F4F5FA'; CardBrush = '#FFFFFF'; InkBrush = '#1B1730'; SubBrush = '#6B6880'; LineBrush = '#E8E7F0'; InBrBrush = '#D9D7E6'
               OptBrBrush = '#E3E1EE'; SecBgBrush = '#ECE9FE'; SecFgBrush = '#4B33C9'; SelBrush = '#F3F0FF'; TrackBrush = '#ECEAF5'; ScrollBrush = '#C9C6D6'; ScrollHoverBrush = '#A9A5BC' }
    dark  = @{ BgBrush = '#14121C'; CardBrush = '#1F1B2C'; InkBrush = '#ECEAF6'; SubBrush = '#A9A4C0'; LineBrush = '#2F2A42'; InBrBrush = '#3B3552'
               OptBrBrush = '#3B3552'; SecBgBrush = '#2D2650'; SecFgBrush = '#CFC4FF'; SelBrush = '#2A2346'; TrackBrush = '#2F2A42'; ScrollBrush = '#4A4462'; ScrollHoverBrush = '#6A6388' }
}
$script:isDark = $false
function Set-TitleBarDark([bool]$dark) {
    try {
        $h = (New-Object System.Windows.Interop.WindowInteropHelper $win).Handle
        if ($h -eq [IntPtr]::Zero) { return }
        $v = [int]$dark
        if ([HarryNative.Win]::DwmSetWindowAttribute($h, 20, [ref]$v, 4) -ne 0) { [void][HarryNative.Win]::DwmSetWindowAttribute($h, 19, [ref]$v, 4) }
    } catch {}
}
function Apply-Theme {
    $dark = $false
    if ($script:Cfg.Theme -eq 'dark') { $dark = $true }
    elseif ($script:Cfg.Theme -ne 'light') {
        try { $dark = ((Get-ItemPropertyValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' -ErrorAction Stop) -eq 0) } catch {}
    }
    $pal = @{}
    $base = if ($dark) { $Palettes.dark } else { $Palettes.light }
    foreach ($k in $base.Keys) { $pal[$k] = $base[$k] }
    $a = $Accents["$($script:Cfg.Accent)"]
    if (-not $a) { $a = $Accents['roxo'] }
    $pal.AccBrush = $a.Acc; $pal.AccHoverBrush = $a.Hover; $pal.AccTextBrush = $a.Text
    $v = if ($dark) { $a.Dark } else { $a.Light }
    $pal.SecBgBrush = $v[0]; $pal.SecFgBrush = $v[1]; $pal.SelBrush = $v[2]
    $script:AccHex = $a.Acc
    foreach ($k in @($pal.Keys)) {
        try {
            $col = [System.Windows.Media.Color]([System.Windows.Media.ColorConverter]::ConvertFromString([string]$pal[$k]))
            $br = [System.Windows.Media.SolidColorBrush]::new($col)
            $br.Freeze()
            # Remove/Add (em vez de [chave] = valor) para o WPF receber o pincel "puro", sem o invólucro do PowerShell
            if ($win.Resources.Contains($k)) { $win.Resources.Remove($k) }
            $win.Resources.Add($k, $br.psobject.BaseObject)
        } catch { Write-LogFile "Tema: não consegui aplicar $k ($($_.Exception.Message))" }
    }
    $script:isDark = $dark
    Set-TitleBarDark $dark
}

# ---------- Avisos do Windows ----------
$script:trayIcon = $null
function Show-Toast([string]$title, [string]$text) {
    if (-not $script:Cfg.Notify) { return }
    try {
        Ensure-Tray
        $script:trayOffer = $null
        if ($text.Length -gt 200) { $text = $text.Substring(0, 200) + '...' }
        $script:trayIcon.ShowBalloonTip(6000, $title, $text, [System.Windows.Forms.ToolTipIcon]::Info)
    } catch {}
}

