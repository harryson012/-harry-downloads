# ---------- Interações ----------
function Update-FormatUi {
    $social = $script:site -in @('Instagram', 'Twitter', 'TikTok', 'Facebook')
    $ui.QualityPanel.Visibility = if ($ui.OptVideo.IsChecked -and -not $social) { 'Visible' } else { 'Collapsed' }
    $ui.BitratePanel.Visibility = if ($ui.OptMp3.IsChecked) { 'Visible' } else { 'Collapsed' }
    $ui.SubsChk.Visibility = if ($ui.OptVideo.IsChecked -and $script:site -in @('YouTube', 'Vimeo', 'Outro', 'Multi')) { 'Visible' } else { 'Collapsed' }
    Update-PvSize
}
$script:multi = $null
function Paste-Text([string]$t) {
    $n = @([regex]::Matches($t, $rxSpTrack) | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique).Count
    $links = @([regex]::Matches($t, 'https?://[^\s"<>]+') | ForEach-Object { $_.Value.TrimEnd('.', ',', ';', ')', ']') } | Select-Object -Unique)
    if ($n -gt 1) {
        $script:multi = $null
        $script:pasted = $t
        $script:pastedMarker = "🎵 $n músicas do Spotify coladas"
        $ui.UrlBox.Text = $script:pastedMarker
    } elseif ($links.Count -gt 1) {
        $script:pasted = $null
        $script:multi = $links
        $script:pastedMarker = "🔗 $($links.Count) links colados"
        $ui.UrlBox.Text = $script:pastedMarker
    } else {
        $script:pasted = $null
        $script:multi = $null
        $ui.UrlBox.Text = ($t -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -First 1)
        if ($ui.UrlBox.Text) { $ui.UrlBox.Text = $ui.UrlBox.Text.Trim() }
    }
    $ui.UrlBox.CaretIndex = $ui.UrlBox.Text.Length
}
function Do-Paste {
    $t = ''
    try { $t = [Windows.Clipboard]::GetText() } catch {}
    Paste-Text $t
}
function Update-UrlUi {
    $u = $ui.UrlBox.Text.Trim()
    if (($script:pasted -or $script:multi) -and $ui.UrlBox.Text -ne $script:pastedMarker) { $script:pasted = $null; $script:multi = $null }
    $script:site = if ($script:pasted) { 'Spotify' } elseif ($script:multi) { 'Multi' } elseif ($u) { Get-Site $u } else { '' }
    $ui.SiteBadge.Text = switch ($script:site) {
        'YouTube'   { 'YouTube detectado' }
        'Instagram' { 'Instagram detectado: baixa na melhor qualidade disponível' }
        'Twitter'   { 'Twitter/X detectado: baixa na melhor qualidade disponível' }
        'TikTok'    { 'TikTok detectado: baixa na melhor qualidade disponível' }
        'Facebook'  { 'Facebook detectado: baixa na melhor qualidade disponível (vídeos privados pedem login no navegador)' }
        'SoundCloud' { if ($u -match '/sets/') { 'Playlist do SoundCloud detectada: as músicas vêm com capa e nome do artista' } else { 'SoundCloud detectado: a música vem com capa e nome do artista' } }
        'Twitch'    { 'Twitch detectado: vídeos salvos e clipes (para lives, use Cancelar quando quiser parar)' }
        'Vimeo'     { 'Vimeo detectado' }
        'Spotify'   { if ($script:pasted) { 'Lista do Spotify colada: as músicas vêm em MP3 (o áudio é buscado no YouTube)' } else { "Spotify detectado: as músicas vêm em MP3 (o áudio é buscado no YouTube).`nPlaylist com mais de 100 músicas? No app do Spotify, clique numa música, aperte Ctrl+A e Ctrl+C, e cole aqui." } }
        'Outro'     { if ($u -match '^https?://') { 'Outro site: vamos tentar mesmo assim' } else { '' } }
        'Multi'     { "$(@($script:multi).Count) links: cada um entra na fila com o formato escolhido abaixo" }
        default     { '' }
    }
    $isSp = $script:site -eq 'Spotify'
    $isSc = $script:site -eq 'SoundCloud'
    $ui.OptVideo.IsEnabled = -not ($isSp -or $isSc)
    $ui.OptM4a.IsEnabled = -not $isSp
    if ($isSp -or ($isSc -and $ui.OptVideo.IsChecked)) { $ui.OptMp3.IsChecked = $true }
    $ui.PlaylistChk.Visibility = if ($script:site -eq 'YouTube' -and $u -match '[?&]list=') { 'Visible' } else { 'Collapsed' }
    if ($u -match 'youtube\.com/playlist\?') { $ui.PlaylistChk.IsChecked = $true }
    $ui.ClipPanel.Visibility = if ($script:site -and $script:site -notin @('Spotify', 'Multi')) { 'Visible' } else { 'Collapsed' }
    Update-FormatUi
    Start-PreviewSoon
}

