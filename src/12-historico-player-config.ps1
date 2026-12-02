# ---------- Histórico: busca, filtro e player ----------
function Test-HistItem($h) {
    $f = $ui.HistFilter.SelectedIndex
    $mode = "$($h.Mode)"
    if ($f -eq 1 -and $mode -ne 'video') { return $false }
    if ($f -eq 2 -and $mode -notin @('mp3', 'm4a')) { return $false }
    if ($f -eq 3 -and $mode -ne 'archive') { return $false }
    if ($f -eq 4 -and $mode -ne 'livro') { return $false }
    $q = $ui.HistSearch.Text.Trim()
    if ($q) {
        $hay = "$($h.Titulo) $($h.Tipo) $($h.Url)"
        if ($hay.IndexOf($q, [StringComparison]::OrdinalIgnoreCase) -lt 0) { return $false }
    }
    return $true
}
function Update-HistFilter {
    $ui.HistSearchHint.Visibility = if ($ui.HistSearch.Text) { 'Collapsed' } else { 'Visible' }
    try {
        $view = [System.Windows.Data.CollectionViewSource]::GetDefaultView($script:hist)
        if (-not $ui.HistSearch.Text.Trim() -and $ui.HistFilter.SelectedIndex -le 0) { $view.Filter = $null }
        else { $view.Filter = [Predicate[object]]{ param($o) Test-HistItem $o } }
        $view.Refresh()
    } catch { Write-LogFile "Filtro do histórico: $($_.Exception.Message)" }
}
$ui.HistSearch.Add_TextChanged({ Update-HistFilter })
$ui.HistFilter.Add_SelectionChanged({ Update-HistFilter })

$script:HPlayerOn = $false
$script:hpDrag = $false
function Play-Here($h) {
    $f = "$($h.Arquivo)"
    if (-not $f -or -not (Test-Path -LiteralPath $f)) { [void](Show-Msg 'Não encontrei o arquivo. Ele pode ter sido movido ou apagado.' 'Warning'); return }
    $ext = [IO.Path]::GetExtension($f).ToLowerInvariant()
    $video = @('.mp4', '.m4v', '.mov', '.wmv', '.avi')
    $audio = @('.mp3', '.m4a', '.aac', '.wav', '.wma')
    if ($ext -notin ($video + $audio)) {
        [void](Show-Msg "Esse tipo de arquivo ($ext) não toca aqui dentro. Vou abrir no player do Windows.")
        Start-Process -FilePath $f
        return
    }
    try { if ($script:playing) { $ui.Player.Pause(); $script:playing = $false; Set-Btn $ui.TutPlayBtn 0xE768 'Continuar' } } catch {}
    $ui.HVideoBox.Visibility = if ($ext -in $video) { 'Visible' } else { 'Collapsed' }
    $ui.HPlayerCard.Visibility = 'Visible'
    $ui.HPTitle.Text = "$($h.Titulo)"
    $ui.HPSlider.Value = 0
    $ui.HPlayer.Source = [Uri]$f
    $ui.HPlayer.Play()
    $script:HPlayerOn = $true
    $ui.HPPauseBtn.Content = [string][char]0xE769
}
$ui.HPlayBtn.Add_Click({ $h = Get-HistSel; if ($h) { Play-Here $h } })
$ui.HPPauseBtn.Add_Click({
    if (-not $ui.HPlayer.Source) { return }
    if ($script:HPlayerOn) { $ui.HPlayer.Pause(); $script:HPlayerOn = $false; $ui.HPPauseBtn.Content = [string][char]0xE768 }
    else { $ui.HPlayer.Play(); $script:HPlayerOn = $true; $ui.HPPauseBtn.Content = [string][char]0xE769 }
})
$ui.HPCloseBtn.Add_Click({
    try { $ui.HPlayer.Stop(); $ui.HPlayer.Close(); $ui.HPlayer.Source = $null } catch {}
    $script:HPlayerOn = $false
    $ui.HPlayerCard.Visibility = 'Collapsed'
})
$ui.HPlayer.Add_MediaEnded({ $ui.HPlayer.Stop(); $script:HPlayerOn = $false; $ui.HPPauseBtn.Content = [string][char]0xE768 })
$ui.HPlayer.Add_MediaFailed({ param($s, $e) $script:HPlayerOn = $false; [void](Show-Msg "Não consegui tocar esse arquivo aqui dentro ($($e.ErrorException.Message)). Use Abrir arquivo." 'Warning') })
$ui.HPSlider.Add_PreviewMouseDown({ $script:hpDrag = $true })
$ui.HPSlider.Add_PreviewMouseUp({ $script:hpDrag = $false; try { $ui.HPlayer.Position = [TimeSpan]::FromSeconds($ui.HPSlider.Value) } catch {} })
$hpTimer = New-Object System.Windows.Threading.DispatcherTimer
$hpTimer.Interval = [TimeSpan]::FromMilliseconds(250)
$hpTimer.Add_Tick({
    try {
        if ($ui.HPlayerCard.Visibility -ne 'Visible' -or -not $ui.HPlayer.Source) { return }
        if ($ui.HPlayer.NaturalDuration.HasTimeSpan) {
            $tot = $ui.HPlayer.NaturalDuration.TimeSpan.TotalSeconds
            $ui.HPSlider.Maximum = [Math]::Max(1, $tot)
            if (-not $script:hpDrag) { $ui.HPSlider.Value = $ui.HPlayer.Position.TotalSeconds }
            $ui.HPTime.Text = (Format-Time $ui.HPSlider.Value) + ' / ' + (Format-Time $tot)
        }
    } catch {}
})
$hpTimer.Start()

