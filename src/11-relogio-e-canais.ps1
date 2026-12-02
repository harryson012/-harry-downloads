# ---------- Sair de verdade ----------
$script:quitting = $false
function Quit-App {
    $script:quitting = $true
    try { $win.Close() } catch {}
}

# ---------- Ícone perto do relógio ----------
function Signal-Opened {
    # Avisa o "Harry Downloads.exe" para fechar a telinha "Abrindo..."
    try { $ev = [System.Threading.EventWaitHandle]::OpenExisting('HarryDownloads.Aberto'); [void]$ev.Set(); $ev.Dispose() } catch {}
}
function Show-Main {
    Signal-Opened
    try {
        if (-not $win.IsVisible) { $win.Show() }
        if ($win.WindowState -eq 'Minimized') { $win.WindowState = 'Normal' }
        [void]$win.Activate()
    } catch {}
}
function Ensure-Tray {
    if ($script:trayIcon) { $script:trayIcon.Visible = $true; return }
    $script:trayIcon = New-Object System.Windows.Forms.NotifyIcon
    $icoFile = @($IconPath, (Join-Path $AppDir 'HarryDownloads.ico')) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($icoFile) { $script:trayIcon.Icon = New-Object System.Drawing.Icon (New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($icoFile))) }
    else { $script:trayIcon.Icon = [System.Drawing.SystemIcons]::Information }
    $script:trayIcon.Text = 'Harry Downloads'
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    [void]$menu.Items.Add('Abrir o Harry Downloads', $null, { Show-Main })
    [void]$menu.Items.Add('Baixar o link copiado (vídeo)', $null, { Tray-Download 'video' })
    [void]$menu.Items.Add('Baixar o link copiado (MP3)', $null, { Tray-Download 'mp3' })
    [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
    [void]$menu.Items.Add('Sair', $null, { Quit-App })
    $script:trayIcon.ContextMenuStrip = $menu
    $script:trayIcon.Add_BalloonTipClicked({
        if ($script:trayOffer -and ((Get-Date) - $script:trayOffer.At).TotalSeconds -lt 60) { $o = $script:trayOffer; $script:trayOffer = $null; Quick-Download $o.Url $null }
        else { Show-Main }
    })
    $script:trayIcon.Add_MouseClick({ param($s, $e) if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { Show-Main } })
    $script:trayIcon.Visible = $true
}
function Get-UiFormat {
    $mode = if ($ui.OptVideo.IsChecked) { 'video' } elseif ($ui.OptMp3.IsChecked) { 'mp3' } else { 'm4a' }
    $q = @('', '1080', '720', '480', '360')[[Math]::Max(0, $ui.QualityBox.SelectedIndex)]
    $br = @('320', '192', '128')[[Math]::Max(0, $ui.BitrateBox.SelectedIndex)]
    return @{ Mode = $mode; Q = $q; Br = $br }
}
function Quick-Download([string]$url, [string]$mode) {
    if (-not $url) { return }
    $f = Get-UiFormat
    if (-not $mode) { $mode = $f.Mode }
    $site = Get-Site $url
    if ($site -eq 'Spotify' -or ($site -eq 'SoundCloud' -and $mode -eq 'video')) { $mode = 'mp3' }
    if (In-Queue $url $mode) { Show-Toast 'Harry Downloads' 'Esse link já está na fila.'; return }
    if (-not $script:toolsReady) { Show-Toast 'Harry Downloads' 'As ferramentas ainda estão sendo preparadas. O download começa logo em seguida.' }
    Add-QueueItem (New-QItem $url $mode $f.Q $f.Br $false $false $null $null $null $url)
    $tipo = if ($mode -eq 'video') { 'vídeo' } else { $mode.ToUpper() }
    $script:trayOffer = $null
    if ($script:trayIcon -and -not $win.IsVisible) { try { $script:trayIcon.ShowBalloonTip(4000, 'Download na fila', "Baixando como $tipo. Clique no ícone para acompanhar.", [System.Windows.Forms.ToolTipIcon]::Info) } catch {} }
}
function Tray-Download([string]$mode) {
    $t = ''
    try { $t = "$([Windows.Clipboard]::GetText())".Trim() } catch {}
    if ($t -notmatch '^https?://\S+$') { Show-Main; [void](Show-Msg 'Copie primeiro o link do vídeo ou da música (Ctrl+C) e tente de novo.'); return }
    $script:trayClip = $t
    Quick-Download $t $mode
}
function Hide-ToTray {
    Ensure-Tray
    try { $script:trayClip = "$([Windows.Clipboard]::GetText())".Trim() } catch { $script:trayClip = '' }
    $win.Hide()
    # Sempre avisa que o programa continua aberto, minimizado ao lado do relógio
    $script:trayOffer = $null
    $txt = 'Ele continua aberto, minimizado aqui ao lado do relógio.'
    $n = $script:running.Count + @($script:queue | Where-Object { $_.State -eq 'pending' }).Count
    if ($n -gt 0) { $txt += " Os downloads continuam ($n na fila)." }
    if ($script:sending) { $txt += ' O envio de arquivos continua.' }
    $txt += "`nClique no ícone para abrir. Para sair de vez: botão direito no ícone > Sair."
    try { $script:trayIcon.ShowBalloonTip(6000, 'O Harry Downloads ainda está aberto', $txt, [System.Windows.Forms.ToolTipIcon]::Info) } catch {}
}
$script:trayClip = ''
$script:trayOffer = $null
$trayTimer = New-Object System.Windows.Threading.DispatcherTimer
$trayTimer.Interval = [TimeSpan]::FromMilliseconds(1500)
$trayTimer.Add_Tick({
    if ($win.IsVisible -or -not $script:Cfg.ClipWatch -or -not $script:trayIcon) { return }
    $t = ''
    try { $t = "$([Windows.Clipboard]::GetText())".Trim() } catch { return }
    if (-not $t -or $t -eq $script:trayClip) { return }
    $script:trayClip = $t
    if ($t -notmatch '^https?://\S+$') { return }
    $site = Get-Site $t
    if ($site -eq 'Outro') { return }
    $f = Get-UiFormat
    $tipo = if ($site -eq 'Spotify' -or ($site -eq 'SoundCloud' -and $f.Mode -eq 'video')) { 'MP3' } elseif ($f.Mode -eq 'video') { 'vídeo' } else { $f.Mode.ToUpper() }
    $script:trayOffer = @{ Url = $t; At = Get-Date }
    try { $script:trayIcon.ShowBalloonTip(10000, "Link do $site copiado", "Clique aqui para baixar como $tipo.", [System.Windows.Forms.ToolTipIcon]::Info) } catch {}
})
$trayTimer.Start()