$ui.UrlBox.Add_TextChanged({ Update-UrlUi })
$ui.OptVideo.Add_Checked({ Update-FormatUi })
$ui.OptMp3.Add_Checked({ Update-FormatUi })
$ui.OptM4a.Add_Checked({ Update-FormatUi })

function Show-Panel([string]$name) {
    if ($name -ne 'PanelTutorials' -and $script:playing) { $ui.Player.Pause(); $script:playing = $false; Set-Btn $ui.TutPlayBtn 0xE768 'Continuar' }
    foreach ($pn in @('PanelDownload', 'PanelSend', 'PanelPdf', 'PanelConv', 'PanelBooks', 'PanelChannels', 'PanelHistory', 'PanelMovies', 'PanelWatch', 'PanelTutorials', 'PanelSettings', 'PanelOwner')) {
        $ui[$pn].Visibility = if ($pn -eq $name) { 'Visible' } else { 'Collapsed' }
    }
}
$ui.NavDownload.Add_Checked({ Show-Panel 'PanelDownload' })
$ui.NavMovies.Add_Checked({ Show-Panel 'PanelMovies'; $ui.MovieQuery.Focus() | Out-Null })
$ui.NavWatch.Add_Checked({ Show-Panel 'PanelWatch'; $ui.WatchQuery.Focus() | Out-Null })
$ui.NavSettings.Add_Checked({ Show-Panel 'PanelSettings' })
$ui.NavHistory.Add_Checked({ Show-Panel 'PanelHistory' })
$ui.NavChannels.Add_Checked({ Show-Panel 'PanelChannels' })
$ui.NavSend.Add_Checked({ Show-Panel 'PanelSend' })
$ui.NavPdf.Add_Checked({ Show-Panel 'PanelPdf' })
$ui.NavConv.Add_Checked({ Show-Panel 'PanelConv' })
$ui.NavBooks.Add_Checked({ Show-Panel 'PanelBooks'; [void]$ui.BookQuery.Focus() })
$ui.NavOwner.Add_Checked({ Show-Panel 'PanelOwner'; if (-not $script:ownLoaded) { Start-OwnerStats } })
$ui.NavTutorials.Add_Checked({ Show-Panel 'PanelTutorials' })

$script:playing = $false
$script:tutDrag = $false
$script:narrRunning = $false
$script:noAutoPlay = $false
$script:reloadTut = $false
$ui.TutNarrBtn.Add_Click({ Start-Narration $true })
$ui.TutList.Add_SelectionChanged({
    $it = $ui.TutList.SelectedItem
    if (-not $it) { return }
    $ui.Player.Stop()
    $ui.Player.Source = [Uri]$it.Path
    $ui.TutHint.Visibility = 'Collapsed'
    if ($script:noAutoPlay) { Set-Btn $ui.TutPlayBtn 0xE768 'Assistir'; return }
    $ui.Player.Play()
    $script:playing = $true
    Set-Btn $ui.TutPlayBtn 0xE769 'Pausar'
})
$ui.TutPlayBtn.Add_Click({
    if (-not $ui.Player.Source) {
        if (@($ui.TutList.ItemsSource).Count -gt 0) { $ui.TutList.SelectedIndex = 0 }
        return
    }
    if ($script:playing) { $ui.Player.Pause(); $script:playing = $false; Set-Btn $ui.TutPlayBtn 0xE768 'Continuar' }
    else { $ui.Player.Play(); $script:playing = $true; Set-Btn $ui.TutPlayBtn 0xE769 'Pausar' }
})
$ui.Player.Add_MediaEnded({
    $ui.Player.Stop()
    $script:playing = $false
    Set-Btn $ui.TutPlayBtn 0xE768 'Assistir de novo'
    if ($script:reloadTut) {
        $script:reloadTut = $false
        $sel = $ui.TutList.SelectedIndex
        Load-Tutorials
        if ($sel -ge 0) { $script:noAutoPlay = $true; $ui.TutList.SelectedIndex = $sel; $script:noAutoPlay = $false }
    }
})
$ui.Player.Add_MediaFailed({
    $script:playing = $false
    Set-Btn $ui.TutPlayBtn 0xE768 'Assistir'
    $ui.TutHint.Visibility = 'Visible'
    $ui.TutHint.Text = 'Não consegui tocar o vídeo aqui dentro. Clique em "Abrir no player do Windows".'
})
$ui.TutSlider.Add_PreviewMouseLeftButtonDown({ $script:tutDrag = $true })
$ui.TutSlider.Add_PreviewMouseLeftButtonUp({
    if ($ui.Player.Source) { $ui.Player.Position = [TimeSpan]::FromSeconds($ui.TutSlider.Value) }
    $script:tutDrag = $false
})
$ui.TutExternalBtn.Add_Click({
    $it = $ui.TutList.SelectedItem
    if (-not $it -and @($ui.TutList.ItemsSource).Count -gt 0) { $it = @($ui.TutList.ItemsSource)[0] }
    if ($it) {
        if ($script:playing) { $ui.Player.Pause(); $script:playing = $false; Set-Btn $ui.TutPlayBtn 0xE768 'Continuar' }
        Start-Process -FilePath $it.Path
    }
})

