# ---------- Mensagens vindas das tarefas ----------
function Handle-Msg($m) {
    switch ($m.T) {
        'log' { Add-Log $m.V }
        'prog' {
            if ($m.J) {
                $r = $script:running[[int]$m.J]
                if ($r) {
                    $r.Item.Status = ($m.S -replace '\s+•\s+', ' • ')
                    if ($m.V -ge 0) { $r.Item.Percent = $m.V; $r.V = $m.V } elseif ($m.V -eq -1) { $r.V = -1 }
                    Update-QueueStatus
                }
                return
            }
            $ui.StatusText.Text = $m.S
            if ($m.V -eq -1) { $ui.Progress.IsIndeterminate = $true }
            elseif ($m.V -ge 0) { $ui.Progress.IsIndeterminate = $false; $ui.Progress.Value = $m.V }
        }
        'chan' { Handle-Chan $m }
        'xprog' { Handle-XProg $m }
        'own' { Handle-OwnerStats $m }
        'canva' { Handle-Canva $m }
        'thumb' { $x = $ui.SendList.SelectedItem; if ($m.File -and $x -and $x.Path -eq $m.Src) { Set-SendThumbImage $m.File } elseif ($x -and $x.Path -eq $m.Src) { $ui.SendThumbText.Text = 'Sem prévia' } }
        'xdone' { Handle-XDone $m }
        'pdfdone' { Handle-PdfDone $m }
        'books' { Handle-Books $m }
        'bookfiles' { Handle-BookFiles $m }
        'bookdl' { Handle-BookDl $m }
        'convprog' { Handle-ConvProg $m }
        'convdone' { Handle-ConvDone $m }
        'pdfpages' { Handle-PdfPages $m }
        'pdfthumb' { Handle-PdfThumb $m }
        'pdfprog' { if ($script:pdfBusy) { $ui.PdfStatus.Text = $m.S } elseif ($ui.PdfModeEdit.IsChecked) { $ui.PdfEditInfo.Text = $m.S } }
        'preview' { Show-Preview $m }
        'gh' { Handle-Gh $m }
        'ghdl' {
            if ($m.Ok) {
                try { Apply-Update (Read-UpdatePackage $m.Path) } catch { [void](Show-Msg "Não consegui instalar a atualização: $($_.Exception.Message)" 'Warning') }
            } else { $script:ghBusy = $false; Write-LogFile "GitHub: falha ao baixar ($($m.Msg))"; if (-not $script:Cfg.AutoUpd) { [void](Show-Msg "Não consegui baixar a atualização: $($m.Msg)" 'Warning') } }
        }
        'tools' {
            $script:toolsReady = $true
            if ($m.Ok) {
                $script:Cfg.ToolsUpd = (Get-Date).ToString('o')
                if ($m.Deno) { $script:Cfg.DenoUpd = $script:Cfg.ToolsUpd }
                try { Save-Config } catch {}
            }
            if ($m.Quiet) {
                Write-LogFile $(if ($m.Ok) { 'Ferramentas atualizadas (verificação semanal).' } else { "Falha ao atualizar as ferramentas: $($m.Msg)" })
                if (-not (Is-Downloading)) { $ui.StatusText.Text = 'Pronto.'; $ui.Progress.IsIndeterminate = $false }
                Pump-Queue
                return
            }
            Set-Busy $false
            $ui.Progress.IsIndeterminate = $false
            $ui.Progress.Value = 0
            if ($m.Ok) {
                try { if (Need-Narration) { Start-Narration $false } } catch {}
                $ui.StatusText.Text = 'Pronto.'
                $ui.ToolsStatus.Text = if ($sync.HasFF) { '● Tudo pronto' } else { '● Pronto (sem FFmpeg: sem MP3 e vídeos até ~720p)' }
                $ui.ToolsStatus.Foreground = '#7DDB9A'
                if ($script:Cfg.GhRepo -and -not $script:ghChecked) { $script:ghChecked = $true; Start-Bg $JobGhCheck @{ Repo = $script:Cfg.GhRepo; Manual = $false } }
            } else {
                $ui.StatusText.Text = 'Não consegui preparar as ferramentas. Verifique a internet.'
                $ui.ToolsStatus.Text = '● Sem ferramentas: verifique a internet e abra o programa de novo'
                $ui.ToolsStatus.Foreground = '#FF9B9B'
                Add-Log "Erro: $($m.Msg)"
            }
            Start-PreviewSoon
            Pump-Queue
        }
        'done' {
            if ($m.Q) { Finish-QueueItem $m; return }
            $script:dlRunning = $false
            if ($m.ToolsUpd) { $script:Cfg.ToolsUpd = (Get-Date).ToString('o'); try { Save-Config } catch {} }
            Set-Busy $false
            $ui.Progress.IsIndeterminate = $false
            Pump-Queue
            if ($m.Ok -and $script:archiveWhat) {
                $kinds = @{ torrent = 'Filme (.torrent)'; subs = 'Legenda'; video = 'Filme' }
                $d = $script:archiveDet
                $file = if ($m.OpenFile) { $m.OpenFile } else { $null }
                Add-History $d.Title $kinds[$script:archiveWhat] $(if ($d.Src -eq 'yt') { $d.Video } else { "https://archive.org/details/$($d.Id)" }) $file $m.Folder 'archive' '' ''
            }
            $script:archiveWhat = $null
            if ($m.Ok) {
                $ui.Progress.Value = 100
                $ui.StatusText.Text = "✔  $($m.Msg)"
                Add-Log "OK: $($m.Msg)"
                if ($m.OpenFile) {
                    try { Start-Process -FilePath $m.OpenFile }
                    catch {
                        if ((Show-Msg "Arquivo .torrent salvo em:`n$($m.OpenFile)`n`nPara usá-lo você precisa de um programa de torrent, como o qBittorrent (gratuito).`n`nQuer abrir a pasta?" 'Information' 'YesNo') -eq 'Yes') {
                            Start-Process explorer.exe -ArgumentList "`"$($m.Folder)`""
                        }
                    }
                } elseif ((Show-Msg "$($m.Msg)`n`nQuer abrir a pasta?" 'Information' 'YesNo') -eq 'Yes') {
                    Start-Process explorer.exe -ArgumentList "`"$($m.Folder)`""
                }
            } else {
                $ui.Progress.Value = 0
                $ui.StatusText.Text = "⚠  $($m.Msg -replace "`n+", ' ')"
                Add-Log "ERRO: $($m.Msg)"
                if (-not $m.Cancel) { [void](Show-Msg $m.Msg 'Warning') }
            }
        }
        'results' {
            $ui.SearchBtn.IsEnabled = $true
            $ui.ResultsList.ItemsSource = $m.Items
            if ($m.Error) { $ui.ResultsInfo.Text = "Erro na busca: $($m.Error)" }
            elseif (@($m.Items).Count -eq 0) { $ui.ResultsInfo.Text = 'Nada encontrado. Tente outro nome (títulos em inglês costumam funcionar melhor) ou a categoria "Tudo".' }
            else { $ui.ResultsInfo.Text = "$(@($m.Items).Count) resultado(s). Clique em um título para ver os detalhes." }
        }
        'narrprog' { $ui.TutNarrInfo.Text = "$($m.S)" }
        'narr' {
            $script:narrRunning = $false
            $ui.TutNarrBtn.IsEnabled = $true
            if ($m.Ok) {
                $ui.TutNarrInfo.Text = "Narração pronta (voz: $($m.Voice))."
                $sel = $ui.TutList.SelectedIndex
                if (-not $script:playing) { Load-Tutorials; if ($sel -ge 0) { $script:noAutoPlay = $true; $ui.TutList.SelectedIndex = $sel; $script:noAutoPlay = $false } }
                else { $script:reloadTut = $true }
            } elseif ($m.NoVoice) {
                $ui.TutNarrInfo.Text = 'Para ouvir a narração, adicione a voz em português no Windows: Configurações > Hora e idioma > Fala > Adicionar vozes > Português (Brasil). Depois clique em "Gerar narração de novo". Os vídeos continuam funcionando sem som.'
            } else {
                $ui.TutNarrInfo.Text = "Não consegui gerar a narração: $($m.Msg)"
                Add-Log "Narração: $($m.Msg)"
            }
        }
        'wresults' {
            $ui.WatchSearchBtn.IsEnabled = $true
            $ui.WatchList.ItemsSource = $m.Items
            if ($m.Error) { $ui.WatchInfo.Text = $m.Error }
            elseif (@($m.Items).Count -eq 0) { $ui.WatchInfo.Text = 'Nada encontrado. Tente outro nome.' }
            else { $ui.WatchInfo.Text = "$(@($m.Items).Count) resultado(s). Clique em um título." }
        }
        'wdetails' {
            if ($m.Id -ne $script:watchId) { return }
            if ($m.Error) { $ui.WatchText.Text = "Erro: $($m.Error)"; return }
            $ui.WatchTitle.Text = $m.Title
            $ui.WatchText.Text = $m.Text
            $ui.WatchOverview.Text = $m.Overview
            $script:watchLink = $m.Link
            $ui.WatchOpenBtn.IsEnabled = [bool]$m.Link
        }
        'details' {
            if ($m.Id -ne $script:selectedId) { return }
            if ($m.Error) { $ui.DetInfo.Text = "Erro ao carregar: $($m.Error)"; return }
            $script:det = $m
            $ui.DetTitle.Text = $m.Title
            $ui.DetInfo.Text = $m.Info
            $subs = @($m.Subs)
            if ($subs.Count -gt 0) {
                $names = ($subs | ForEach-Object { [IO.Path]::GetFileName($_.Name) } | Select-Object -First 6) -join ', '
                $ui.DetSubs.Text = "$($subs.Count) legenda(s) disponível(is): $names"
            } else {
                $ui.DetSubs.Text = if ($m.Src -eq 'yt') { 'A legenda em português vem junto com o filme, quando o vídeo tiver uma.' } elseif ($script:Os.ApiKey) { 'Sem legenda no acervo: a legenda em português será buscada no OpenSubtitles.' } else { 'Sem legenda no acervo. Configure o OpenSubtitles em Configurações para baixar uma em português.' }
            }
            if (-not $m.Torrent -and $m.Src -ne 'yt') { $ui.DetSubs.Text += "`nSem arquivo .torrent para este título." }
            $ui.DetDesc.Text = $m.Desc
            Update-DetButtons
        }
    }
}

# Barra de status: a barrinha só aparece quando algo está acontecendo, e os avisos somem sozinhos
$script:statusAt = Get-Date
$script:statusTick = 0
try {
    $dpd = [System.ComponentModel.DependencyPropertyDescriptor]::FromProperty([System.Windows.Controls.TextBlock]::TextProperty, [System.Windows.Controls.TextBlock])
    $dpd.AddValueChanged($ui.StatusText, [EventHandler]{ $script:statusAt = Get-Date })
} catch {}
function Update-StatusBar {
    $active = (Is-Downloading) -or $ui.Progress.IsIndeterminate -or $script:busy
    $ui.Progress.Visibility = if ($active) { 'Visible' } else { 'Collapsed' }
    $ui.CancelBtn.Visibility = if ($ui.CancelBtn.IsEnabled) { 'Visible' } else { 'Collapsed' }
    if (-not $active -and $ui.StatusText.Text -ne 'Pronto.' -and ((Get-Date) - $script:statusAt).TotalSeconds -gt 12) { $ui.StatusText.Text = 'Pronto.' }
    try { Test-ScheduleDue } catch {}
    if (($script:statusTick % 16) -eq 0) { try { [void](Process-Inbox) } catch {} }
}
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(120)
$timer.Add_Tick({
    if ((++$script:statusTick % 4) -eq 0) { try { Update-StatusBar } catch {} }
    try {
        if ($ui.Player.Source -and $ui.Player.NaturalDuration.HasTimeSpan) {
            $tot = $ui.Player.NaturalDuration.TimeSpan.TotalSeconds
            $ui.TutSlider.Maximum = $tot
            if (-not $script:tutDrag) { $ui.TutSlider.Value = $ui.Player.Position.TotalSeconds }
            $ui.TutTime.Text = (Format-Time $ui.TutSlider.Value) + ' / ' + (Format-Time $tot)
        }
    } catch {}
    try { if ($script:showEvent -and $script:showEvent.WaitOne(0)) { Show-Main; try { [void](Process-Inbox) } catch {} } } catch {}
    $msg = $null
    while ($sync.Queue.TryDequeue([ref]$msg)) {
        try { Handle-Msg $msg } catch { Write-LogFile "Erro ao tratar mensagem '$($msg.T)': $($_.Exception.Message) (linha $($_.InvocationInfo.ScriptLineNumber))" }
    }
    for ($i = $script:jobs.Count - 1; $i -ge 0; $i--) {
        $j = $script:jobs[$i]
        if ($j.H.IsCompleted) {
            try { [void]$j.PS.EndInvoke($j.H) } catch { Add-Log "Erro interno: $($_.Exception.Message)" }
            foreach ($e in $j.PS.Streams.Error) { Add-Log "Erro interno: $e" }
            $j.PS.Dispose(); $j.RS.Dispose()
            $script:jobs.RemoveAt($i)
            if ($j.Kind -eq 'xfer' -and $script:sending) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { try { Handle-Msg $msg } catch {} }
                if ($script:sending) { Handle-XDone @{ T = 'xdone'; Ok = $false; Msg = 'Erro inesperado no envio. Veja os detalhes técnicos.' } }
            }
            if ($j.Kind -eq 'bookdl' -and $script:bookBusy) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { try { Handle-Msg $msg } catch {} }
                if ($script:bookBusy) { Handle-BookDl @{ T = 'bookdl'; Ok = $false; Msg = 'erro inesperado. Veja os detalhes técnicos.' } }
            }
            if ($j.Kind -eq 'conv' -and $script:convBusy) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { try { Handle-Msg $msg } catch {} }
                if ($script:convBusy) { Handle-ConvDone @{ T = 'convdone'; Res = @(); Cancel = $false } ; $ui.ConvStatus.Text = '⚠  Erro inesperado na conversão. Veja os detalhes técnicos.' }
            }
            if ($j.Kind -eq 'pdfop' -and $script:pdfBusy) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { try { Handle-Msg $msg } catch {} }
                if ($script:pdfBusy) { Handle-PdfDone @{ T = 'pdfdone'; Ok = $false; Msg = 'erro inesperado. Veja os detalhes técnicos.' } }
            }
            if ($j.Kind -eq 'q' -and $script:running.ContainsKey([int]$j.Jid)) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { Handle-Msg $msg }
                if ($script:running.ContainsKey([int]$j.Jid)) { Finish-QueueItem @{ T = 'done'; Q = $true; J = [int]$j.Jid; Ok = $false; Msg = 'Erro inesperado. Veja os detalhes técnicos.'; Files = @() } }
            }
            if ($j.Kind -in @('dl', 'tools') -and ($script:dlRunning -or -not $script:toolsReady)) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { Handle-Msg $msg }
                if ($script:dlRunning -or -not $script:toolsReady) {
                    if ($j.Kind -eq 'dl') { $script:dlRunning = $false }
                    if ($j.Kind -eq 'tools') { $script:toolsReady = $true }
                    Set-Busy $false; $ui.Progress.IsIndeterminate = $false; $ui.StatusText.Text = '⚠  Erro inesperado. Veja os detalhes técnicos.'
                    Pump-Queue
                }
            }
        }
    }
})