# ---------- Abrir junto com o Windows ----------
function Set-Autostart([bool]$on) {
    $lnk = Join-Path ([Environment]::GetFolderPath('Startup')) "$AppName.lnk"
    if (-not $on) { Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue; return }
    $exe = Join-Path $AppDir 'Harry Downloads.exe'
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($lnk)
    if (Test-Path -LiteralPath $exe) {
        $sc.TargetPath = $exe
        $sc.Arguments = '-Tray'
        $sc.IconLocation = "$exe,0"
    } else {
        $sc.TargetPath = Join-Path $env:SystemRoot 'System32\conhost.exe'
        $sc.Arguments = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File `"$(Join-Path $AppDir 'HarryDownloads.ps1')`" -Tray"
    }
    $sc.WorkingDirectory = $AppDir
    $sc.Description = $AppName
    $sc.Save()
}

# ---------- Canais seguidos ----------
$ChanPath = Join-Path $AppDir 'canais.json'
$ChanDir = Join-Path $AppDir 'canais'
$script:chans = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$script:chanBusy = $false
function Load-Channels {
    $script:chans.Clear()
    try {
        if (Test-Path -LiteralPath $ChanPath) {
            $arr = [IO.File]::ReadAllText($ChanPath, [Text.Encoding]::UTF8) | ConvertFrom-Json
            foreach ($c in @($arr)) { if ($c -and $c.Url) { $script:chans.Add($c) } }
        }
    } catch {}
    $ui.ChanList.ItemsSource = $script:chans
}
function Save-Channels {
    try {
        New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
        $json = ConvertTo-Json -InputObject @($script:chans) -Depth 4
        [IO.File]::WriteAllText($ChanPath, $json, [Text.Encoding]::UTF8)
    } catch {}
    try { $ui.ChanList.Items.Refresh() } catch {}
}
function Normalize-ChannelUrl([string]$u) {
    $u = $u.Trim()
    if ($u -match '^https?://(www\.|m\.)?youtube\.com/(@[^/?#]+|channel/[^/?#]+|c/[^/?#]+|user/[^/?#]+)/?$') { $u = $u.TrimEnd('/') + '/videos' }
    return $u
}
function Get-ChannelFolder($c) {
    $tipo = if ($c.Mode -eq 'mp3') { 'Músicas' } else { 'Vídeos' }
    $base = if ($script:Cfg.Organize) { Join-Path (Join-Path $script:Out $tipo) 'Canais' } else { Join-Path $script:Out 'Canais' }
    return (Join-Path $base (Clean "$($c.Nome)"))
}
function Count-ChannelDownload([string]$archive) {
    foreach ($c in $script:chans) {
        if ((Join-Path $ChanDir "$($c.Arquivo)") -eq $archive) { $c.Baixados = [int]$c.Baixados + 1; Save-Channels; return }
    }
}
function Start-ChannelCheck([object[]]$list, [switch]$Manual) {
    if ($script:chanBusy -or -not $script:toolsReady) { if ($Manual) { $ui.ChanInfo.Text = 'Espere: já estou verificando (ou as ferramentas ainda estão sendo preparadas).' }; return }
    $l = @($list | ForEach-Object { @{ Url = "$($_.Url)"; Archive = (Join-Path $ChanDir "$($_.Arquivo)") } })
    if ($l.Count -eq 0) { return }
    $script:chanBusy = $true
    $script:chanManual = [bool]$Manual
    if ($Manual) { $ui.ChanInfo.Text = "Verificando $($l.Count) canal(is)..." }
    Start-Bg $JobChannels @{ Op = 'check'; List = $l }
}
function Handle-Chan($m) {
    $script:chanBusy = $false
    if ($m.Error) { $ui.ChanInfo.Text = "⚠  $($m.Error)"; $ui.ChanAddBtn.IsEnabled = $true; return }
    if ($m.Op -eq 'add') {
        $ui.ChanAddBtn.IsEnabled = $true
        $r = @($m.Results)[0]
        if (-not $r -or -not $r.Ok) {
            $ui.ChanInfo.Text = "⚠  Não consegui seguir: $(if ($r) { $r.Msg } else { 'erro desconhecido' })"
            if ($script:pendingChan) { Remove-Item -LiteralPath (Join-Path $ChanDir $script:pendingChan.Arquivo) -Force -ErrorAction SilentlyContinue }
            $script:pendingChan = $null
            return
        }
        $c = $script:pendingChan
        $script:pendingChan = $null
        $c.Nome = $r.Name
        $c.Ultima = (Get-Date).ToString('dd/MM/yyyy HH:mm')
        $script:chans.Add($c)
        Save-Channels
        $ui.ChanUrl.Text = ''
        $ui.ChanInfo.Text = "✔  Seguindo ""$($r.Name)"". Os $($r.Count) vídeos mais recentes foram marcados como vistos; os próximos serão baixados sozinhos."
        return
    }
    $novos = 0; $erros = @()
    foreach ($r in @($m.Results)) {
        $c = $script:chans | Where-Object { "$($_.Url)" -eq $r.Url } | Select-Object -First 1
        if (-not $c) { continue }
        $c.Ultima = (Get-Date).ToString('dd/MM/yyyy HH:mm')
        $c.UltimaIso = (Get-Date).ToString('o')
        if (-not $r.Ok) { $erros += "$($c.Nome): $($r.Msg)"; continue }
        $mode = if ($c.Mode -eq 'mp3') { 'mp3' } else { 'video' }
        foreach ($v in @($r.New)) {
            if (In-Queue $v.Url $mode) { continue }
            $it = New-QItem $v.Url $mode '' '192' $false $false $null $null $null "📡 $($v.Title)"
            $it.Archive = Join-Path $ChanDir "$($c.Arquivo)"
            $it.Folder = Get-ChannelFolder $c
            Add-QueueItem $it
            $novos++
        }
    }
    Save-Channels
    $txt = if ($novos -gt 0) { "$novos vídeo(s) novo(s) entraram na fila de downloads." } else { '✔  Nenhum vídeo novo.' }
    if ($erros.Count -gt 0) { $txt += "`n⚠  " + ($erros -join "`n⚠  ") }
    $ui.ChanInfo.Text = $txt
    if ($novos -gt 0 -and -not $win.IsActive) { Show-Toast 'Canais seguidos' "$novos vídeo(s) novo(s) sendo baixado(s)." }
}
$ui.ChanAddBtn.Add_Click({
    if (-not $script:toolsReady) { $ui.ChanInfo.Text = 'Espere as ferramentas terminarem de ser preparadas.'; return }
    if ($script:chanBusy) { $ui.ChanInfo.Text = 'Espere a verificação atual terminar.'; return }
    $u = $ui.ChanUrl.Text.Trim()
    if ($u -notmatch '^https?://\S+$') { $ui.ChanInfo.Text = '⚠  Cole o link de um canal ou de uma playlist (começando com https://).'; return }
    $u = Normalize-ChannelUrl $u
    if ($script:chans | Where-Object { "$($_.Url)" -eq $u }) { $ui.ChanInfo.Text = 'Você já segue esse canal.'; return }
    $mode = if ($ui.ChanMode.SelectedIndex -eq 1) { 'mp3' } else { 'video' }
    $arq = ('{0}.txt' -f [guid]::NewGuid().ToString('N').Substring(0, 12))
    $script:pendingChan = [pscustomobject]@{ Url = $u; Nome = $u; Mode = $mode; Formato = $(if ($mode -eq 'mp3') { 'MP3' } else { 'Vídeo' }); Arquivo = $arq; Ultima = ''; UltimaIso = (Get-Date).ToString('o'); Baixados = 0; Adicionado = (Get-Date).ToString('dd/MM/yyyy') }
    $ui.ChanAddBtn.IsEnabled = $false
    $ui.ChanInfo.Text = 'Lendo o canal... (pode levar alguns segundos)'
    $script:chanBusy = $true
    Start-Bg $JobChannels @{ Op = 'add'; List = @(@{ Url = $u; Archive = (Join-Path $ChanDir $arq) }) }
})
$ui.ChanCheckBtn.Add_Click({
    if ($script:chans.Count -eq 0) { $ui.ChanInfo.Text = 'Você ainda não segue nenhum canal. Cole o link acima e clique em Seguir.'; return }
    $sel = @($ui.ChanList.SelectedItems)
    $list = if ($sel.Count -gt 0) { $sel } else { @($script:chans) }
    Start-ChannelCheck $list -Manual
})
$ui.ChanOpenBtn.Add_Click({
    $c = $ui.ChanList.SelectedItem
    $d = if ($c) { Get-ChannelFolder $c } elseif ($script:Cfg.Organize) { Join-Path $script:Out 'Vídeos\Canais' } else { Join-Path $script:Out 'Canais' }
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    Start-Process explorer.exe -ArgumentList "`"$d`""
})
$ui.ChanRemoveBtn.Add_Click({
    $c = $ui.ChanList.SelectedItem
    if (-not $c) { $ui.ChanInfo.Text = 'Clique primeiro em um canal da lista.'; return }
    if ((Show-Msg "Deixar de seguir ""$($c.Nome)""?`n`nOs vídeos já baixados continuam na pasta." 'Question' 'YesNo') -ne 'Yes') { return }
    Remove-Item -LiteralPath (Join-Path $ChanDir "$($c.Arquivo)") -Force -ErrorAction SilentlyContinue
    [void]$script:chans.Remove($c)
    Save-Channels
    $ui.ChanInfo.Text = 'Pronto, você deixou de seguir esse canal.'
})
$chanTimer = New-Object System.Windows.Threading.DispatcherTimer
$chanTimer.Interval = [TimeSpan]::FromMinutes(10)
$chanTimer.Add_Tick({
    if (-not $script:toolsReady -or $script:chanBusy -or $script:chans.Count -eq 0) { return }
    $due = @($script:chans | Where-Object {
        $t = [datetime]::MinValue
        try { if ($_.UltimaIso) { $t = [datetime]::Parse("$($_.UltimaIso)") } } catch {}
        ((Get-Date) - $t).TotalHours -ge 6
    })
    if ($due.Count -gt 0) { Start-ChannelCheck $due }
})
$chanTimer.Start()