$ui.PasteBtn.Add_Click({ Do-Paste })
$ui.UrlBox.Add_PreviewKeyDown({
    param($s, $e)
    if ($e.Key -eq 'V' -and ([System.Windows.Input.Keyboard]::Modifiers -band [System.Windows.Input.ModifierKeys]::Control)) {
        Do-Paste
        $e.Handled = $true
    }
})

$pickFolder = {
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Escolha onde salvar os downloads'
    $dlg.SelectedPath = $script:Out
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $script:Out = $dlg.SelectedPath
        Save-Config
        Update-FolderUi
    }
}
$ui.ChangeFolderBtn.Add_Click($pickFolder)
$ui.SetFolderBtn.Add_Click($pickFolder)
$ui.OpenFolderBtn.Add_Click({
    New-Item -ItemType Directory -Force -Path $script:Out | Out-Null
    Start-Process explorer.exe -ArgumentList "`"$($script:Out)`""
})

function Get-ClipTimes {
    if (-not $ui.ClipChk.IsChecked -or $ui.ClipPanel.Visibility -ne 'Visible') { return @($null, $null) }
    $rx = '^\s*(\d+:){0,2}\d+(\.\d+)?\s*$'
    $cs = $ui.ClipStart.Text.Trim(); $ce = $ui.ClipEnd.Text.Trim()
    if ($cs -and $cs -notmatch $rx) { throw "O início do trecho ($cs) não está no formato minutos:segundos, por exemplo 1:20." }
    if ($ce -and $ce -notmatch $rx) { throw "O fim do trecho ($ce) não está no formato minutos:segundos, por exemplo 3:45." }
    if ($cs -match '^\s*0+(:0+)*\s*$') { $cs = '' }
    if (-not $cs -and -not $ce) { throw 'Preencha o início ou o fim do trecho (ou desmarque "Baixar só um trecho").' }
    return @($cs, $ce)
}
$ui.DownloadBtn.Add_Click({
    if (-not $script:toolsReady) { [void](Show-Msg 'Espere as ferramentas terminarem de ser preparadas (veja a barra embaixo).'); return }
    $u = $ui.UrlBox.Text.Trim()
    if ($script:pasted) { $u = $script:pasted }
    if (-not $script:multi -and $u -notmatch '^\s*(https?://|spotify:)') {
        [void](Show-Msg 'Cole um link válido (começando com http:// ou https://).' 'Warning')
        return
    }
    $mode = if ($ui.OptVideo.IsChecked) { 'video' } elseif ($ui.OptMp3.IsChecked) { 'mp3' } else { 'm4a' }
    $q = @('', '1080', '720', '480', '360')[[Math]::Max(0, $ui.QualityBox.SelectedIndex)]
    $br = @('320', '192', '128')[[Math]::Max(0, $ui.BitrateBox.SelectedIndex)]
    $subs = ($ui.SubsChk.Visibility -eq 'Visible') -and [bool]$ui.SubsChk.IsChecked
    try { $clip = Get-ClipTimes } catch { [void](Show-Msg $_.Exception.Message 'Warning'); return }
    if ($script:multi) {
        $links = @($script:multi | Where-Object { -not (In-Queue $_ $mode) })
        if ($script:Cfg.DupCheck) {
            $dups = @($links | Where-Object { Find-Dup $_ $mode })
            if ($dups.Count -gt 0) {
                $ans = Show-Msg "$($dups.Count) destes links você já baixou (os arquivos ainda estão na pasta).`n`nPular esses e baixar só os outros?" 'Question' 'YesNoCancel'
                if ($ans -eq 'Cancel') { return }
                if ($ans -eq 'Yes') { $links = @($links | Where-Object { $dups -notcontains $_ }) }
            }
        }
        foreach ($l in $links) { Add-QueueItem (New-QItem $l $mode $q $br $false $subs $null $null $null $l) }
    } else {
        if (-not $script:pasted -and (In-Queue $u $mode)) { [void](Show-Msg 'Esse link já está na fila de downloads.'); return }
        if (-not $script:pasted -and $script:Cfg.DupCheck -and -not $clip[0] -and -not $clip[1]) {
            $d = Find-Dup $u $mode
            if ($d) {
                $ans = Show-Msg "Você já baixou isso em $($d.Data):`n$($d.Titulo)`n`nO arquivo ainda está na pasta. Baixar de novo mesmo assim?`n`n(Clique em Não para abrir a pasta onde ele está.)" 'Question' 'YesNoCancel'
                if ($ans -eq 'No') { try { Start-Process explorer.exe -ArgumentList "/select,`"$($d.Arquivo)`"" } catch {}; return }
                if ($ans -ne 'Yes') { return }
            }
        }
        $pl = ($ui.PlaylistChk.Visibility -eq 'Visible') -and [bool]$ui.PlaylistChk.IsChecked
        $title = $u
        $items = $null
        if ($script:pasted) { $title = $script:pastedMarker }
        elseif ($script:pv -and $script:pv.Url -eq $u -and $script:pv.Title) {
            $title = $script:pv.Title
            if ($script:pv.IsList) { $items = $script:pvItems; if ($items) { $pl = $true } }
        }
        Add-QueueItem (New-QItem $u $mode $q $br $pl $subs $items $clip[0] $clip[1] $title)
    }
    $script:lastClip = $ui.UrlBox.Text.Trim()
    $ui.UrlBox.Text = ''
    $ui.ClipChk.IsChecked = $false
    Hide-Preview
})

# Fila: botões
$ui.QueueList.ItemsSource = $script:queue
function Remove-QItem($it) {
    if (-not $it) { return }
    if ($it.State -eq 'running') {
        if ((Show-Msg 'Esse item está sendo baixado agora. Cancelar o download?' 'Question' 'YesNo') -eq 'Yes') {
            foreach ($r in @($script:running.Values)) { if ([object]::ReferenceEquals($r.Item, $it)) { Cancel-Job $r } }
        }
        return
    }
    [void]$script:queue.Remove($it)
    if ($script:queue.Count -eq 0) { $ui.QueueCard.Visibility = 'Collapsed' }
}
$ui.QRemoveBtn.Add_Click({
    $it = $ui.QueueList.SelectedItem
    if (-not $it) { [void](Show-Msg 'Clique primeiro em um item da fila.'); return }
    Remove-QItem $it
})
# O "X" de cada cartão da fila
$ui.QueueList.AddHandler([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent, [System.Windows.RoutedEventHandler]{
    param($s, $e)
    $b = $e.OriginalSource
    if ($b -is [System.Windows.Controls.Button] -and $b.DataContext -is [HarryItem]) { $e.Handled = $true; Remove-QItem $b.DataContext }
})
$ui.QClearBtn.Add_Click({
    foreach ($it in @($script:queue | Where-Object { $_.State -in @('done', 'error', 'canceled') })) { [void]$script:queue.Remove($it) }
    if ($script:queue.Count -eq 0) { $ui.QueueCard.Visibility = 'Collapsed' }
})
$ui.QOpenBtn.Add_Click({
    $d = $script:Out
    $it = $ui.QueueList.SelectedItem
    if ($it) { $d = Get-ItemOut $it }
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    Start-Process explorer.exe -ArgumentList "`"$d`""
})

# Prévia: eventos
$ui.QualityBox.Add_SelectionChanged({ Update-PvSize })
$ui.PlaylistChk.Add_Checked({ Start-PreviewSoon })
$ui.PlaylistChk.Add_Unchecked({ Start-PreviewSoon })
$ui.PvPickBtn.Add_Click({ if ($script:pv -and $script:pv.IsList) { Pick-PlaylistItems } })
$ui.ClipChk.Add_Checked({ $ui.ClipFields.Visibility = 'Visible'; Update-PvSize; $ui.ClipEnd.Focus() | Out-Null })
$ui.ClipChk.Add_Unchecked({ $ui.ClipFields.Visibility = 'Collapsed'; Update-PvSize })

# Histórico: botões
function Get-HistSel {
    $h = $ui.HistList.SelectedItem
    if (-not $h) { [void](Show-Msg 'Clique primeiro em um item do histórico.') }
    return $h
}
$ui.HOpenBtn.Add_Click({
    $h = Get-HistSel; if (-not $h) { return }
    if ($h.Arquivo -and (Test-Path -LiteralPath $h.Arquivo)) { Start-Process -FilePath $h.Arquivo }
    elseif ($h.Pasta -and (Test-Path -LiteralPath $h.Pasta)) { Start-Process explorer.exe -ArgumentList "`"$($h.Pasta)`"" }
    else { [void](Show-Msg 'Não encontrei o arquivo. Ele pode ter sido movido ou apagado.' 'Warning') }
})
$ui.HistList.Add_MouseDoubleClick({ if ($ui.HistList.SelectedItem) { $ui.HOpenBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) } })
$ui.HFolderBtn.Add_Click({
    $h = Get-HistSel; if (-not $h) { return }
    if ($h.Arquivo -and (Test-Path -LiteralPath $h.Arquivo)) { Start-Process explorer.exe -ArgumentList "/select,`"$($h.Arquivo)`"" }
    elseif ($h.Pasta -and (Test-Path -LiteralPath $h.Pasta)) { Start-Process explorer.exe -ArgumentList "`"$($h.Pasta)`"" }
    else { [void](Show-Msg 'Não encontrei a pasta. Ela pode ter sido movida ou apagada.' 'Warning') }
})
$ui.HAgainBtn.Add_Click({
    $h = Get-HistSel; if (-not $h) { return }
    if (-not $h.Url) { return }
    if ($h.Mode -eq 'archive' -or -not $h.Mode) { Start-Process $h.Url; return }
    $mode = "$($h.Mode)"
    $br = if ($h.Bitrate) { "$($h.Bitrate)" } else { '192' }
    Add-QueueItem (New-QItem "$($h.Url)" $mode "$($h.Quality)" $br $false $false $null $null $null "$($h.Titulo)")
    $ui.NavDownload.IsChecked = $true
})
$ui.HRemoveBtn.Add_Click({
    $h = Get-HistSel; if (-not $h) { return }
    [void]$script:hist.Remove($h); Save-History
})
$ui.HClearBtn.Add_Click({
    if ($script:hist.Count -eq 0) { return }
    if ((Show-Msg 'Apagar todo o histórico? (Os arquivos baixados NÃO serão apagados.)' 'Question' 'YesNo') -eq 'Yes') { $script:hist.Clear(); Save-History }
})

# Relatório
$ui.ReportBtn.Add_Click({ try { Make-Report } catch { [void](Show-Msg "Não consegui gerar o relatório: $($_.Exception.Message)" 'Warning') } })
$ui.SetReportBtn.Add_Click({ try { Make-Report } catch { [void](Show-Msg "Não consegui gerar o relatório: $($_.Exception.Message)" 'Warning') } })

# Aparência, avisos e GitHub
$ui.ThemeBox.SelectedIndex = switch ($script:Cfg.Theme) { 'light' { 1 } 'dark' { 2 } default { 0 } }
$ui.NotifyChk.IsChecked = [bool]$script:Cfg.Notify
$ui.ClipWatchChk.IsChecked = [bool]$script:Cfg.ClipWatch
$ui.ThemeBox.Add_SelectionChanged({
    $script:Cfg.Theme = @('auto', 'light', 'dark')[[Math]::Max(0, $ui.ThemeBox.SelectedIndex)]
    Apply-Theme; Save-Config
})
$ui.NotifyChk.Add_Click({ $script:Cfg.Notify = [bool]$ui.NotifyChk.IsChecked; Save-Config; if ($script:Cfg.Notify) { Show-Toast 'Harry Downloads' 'Os avisos estão ligados.' } })
$ui.ClipWatchChk.Add_Click({ $script:Cfg.ClipWatch = [bool]$ui.ClipWatchChk.IsChecked; Save-Config })
$ui.AutoUpdChk.IsChecked = [bool]$script:Cfg.AutoUpd
$ui.AutoUpdChk.Add_Click({ $script:Cfg.AutoUpd = [bool]$ui.AutoUpdChk.IsChecked; Save-Config })

# Verificação periódica no GitHub (a cada 3 horas, com o programa aberto)
$ghTimer = New-Object System.Windows.Threading.DispatcherTimer
$ghTimer.Interval = [TimeSpan]::FromHours(3)
$ghTimer.Add_Tick({ if ($script:Cfg.GhRepo -and -not $script:ghBusy) { Start-Bg $JobGhCheck @{ Repo = $script:Cfg.GhRepo; Manual = $false } } })
$ghTimer.Start()
$ui.GhSaveBtn.Add_Click({
    if ($script:ghBusy) { $ui.GhSaved.Text = 'Já estou verificando...'; return }
    $ui.GhSaved.Text = 'Verificando se há versão nova...'
    Start-Bg $JobGhCheck @{ Repo = $script:Cfg.GhRepo; Manual = $true }
})

# Detectar link copiado
$script:lastClip = ''
$win.Add_Activated({
    if (-not $script:Cfg.ClipWatch) { return }
    $t = ''
    try { $t = "$([Windows.Clipboard]::GetText())".Trim() } catch { return }
    if (-not $t -or $t -eq $script:lastClip) { return }
    $script:lastClip = $t
    if ($t -notmatch '^https?://\S+$') { return }
    if ((Get-Site $t) -eq 'Outro') { return }
    if ($ui.UrlBox.Text.Trim()) { return }
    $ui.NavDownload.IsChecked = $true
    Paste-Text $t
    $ui.SiteBadge.Text = $ui.SiteBadge.Text + '   (link copiado detectado)'
})

# Arrastar e soltar um link
$dragOver = {
    param($s, $e)
    $hasText = $e.Data.GetDataPresent([System.Windows.DataFormats]::UnicodeText) -or $e.Data.GetDataPresent([System.Windows.DataFormats]::Text)
    if ($hasText) { $e.Effects = [System.Windows.DragDropEffects]::Copy; $e.Handled = $true }
}
$win.Add_PreviewDragEnter($dragOver)
$win.Add_PreviewDragOver($dragOver)
$win.Add_PreviewDrop({
    param($s, $e)
    $t = $null
    foreach ($f in @([System.Windows.DataFormats]::UnicodeText, [System.Windows.DataFormats]::Text)) {
        if ($e.Data.GetDataPresent($f)) { $t = [string]$e.Data.GetData($f); break }
    }
    if ($t -and $t -match 'https?://') {
        $e.Handled = $true
        $ui.NavDownload.IsChecked = $true
        Paste-Text $t
        [void]$win.Activate()
    }
})

$ui.CancelBtn.Add_Click({
    $ui.StatusText.Text = 'Cancelando...'
    foreach ($r in @($script:running.Values)) { Cancel-Job $r }
    if ($script:dlRunning) {
        $sync.Cancel = $true
        $p = $sync.Proc
        if ($p) { try { Start-Process taskkill.exe -ArgumentList "/PID $($p.Id) /T /F" -WindowStyle Hidden } catch {} }
    }
})

$doSearch = {
    $q = $ui.MovieQuery.Text.Trim()
    if (-not $q -and $ui.CategoryBox.SelectedIndex -eq 7) { $ui.ResultsInfo.Text = 'Digite o nome do que você procura.'; return }
    $ui.SearchBtn.IsEnabled = $false
    $ui.ResultsInfo.Text = 'Buscando...'
    $ui.ResultsList.ItemsSource = $null
    Start-Bg $JobSearch @{ Query = $q; CatIndex = [Math]::Max(0, $ui.CategoryBox.SelectedIndex) }
}
$ui.SearchBtn.Add_Click($doSearch)
$ui.MovieQuery.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { & $doSearch } })
$ui.UrlBox.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return' -and $ui.DownloadBtn.IsEnabled) { $ui.DownloadBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) } })

$ui.ResultsList.Add_SelectionChanged({
    $it = $ui.ResultsList.SelectedItem
    if (-not $it) { return }
    $script:selectedId = $it.Id
    $script:det = $null
    $ui.DetTitle.Text = $it.Title
    $ui.DetInfo.Text = 'Carregando detalhes...'
    $ui.DetSubs.Text = ''
    $ui.DetDesc.Text = ''
    Update-DetButtons
    if ($it.Src -eq 'yt') {
        $vid = $it.Id.Substring(3)
        Handle-Msg @{
            T = 'details'; Id = $it.Id; Src = 'yt'; Title = $it.Title
            Info = "Blender Studio   •   Licença Creative Commons   •   $($it.Downloads)"
            Desc = 'Filme aberto produzido pela Blender Foundation e publicado no canal oficial da Blender no YouTube. Pode ser baixado e compartilhado livremente, dando crédito aos autores.'
            Video = "https://www.youtube.com/watch?v=$vid"; Torrent = $null; Subs = @(); Year = ''; Imdb = ''
        }
        return
    }
    Start-Bg $JobDetails @{ Id = $it.Id }
})

$ui.DetTorrentBtn.Add_Click({ $script:archiveWhat = 'torrent'; $script:archiveDet = $script:det; Start-Download $JobArchive @{ What = 'torrent'; Det = $script:det; Out = $script:Out; OS = $script:Os.Clone() } })
$ui.DetSubsBtn.Add_Click({ $script:archiveWhat = 'subs'; $script:archiveDet = $script:det; Start-Download $JobArchive @{ What = 'subs'; Det = $script:det; Out = $script:Out; OS = $script:Os.Clone() } })
$ui.DetVideoBtn.Add_Click({ $script:archiveWhat = 'video'; $script:archiveDet = $script:det; Start-Download $JobArchive @{ What = 'video'; Det = $script:det; Out = $script:Out; OS = $script:Os.Clone() } })
$ui.DetSiteBtn.Add_Click({
    if (-not $script:det) { return }
    if ($script:det.Src -eq 'yt') { Start-Process $script:det.Video } else { Start-Process "https://archive.org/details/$($script:det.Id)" }
})

$ui.UpdateToolsBtn.Add_Click({
    Set-Busy $true
    $ui.ToolsStatus.Text = '● Atualizando ferramentas...'
    $ui.ToolsStatus.Foreground = '#8E88AD'
    Start-Bg $JobTools @{ Deno = $true } 'tools'
})

$script:watchId = $null
$script:watchLink = $null
$doWatch = {
    $q = $ui.WatchQuery.Text.Trim()
    if (-not $q) { return }
    $ui.WatchSearchBtn.IsEnabled = $false
    $ui.WatchInfo.Text = 'Buscando...'
    $ui.WatchList.ItemsSource = $null
    Start-Bg $JobWatchSearch @{ Query = $q; Tmdb = $script:Tmdb }
}
$ui.WatchSearchBtn.Add_Click($doWatch)
$ui.WatchQuery.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { & $doWatch } })
$ui.JustWatchBtn.Add_Click({
    $q = $ui.WatchQuery.Text.Trim()
    Start-Process ('https://www.justwatch.com/br/busca?q=' + [Uri]::EscapeDataString($q))
})
$ui.WatchList.Add_SelectionChanged({
    $it = $ui.WatchList.SelectedItem
    if (-not $it) { return }
    $script:watchId = $it.Id
    $script:watchLink = $null
    $ui.WatchOpenBtn.IsEnabled = $false
    $ui.WatchTitle.Text = $it.Title
    $ui.WatchText.Text = 'Carregando...'
    $ui.WatchOverview.Text = ''
    Start-Bg $JobWatchDetails @{ Id = $it.Id; Tmdb = $script:Tmdb }
})
$ui.WatchOpenBtn.Add_Click({ if ($script:watchLink) { Start-Process $script:watchLink } })
$ui.TmdbSiteBtn.Add_Click({ Start-Process 'https://www.themoviedb.org/settings/api' })
$ui.TmdbSaveBtn.Add_Click({
    $script:Tmdb = $ui.TmdbKeyBox.Text.Trim()
    Save-Config
    $ui.TmdbSavedText.Text = '✔ Salvo'
})

$ui.OsSiteBtn.Add_Click({ Start-Process 'https://www.opensubtitles.com/pt-BR/consumers' })
$ui.OsSaveBtn.Add_Click({
    $script:Os.ApiKey = $ui.OsKeyBox.Text.Trim()
    $script:Os.User = $ui.OsUserBox.Text.Trim()
    $script:Os.Pass = $ui.OsPassBox.Password
    Save-Config
    $ui.OsSavedText.Text = if ($script:Os.ApiKey) { '✔ Salvo' } else { '✔ Salvo (sem chave de API a busca de legendas fica desligada)' }
})

$ui.CheckUpdateBtn.Add_Click({
    if (Offer-Update) { return }
    if ($script:Cfg.GhRepo) { Start-Bg $JobGhCheck @{ Repo = $script:Cfg.GhRepo; Manual = $true } }
    else { [void](Show-Msg "Nenhuma versão nova encontrada nas pastas Downloads e Área de Trabalho.`n`nVocê está usando a versão $AppVersion.") }
})
$ui.UpdateFileBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Escolha o arquivo da atualização'
    $dlg.Filter = 'Harry Downloads (*.zip;*.ps1)|*.zip;*.ps1'
    if ($dlg.ShowDialog($win)) {
        try {
            $pkg = Read-UpdatePackage $dlg.FileName
            if (-not $pkg.Script) { [void](Show-Msg 'Esse arquivo não contém o Harry Downloads.' 'Warning'); return }
            $v = if ($pkg.Version) { "$($pkg.Version)" } else { 'desconhecida' }
            if ((Show-Msg "Instalar a versão $v (você está usando a $AppVersion)? O programa vai fechar e abrir de novo sozinho." 'Question' 'YesNo') -eq 'Yes') {
                try { Apply-Update $pkg } catch { [void](Show-Msg "Não consegui instalar a atualização: $($_.Exception.Message)" 'Warning') }
            }
        } catch { [void](Show-Msg "Não consegui ler o arquivo: $($_.Exception.Message)" 'Warning') }
    }
})

$ui.UninstallBtn.Add_Click({
    if ((Show-Msg "Remover o Harry Downloads deste computador?`n`nOs atalhos e as ferramentas serão apagados. Seus arquivos baixados NÃO serão apagados." 'Question' 'YesNo') -ne 'Yes') { return }
    foreach ($lnk in @((Join-Path ([Environment]::GetFolderPath('Desktop')) "$AppName.lnk"), (Join-Path ([Environment]::GetFolderPath('Programs')) "$AppName.lnk"))) {
        Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue
    }
    Remove-Item -LiteralPath $AppDir -Recurse -Force -ErrorAction SilentlyContinue
    try { Set-Autostart $false } catch {}
    try { Set-ContextMenu $false } catch {}
    [void](Show-Msg 'Harry Downloads foi desinstalado.')
    Quit-App
})

$win.Add_Closing({
    param($s, $e)
    if (-not $script:quitting -and $script:Cfg.TrayClose -and -not $SelfTest) {
        $e.Cancel = $true
        [void]$win.Dispatcher.BeginInvoke([Action]{ Hide-ToTray })
        return
    }
    try { if ($script:trayIcon) { $script:trayIcon.Visible = $false; $script:trayIcon.Dispose() } } catch {}
    foreach ($r in @($script:running.Values)) { $p = $r.Sync.Proc; if ($p) { try { Start-Process taskkill.exe -ArgumentList "/PID $($p.Id) /T /F" -WindowStyle Hidden } catch {} } }
    try { if ($script:xsync) { $script:xsync.Cancel = $true; if ($script:xsync.XReq) { $script:xsync.XReq.Abort() } } } catch {}
    try { $script:HPlayerOn = $false; $ui.HPlayer.Close() } catch {}
    $p = $sync.Proc
    if ($p) { try { Start-Process taskkill.exe -ArgumentList "/PID $($p.Id) /T /F" -WindowStyle Hidden } catch {} }
    $timer.Stop()
    try { $ghTimer.Stop() } catch {}
    try { $toolsTimer.Stop() } catch {}
    try { $trayTimer.Stop(); $chanTimer.Stop() } catch {}
    try { Save-Queue } catch {}
})
$win.Add_Closed({ try { [System.Windows.Threading.Dispatcher]::CurrentDispatcher.BeginInvokeShutdown('Background') } catch {} })