# ---------- Configurações novas ----------
$ui.ParallelBox.SelectedIndex = [Math]::Min(2, [Math]::Max(0, [int]$script:Cfg.Parallel - 1))
$ui.ParallelBox.Add_SelectionChanged({ $script:Cfg.Parallel = [Math]::Max(0, $ui.ParallelBox.SelectedIndex) + 1; Save-Config; Pump-Queue })
$ui.OrganizeChk.IsChecked = [bool]$script:Cfg.Organize
$ui.OrganizeChk.Add_Click({ $script:Cfg.Organize = [bool]$ui.OrganizeChk.IsChecked; Save-Config })
$ui.DupChk.IsChecked = [bool]$script:Cfg.DupCheck
$ui.DupChk.Add_Click({ $script:Cfg.DupCheck = [bool]$ui.DupChk.IsChecked; Save-Config })
$accKeys = @($Accents.Keys)
$accNames = @{ roxo = 'Roxo'; azul = 'Azul'; verde = 'Verde'; vermelho = 'Vermelho'; laranja = 'Laranja'; rosa = 'Rosa' }
$ui.AccentBox.ItemsSource = @($accKeys | ForEach-Object { [pscustomobject]@{ Nome = $accNames[$_]; Cor = $Accents[$_].Acc } })
$ui.AccentBox.SelectedIndex = [Math]::Max(0, [array]::IndexOf($accKeys, "$($script:Cfg.Accent)"))
$ui.AccentBox.Add_SelectionChanged({ $script:Cfg.Accent = $accKeys[[Math]::Max(0, $ui.AccentBox.SelectedIndex)]; Apply-Theme; Save-Config })
$ui.TrayChk.IsChecked = [bool]$script:Cfg.TrayClose
$ui.TrayChk.Add_Click({
    $script:Cfg.TrayClose = [bool]$ui.TrayChk.IsChecked; Save-Config
    if ($script:Cfg.TrayClose) { Ensure-Tray } elseif ($script:trayIcon -and -not $script:Cfg.Notify) { $script:trayIcon.Visible = $false }
})
$ui.AutostartChk.IsChecked = [bool]$script:Cfg.Autostart
$ui.AutostartChk.Add_Click({
    $on = [bool]$ui.AutostartChk.IsChecked
    try { Set-Autostart $on; $script:Cfg.Autostart = $on; Save-Config }
    catch { $ui.AutostartChk.IsChecked = -not $on; [void](Show-Msg "Não consegui mudar isso: $($_.Exception.Message)" 'Warning') }
})

