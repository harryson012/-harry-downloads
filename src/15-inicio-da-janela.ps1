# ---------- Início ----------
$ui.UpdateText.Text = "Versão instalada: $AppVersion. O programa procura versões novas pela internet e se atualiza sozinho."
$script:updateChecked = $false
$win.Add_ContentRendered({
    if (-not $script:openMs) {
        $script:openMs = $script:t0.ElapsedMilliseconds
        Signal-Opened
        Write-LogFile "Janela aberta em $($script:openMs) ms (partes internas: $($script:typesFrom) em $($script:tTypes) ms; janela montada em $($script:tXaml) ms)."
    }
    if ($script:updateChecked) { return }
    $script:updateChecked = $true
    try { Ensure-Tutorials } catch {}
    try { Load-Tutorials } catch {}
    try { [void](Process-Inbox) } catch {}
    try { [void](Offer-Update) } catch {}
    try {
        if (-not $script:hadConfig -and -not $script:Cfg.Wizard -and -not $SelfTest -and -not $Tray) { Show-Wizard }
    } catch { Write-LogFile "Assistente: $($_.Exception.Message)" }
    try {
        if ($script:Cfg.LastSeen -ne $AppVersion) {
            $show = $script:hadConfig -and ((-not $script:Cfg.LastSeen) -or ([version]$script:Cfg.LastSeen -lt [version]$AppVersion))
            $prev = $script:Cfg.LastSeen
            $script:Cfg.LastSeen = $AppVersion
            Save-Config
            if ($show) { Show-Novidades $(if ($prev) { $prev } else { '1.5.7' }) }
        }
    } catch {}
})
$ui.AboutText.Text = "Harry Downloads $AppVersion`nBaixa vídeos e músicas do YouTube, Instagram, TikTok, Twitter/X, Facebook, SoundCloud, Twitch, Vimeo e Spotify, e filmes livres do Internet Archive e da Blender.`nThis product uses the TMDB API but is not endorsed or certified by TMDB. Disponibilidade em streaming: JustWatch.`nUse apenas para conteúdo que você tem o direito de baixar."
Update-FolderUi
Apply-Theme
$win.Add_SourceInitialized({ Set-TitleBarDark $script:isDark })
Load-History
$ui.OsKeyBox.Text = $script:Os.ApiKey
$ui.TmdbKeyBox.Text = $script:Tmdb
$ui.OsUserBox.Text = $script:Os.User
$ui.OsPassBox.Password = $script:Os.Pass
Update-UrlUi
Set-Busy $true
$ui.Progress.IsIndeterminate = $true
$ui.StatusText.Text = 'Preparando as ferramentas (na primeira vez pode levar alguns minutos)...'
$denoLast = [datetime]::MinValue
try { if ($script:Cfg.DenoUpd) { $denoLast = [datetime]::Parse($script:Cfg.DenoUpd) } } catch {}
if (-not $SelfTest) { Start-Bg $JobTools @{ Deno = (((Get-Date) - $denoLast).TotalDays -ge 7) } 'tools' }
Load-Channels
if (-not $SelfTest) { try { [void](Restore-Queue) } catch {} }
if ($script:Cfg.TrayClose -or $Tray) { try { Ensure-Tray } catch {} }
$timer.Start()
$ui.UrlBox.Focus() | Out-Null

if ($SelfTest) {
    # Teste automático (usado na publicação): abre a janela, usa cada parte e fecha
    $script:selfLog = New-Object System.Collections.Generic.List[string]
    $script:selfFail = 0
    function Self-Step([string]$name, [scriptblock]$code) {
        try {
            $ErrorActionPreference = 'Stop'
            & $code
            $script:selfLog.Add("OK    $name")
        } catch {
            $script:selfFail++
            $script:selfLog.Add("FALHA $name :: $($_.Exception.Message) :: linha $($_.InvocationInfo.ScriptLineNumber)")
        }
    }
    $selfTimer = New-Object System.Windows.Threading.DispatcherTimer
    $selfTimer.Interval = [TimeSpan]::FromSeconds(4)
    $selfTimer.Add_Tick({
        $selfTimer.Stop()
        Self-Step 'menu' { foreach ($n in @('NavBooks', 'NavConv', 'NavPdf', 'NavChannels', 'NavMovies', 'NavWatch', 'NavHistory', 'NavTutorials', 'NavSettings', 'NavDownload')) { $ui[$n].IsChecked = $true } }
        Self-Step 'cores e temas' { foreach ($t in @('light', 'dark')) { $script:Cfg.Theme = $t; foreach ($k in $Accents.Keys) { $script:Cfg.Accent = $k; Apply-Theme } }; $script:Cfg.Theme = 'auto'; $script:Cfg.Accent = 'roxo'; Apply-Theme }
        Self-Step 'caixa de cor' { if ($ui.AccentBox.Items.Count -ne 6) { throw 'faltam cores' }; if (-not $ui.AccentBox.Items[1].Cor) { throw 'cor sem valor' }; $ui.AccentBox.SelectedIndex = 2; $ui.AccentBox.SelectedIndex = 0 }
        Self-Step 'downloads ao mesmo tempo' { $ui.ParallelBox.SelectedIndex = 2; $ui.ParallelBox.SelectedIndex = 1 }
        Self-Step 'histórico' {
            $tmp = Join-Path $env:TEMP 'harry-teste.mp3'
            [IO.File]::WriteAllBytes($tmp, [byte[]](1..10))
            Add-History 'Música de teste' 'MP3 • 192 kbps' 'https://www.youtube.com/watch?v=dQw4w9WgXcQ' $tmp $env:TEMP 'mp3' '' '192'
            $ui.HistSearch.Text = 'teste'
            if (@([System.Windows.Data.CollectionViewSource]::GetDefaultView($script:hist)).Count -lt 1) { throw 'a busca escondeu o item' }
            $ui.HistSearch.Text = 'zzzz'
            if (@([System.Windows.Data.CollectionViewSource]::GetDefaultView($script:hist)).Count -ne 0) { throw 'a busca não filtrou' }
            $ui.HistSearch.Text = ''
            foreach ($i in 0..3) { $ui.HistFilter.SelectedIndex = $i }
            $ui.HistFilter.SelectedIndex = 0
        }
        Self-Step 'repetidos' {
            if (-not (Find-Dup 'https://youtu.be/dQw4w9WgXcQ' 'mp3')) { throw 'não achou o repetido' }
            if (Find-Dup 'https://youtu.be/dQw4w9WgXcQ' 'video') { throw 'achou repetido no formato errado' }
        }
        Self-Step 'fila' {
            $it = New-QItem 'https://vimeo.com/76979871' 'video' '720' '192' $false $false $null $null $null 'teste'
            $null = Get-ItemOut $it
            $script:queue.Add($it); $ui.QueueCard.Visibility = 'Visible'
            if (-not (In-Queue 'https://vimeo.com/76979871' 'video')) { throw 'In-Queue falhou' }
            [void]$script:queue.Remove($it)
            Update-QueueStatus; Set-Busy $false
        }
        Self-Step 'canais' {
            $c = [pscustomobject]@{ Url = 'https://www.youtube.com/@teste/videos'; Nome = 'Canal de teste'; Mode = 'video'; Formato = 'Vídeo'; Arquivo = 'teste.txt'; Ultima = ''; UltimaIso = ''; Baixados = 0; Adicionado = '' }
            $script:chans.Add($c); Save-Channels
            $null = Get-ChannelFolder $c
            if ((Normalize-ChannelUrl 'https://www.youtube.com/@abc') -ne 'https://www.youtube.com/@abc/videos') { throw 'Normalize-ChannelUrl' }
            Handle-Chan @{ T = 'chan'; Op = 'check'; Results = @(@{ Url = $c.Url; Ok = $true; New = @(); Name = 'x' }) }
            [void]$script:chans.Remove($c); Save-Channels
        }
        Self-Step 'backup' {
            $f = Join-Path $env:TEMP 'harry-backup-teste.zip'
            Save-Backup $f
            Restore-Backup $f
        }
        Self-Step 'player' {
            $ui.NavHistory.IsChecked = $true
            $ui.HPlayerCard.Visibility = 'Visible'; $ui.HVideoBox.Visibility = 'Visible'
            $ui.HPCloseBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
        }
        Self-Step 'relógio' { Ensure-Tray; Hide-ToTray; if ($win.IsVisible) { throw 'a janela não foi escondida' }; Show-Main }
        Self-Step 'baixar pelo relógio' {
            Quick-Download 'https://vimeo.com/76979871' 'video'
            $q = @($script:queue | Where-Object { $_.Url -eq 'https://vimeo.com/76979871' })
            if ($q.Count -ne 1) { throw 'o link não entrou na fila' }
            [void]$script:queue.Remove($q[0])
            $script:trayClip = 'x'; Set-Clipboard -Value 'https://www.tiktok.com/@a/video/1' -ErrorAction SilentlyContinue
        }
        Self-Step 'abrir com o Windows' { Set-Autostart $true; if (-not (Test-Path (Join-Path ([Environment]::GetFolderPath('Startup')) "$AppName.lnk"))) { throw 'atalho não criado' }; Set-Autostart $false }
        Self-Step 'enviar arquivos (tela)' {
            $ui.NavSend.IsChecked = $true
            $d = Join-Path $env:TEMP 'harry-envio-teste'
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            [IO.File]::WriteAllText((Join-Path $d 'a.txt'), 'teste A')
            [IO.File]::WriteAllText((Join-Path $d 'b.txt'), 'teste B')
            Add-SendPaths @((Join-Path $d 'a.txt'), $d)
            if ($script:sendFiles.Count -ne 2) { throw 'os itens não entraram na lista' }
            if ($ui.SendTotal.Text -notmatch '2 item') { throw "total errado: $($ui.SendTotal.Text)" }
            $ui.SendList.SelectedIndex = 0
            $ui.SendRemoveBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
            if ($script:sendFiles.Count -ne 1) { throw 'remover não funcionou' }
            Handle-XProg @{ T = 'xprog'; V = 40; Sent = 400; Total = 1000; Speed = 100; Eta = 6; S = 'Enviando...' }
            Handle-XDone @{ T = 'xdone'; Ok = $true; Link = 'https://exemplo.com/d/teste'; Name = 'teste.zip'; Size = 1234; Service = 'Gofile'; Time = '' }
            if ($ui.SendResult.Visibility -ne 'Visible') { throw 'o resultado não apareceu' }
            if ($script:sentList.Count -lt 1) { throw 'não entrou na lista de enviados' }
            $null = Get-SendShareText $script:lastSent
            [void]$script:sentList.Remove($script:lastSent); Save-Sent
            $ui.SendClearBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
        }
        Self-Step 'pdf: fotos em PDF, juntar, separar, editar e senha' {
            $ui.NavPdf.IsChecked = $true
            $d = Join-Path $env:TEMP 'harry-pdf-teste'
            if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            $imgs = @()
            foreach ($k in 1..3) {
                $w = if ($k -eq 2) { 800 } else { 600 }; $h = if ($k -eq 2) { 500 } else { 850 }
                $dv = New-Object System.Windows.Media.DrawingVisual
                $dc = $dv.RenderOpen()
                if ($k -ne 3) { $dc.DrawRectangle([System.Windows.Media.Brushes]::White, $null, (New-Object System.Windows.Rect(0, 0, $w, $h))) }
                $dc.DrawRectangle((New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.Color]::FromRgb(108, 77, 246))), $null, (New-Object System.Windows.Rect(40, 40, ($w - 80), ($h - 80))))
                $ft = New-Object System.Windows.Media.FormattedText("Página $k", [Globalization.CultureInfo]::InvariantCulture, [System.Windows.FlowDirection]::LeftToRight, (New-Object System.Windows.Media.Typeface 'Segoe UI'), 80, [System.Windows.Media.Brushes]::White)
                $dc.DrawText($ft, (New-Object System.Windows.Point(80, 120)))
                $dc.Close()
                $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $h, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
                $rtb.Render($dv)
                $enc = if ($k -eq 3) { New-Object System.Windows.Media.Imaging.PngBitmapEncoder } else { New-Object System.Windows.Media.Imaging.JpegBitmapEncoder }
                $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
                $f = Join-Path $d ("foto$k" + $(if ($k -eq 3) { '.png' } else { '.jpg' }))
                $fs = [IO.File]::Create($f); $enc.Save($fs); $fs.Dispose()
                $imgs += $f
            }
            $a = Join-Path $d 'a.pdf'
            [void](Invoke-PdfOp 'images' $imgs $a @{})
            if ((Get-PdfPageCount $a) -ne 3) { throw 'fotos em PDF não deu 3 páginas' }
            [void](Invoke-Qpdf @('--check', $a))
            $b = Join-Path $d 'b.pdf'
            [void](Invoke-PdfOp 'merge' @($a, $a) $b @{})
            if ((Get-PdfPageCount $b) -ne 6) { throw 'juntar não deu 6 páginas' }
            $sp = @(Invoke-PdfOp 'split' @($b) (Join-Path $d 'sep') @{ Mode = 'each' })
            if ($sp.Count -ne 6) { throw "separar deu $($sp.Count) arquivos" }
            $sp3 = @(Invoke-PdfOp 'split' @($b) (Join-Path $d 'sep3') @{ Mode = 'every'; Every = 4 })
            if ($sp3.Count -ne 2) { throw "dividir a cada 4 deu $($sp3.Count) arquivos" }
            $sp2 = @(Invoke-PdfOp 'split' @($b) (Join-Path $d 'sep2') @{ Mode = 'range'; Range = '2-3, 5' })
            if ($sp2.Count -ne 1 -or (Get-PdfPageCount $sp2[0]) -ne 3) { throw 'tirar páginas deu errado' }
            $e = Join-Path $d 'e.pdf'
            [void](Invoke-PdfOp 'pages' @($a) $e @{ Order = '3,1'; Rot = @('90:1') })
            if ((Get-PdfPageCount $e) -ne 2) { throw 'editar não deu 2 páginas' }
            $eth = Join-Path $d 'e-thumbs'
            [void](Save-PdfThumbs $e $eth 200 { param($i, $n, $png) })
            $rd = [IO.File]::OpenRead((Join-Path $eth 'p0001.png')); $fr = [System.Windows.Media.Imaging.BitmapFrame]::Create($rd, 'None', 'OnLoad'); $rd.Dispose()
            if ($fr.PixelWidth -le $fr.PixelHeight) { throw "a página girada não ficou deitada ($($fr.PixelWidth)x$($fr.PixelHeight))" }
            $l = Join-Path $d 'l.pdf'
            [void](Invoke-PdfOp 'lock' @($a) $l @{ Pw = 'abc123' })
            $bloq = $false; try { [void](Get-PdfPageCount $l) } catch { $bloq = $true }
            if (-not $bloq) { throw 'a senha não protegeu o PDF' }
            $aceitou = $true; try { [void](Invoke-PdfOp 'unlock' @($l) (Join-Path $d 'x.pdf') @{ Pw = 'errada' }) } catch { $aceitou = $false }
            if ($aceitou) { throw 'aceitou a senha errada' }
            $u = Join-Path $d 'u.pdf'
            [void](Invoke-PdfOp 'unlock' @($l) $u @{ Pw = 'abc123' })
            if ((Get-PdfPageCount $u) -ne 3) { throw 'tirar a senha falhou' }
            $mx = Join-Path $d 'mx.pdf'
            [void](Invoke-PdfOp 'merge' @($a, $imgs[2], $imgs[0]) $mx @{})
            if ((Get-PdfPageCount $mx) -ne 5) { throw 'juntar PDF com JPG e PNG não deu 5 páginas' }
            $ea = @(Invoke-PdfOp 'imageseach' $imgs $d @{})
            if ($ea.Count -ne 3 -or -not (Test-Path -LiteralPath (Join-Path $d 'foto3.pdf'))) { throw 'um PDF por imagem não funcionou' }
            foreach ($x in $ea) { if ((Get-PdfPageCount $x) -ne 1) { throw "PDF da imagem com páginas erradas: $x" } }
            $script:selfLog.Add("INFO  pdf: 3 fotos viraram $([math]::Round((Get-Item $a).Length / 1KB)) KB")
        }
        Self-Step 'pdf: miniaturas (leitor do Windows)' {
            $th = Join-Path $env:TEMP 'harry-pdf-teste\thumbs'
            $n = Save-PdfThumbs (Join-Path $env:TEMP 'harry-pdf-teste\b.pdf') $th 220 { param($i, $n, $png) }
            if ($n -ne 6 -or @(Get-ChildItem -LiteralPath $th -Filter *.png).Count -ne 6) { throw 'miniaturas incompletas' }
        }
        Self-Step 'pdf: tela de edição' {
            $clique = { param($b) $ui[$b].RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) }
            $ui.PdfModeEdit.IsChecked = $true
            $script:pdfEditSrc = Join-Path $env:TEMP 'harry-pdf-teste\b.pdf'; $ui.PdfEditFile.Text = $script:pdfEditSrc
            $script:pdfSeq++; $script:pdfThumbs = @{}
            Handle-Msg @{ T = 'pdfpages'; Seq = $script:pdfSeq; Ok = $true; Count = 6; Src = $script:pdfEditSrc }
            $th = Join-Path $env:TEMP 'harry-pdf-teste\thumbs'
            foreach ($i in 1..6) { $png = Join-Path $th ('p{0:D4}.png' -f $i); if (Test-Path -LiteralPath $png) { Handle-Msg @{ T = 'pdfthumb'; Seq = $script:pdfSeq; I = $i; File = $png } } }
            if ($script:pdfPages.Count -ne 6) { throw 'as páginas não apareceram' }
            $ui.PdfPages.SelectedIndex = 2
            & $clique 'PdfRotRBtn'
            if ($script:pdfPages[2].Rot -ne 90) { throw 'girar não funcionou' }
            & $clique 'PdfMoveLBtn'
            if ($script:pdfPages[1].N -ne 3) { throw 'mover não funcionou' }
            $o = Get-PdfEditOpt
            if ($o.Order -ne '1,3,2,4,5,6' -or @($o.Rot)[0] -ne '90:2') { throw "opções erradas: $($o.Order) / $($o.Rot)" }
            $ui.PdfPages.SelectedIndex = 5
            & $clique 'PdfDelBtn'
            if ($script:pdfPages.Count -ne 5) { throw 'apagar não funcionou' }
            & $clique 'PdfResetBtn'
            if ($script:pdfPages.Count -ne 6) { throw 'desfazer não funcionou' }
            $ui.PdfPages.SelectedIndex = 1
            Handle-PdfDone @{ T = 'pdfdone'; Ok = $true; Op = 'pages'; Out = (Join-Path $env:TEMP 'harry-pdf-teste\e.pdf'); Files = @() }
            foreach ($mo in @('PdfModeMerge', 'PdfModeSplit', 'PdfModeImg', 'PdfModeLock', 'PdfModeEdit')) { $ui[$mo].IsChecked = $true }
        }
        Self-Step 'visual: rolagem, chaves e barra de status' {
            if (-not $win.Resources.Contains([System.Windows.Controls.Primitives.ScrollBar])) { throw 'estilo da barra de rolagem não carregou' }
            $old = @($ui.Progress.IsIndeterminate, $script:busy)
            $ui.Progress.IsIndeterminate = $false; $script:busy = $false
            Update-StatusBar
            if ($ui.Progress.Visibility -ne 'Collapsed') { throw 'a barrinha não sumiu parada' }
            $ui.StatusText.Text = 'aviso de teste'; $script:statusAt = (Get-Date).AddSeconds(-30)
            Update-StatusBar
            if ($ui.StatusText.Text -ne 'Pronto.') { throw 'o aviso não sumiu sozinho' }
            $ui.Progress.IsIndeterminate = $old[0]; $script:busy = $old[1]
            Update-StatusBar
        }
        Self-Step 'agendar a fila' {
            $t = Get-SchedTime '7h30'; if (-not $t -or $t.ToString('HH:mm') -ne '07:30') { throw "7h30 virou $t" }
            if (Get-SchedTime '25:00') { throw 'aceitou 25:00' }
            if ((Get-SchedTime '7').ToString('HH:mm') -ne '07:00') { throw '7 não virou 07:00' }
            $ui.NavDownload.IsChecked = $true
            $ui.SchedTime.Text = '3:15'
            $ui.SchedChk.IsChecked = $true
            if (-not $script:schedAt -or $script:schedAt -le (Get-Date)) { throw 'não agendou' }
            if ($ui.SchedTime.Text -ne '03:15') { throw "horário não ficou 03:15: $($ui.SchedTime.Text)" }
            if ("$($ui.DownloadBtn.Content)" -ne 'Adicionar à fila') { throw "botão: $($ui.DownloadBtn.Content)" }
            $script:schedAt = (Get-Date).AddSeconds(-1)
            Test-ScheduleDue
            if ($script:schedAt -or $ui.SchedChk.IsChecked) { throw 'não começou na hora' }
            if ("$($ui.DownloadBtn.Content)" -ne 'Baixar agora') { throw "botão depois: $($ui.DownloadBtn.Content)" }
        }
        Self-Step 'conversor de vídeo e áudio' {
            if (-not (Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe'))) { Ensure-Tools }
            $d = Join-Path $env:TEMP 'harry-conv-teste'
            if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            $src = Join-Path $d 'vídeo de teste.mkv'
            $p = Start-Process -FilePath (Join-Path $Tools 'ffmpeg.exe') -ArgumentList @('-y', '-f', 'lavfi', '-i', 'testsrc=duration=3:size=320x240:rate=15', '-f', 'lavfi', '-i', 'sine=frequency=440:duration=3', '-shortest', '-c:v', 'libx264', '-c:a', 'aac', "`"$src`"") -WindowStyle Hidden -PassThru -Wait
            if (-not (Test-Path -LiteralPath $src)) { throw 'não consegui criar o vídeo de teste' }
            $pcts = New-Object System.Collections.Generic.List[int]
            foreach ($fmt in @('mp4', 'mp3', 'm4a', 'wav')) {
                $out = Join-Path $d "saida.$fmt"
                Convert-Media $src $out $fmt 192 $null { param($x) $pcts.Add($x) }
                if (-not (Test-Path -LiteralPath $out) -or (Get-Item -LiteralPath $out).Length -lt 1000) { throw "não converteu para $fmt" }
            }
            $sec = Get-MediaSeconds (Join-Path $d 'saida.mp3')
            if ($sec -lt 2 -or $sec -gt 4) { throw "duração do MP3 estranha: $sec" }
            $falhou = $false; try { Convert-Media (Join-Path $d 'saida.mp3') (Join-Path $d 'x.mp3') 'mp3' 192 @{ Cancel = $true; Proc = $null } $null } catch { $falhou = $true }
            if (-not $falhou) { throw 'cancelar não funcionou' }
            $script:selfLog.Add("INFO  conversor: $($pcts.Count) avisos de andamento")
            # Diminuir: vídeo "pesado" (com chuvisco) de ~3 MB para 1 MB
            $pesado = Join-Path $d 'pesado.mp4'
            [void](Start-Process -FilePath (Join-Path $Tools 'ffmpeg.exe') -ArgumentList @('-y', '-f', 'lavfi', '-i', 'testsrc2=size=1280x720:rate=30,noise=alls=60:allf=t', '-f', 'lavfi', '-i', 'sine=frequency=330:duration=8', '-t', '8', '-c:v', 'libx264', '-b:v', '4M', '-c:a', 'aac', "`"$pesado`"") -WindowStyle Hidden -PassThru -Wait)
            $antes = (Get-Item -LiteralPath $pesado).Length
            if ($antes -lt 2MB) { throw "vídeo de teste ficou pequeno demais ($antes)" }
            $menor = Join-Path $d 'pesado (menor).mp4'
            $pc2 = New-Object System.Collections.Generic.List[int]
            $tam = Compress-Video $pesado $menor 1 $null { param($x) $pc2.Add($x) }
            if ($tam -gt 1MB -or (Get-Item -LiteralPath $menor).Length -gt 1MB) { throw "não ficou abaixo de 1 MB: $tam" }
            if ($tam -lt 300KB) { throw "ficou pequeno demais: $tam" }
            if ((Get-MediaSeconds $menor) -lt 7) { throw 'o vídeo diminuído ficou curto' }
            if (($pc2 | Measure-Object -Maximum).Maximum -lt 60) { throw 'o andamento não passou da metade' }
            $longo = $false; try { [void](Compress-Video $pesado (Join-Path $d 'x.mp4') 0.05 $null $null) } catch { $longo = "$_" -match 'longo demais' }
            if (-not $longo) { throw 'não avisou que não cabe' }
            $script:selfLog.Add("INFO  diminuir: $([math]::Round($antes / 1KB)) KB -> $([math]::Round($tam / 1KB)) KB")
            $ui.NavConv.IsChecked = $true
            $txt = Join-Path $d 'nota.txt'; [IO.File]::WriteAllText($txt, 'x')
            Add-ConvFiles @($src, $txt, (Join-Path $d 'saida.mp3'))
            if ($script:convItems.Count -ne 2) { throw "lista do conversor com $($script:convItems.Count) itens" }
            $ui.ConvSmall.IsChecked = $true
            if ($ui.ConvSizeRow.Visibility -ne 'Visible') { throw 'tamanho máximo não apareceu' }
            $ui.ConvSize.SelectedIndex = 4; $ui.ConvSizeMB.Text = '7,5'
            if ((Get-ConvSizeMB) -ne 7.5) { throw "tamanho digitado: $(Get-ConvSizeMB)" }
            $ui.ConvSize.SelectedIndex = 1
            if ((Get-ConvSizeMB) -ne 25) { throw 'tamanho do Gmail errado' }
            $ui.ConvSize.SelectedIndex = 0
            $ui.ConvMp3.IsChecked = $true
            if ($ui.ConvBrRow.Visibility -ne 'Visible') { throw 'qualidade do MP3 não apareceu' }
            Set-ConvBusy $true
            Handle-Msg @{ T = 'convprog'; I = 1; N = 2; Path = $src; Pct = 50; Name = 'vídeo de teste.mkv' }
            if ([int]$ui.ConvProgress.Value -ne 25) { throw "andamento: $($ui.ConvProgress.Value)" }
            Handle-Msg @{ T = 'convdone'; Res = @(@{ In = $src; Out = (Join-Path $d 'saida.mp3'); Ok = $true }); Cancel = $false }
            if ($ui.ConvOpenBtn.Visibility -ne 'Visible') { throw 'botão de abrir não apareceu' }
            $ui.ConvMp4.IsChecked = $true
        }
        Self-Step 'pdf: numerar, marca d''água e PDF em imagens' {
            $d = Join-Path $env:TEMP 'harry-pdf-teste'
            $b = Join-Path $d 'b.pdf'
            $o = Join-Path $d 'numerado.pdf'
            [void](Invoke-PdfOp 'stamp' @($b) $o @{ Numbers = $true; Start = 2; Format = 'de'; Pos = 'center'; Mark = 'CONFIDENCIAL ÇÃO' })
            if ((Get-PdfPageCount $o) -ne 6) { throw 'número de páginas mudou' }
            [void](Invoke-Qpdf @('--check', $o))
            $t1 = Join-Path $d 'th-orig'; $t2 = Join-Path $d 'th-num'
            [void](Save-PdfThumbs $b $t1 120 { param($i, $n, $png) })
            [void](Save-PdfThumbs $o $t2 120 { param($i, $n, $png) })
            foreach ($i in 1..2) {
                $h1 = (Get-FileHash -LiteralPath (Join-Path $t1 ('p{0:D4}.png' -f $i))).Hash
                $h2 = (Get-FileHash -LiteralPath (Join-Path $t2 ('p{0:D4}.png' -f $i))).Hash
                if ($h1 -eq $h2) { throw "a página $i ficou igual (nada foi desenhado)" }
            }
            $o2 = Join-Path $d 'so-numero.pdf'
            [void](Invoke-PdfOp 'stamp' @($b) $o2 @{ Numbers = $true; Start = 1; Format = 'num'; Pos = 'topright'; Mark = $null })
            if ((Get-PdfPageCount $o2) -ne 6) { throw 'só número: páginas erradas' }
            $im = @(Invoke-PdfOp 'toimages' @($b) (Join-Path $d 'imgs-jpg') @{ Fmt = 'jpg'; Dpi = 150 })
            if ($im.Count -ne 6 -or -not ($im[0] -like '*.jpg')) { throw "PDF em JPG deu $($im.Count)" }
            $rd = [IO.File]::OpenRead($im[0]); $fr = [System.Windows.Media.Imaging.BitmapFrame]::Create($rd, 'None', 'OnLoad'); $rd.Dispose()
            if ($fr.PixelWidth -lt 1100 -or $fr.PixelWidth -gt 1350) { throw "150 DPI deu largura $($fr.PixelWidth)" }
            $im2 = @(Invoke-PdfOp 'toimages' @($b) (Join-Path $d 'imgs-png') @{ Fmt = 'png'; Dpi = 96 })
            if ($im2.Count -ne 6 -or -not ($im2[5] -like '*.png')) { throw 'PDF em PNG falhou' }
            $ui.NavPdf.IsChecked = $true; $ui.PdfModeStamp.IsChecked = $true; Set-StampFile $b
            $ui.PdfMarkChk.IsChecked = $true
            $op = Get-StampOpt
            if (-not $op.Numbers -or $op.Mark -ne 'CONFIDENCIAL') { throw 'opções da tela erradas' }
            $ui.PdfMarkChk.IsChecked = $false
        }
        Self-Step 'livros grátis (tela)' {
            $ui.NavBooks.IsChecked = $true
            $script:bookSeq++
            Handle-Msg @{ T = 'books'; Seq = $script:bookSeq; Ok = $true; Errs = @(); Items = @(
                @{ Src = 'Project Gutenberg'; Id = '55752'; Title = 'Dom Casmurro'; Author = 'Machado de Assis'; Year = ''; Lang = 'pt'; Cover = ''; Epub = 'https://exemplo/x.epub'; Txt = 'https://exemplo/x.txt'; Pdf = ''; Page = 'https://www.gutenberg.org/ebooks/55752' },
                @{ Src = 'Internet Archive'; Id = 'teste'; Ia = @('teste'); Title = 'Livro de teste'; Author = 'Autor'; Year = '1900'; Lang = 'por'; Cover = ''; Epub = ''; Txt = ''; Pdf = ''; Page = 'https://openlibrary.org/works/OL1W'; Checked = $true }) }
            if ($script:bookItems.Count -ne 2) { throw 'os resultados não apareceram' }
            $ui.BookList.SelectedIndex = 0
            if ($ui.BookEpubBtn.Visibility -ne 'Visible' -or $ui.BookPdfBtn.Visibility -ne 'Collapsed') { throw 'botões do livro errados' }
            $ui.BookList.SelectedIndex = 1
            Handle-Msg @{ T = 'bookfiles'; Key = 'teste'; Files = @{ Id = 'teste'; Pdf = 'https://exemplo/x.pdf'; Epub = ''; Txt = '' } }
            if ($ui.BookPdfBtn.Visibility -ne 'Visible' -or $ui.BookEpubBtn.Visibility -ne 'Collapsed') { throw 'formatos do Internet Archive não apareceram' }
            $ui.BookList.SelectedIndex = 0
        }
        if ($env:HARRY_NETTEST -ne '1') {
            Self-Step 'livros grátis (busca de verdade)' {
                $r = Find-Books 'machado de assis' $true
                $g = @($r.Items | Where-Object { $_.Src -eq 'Project Gutenberg' -and $_.Epub })
                $a = @($r.Items | Where-Object { $_.Src -eq 'Internet Archive' })
                $script:selfLog.Add("INFO  livros: Gutenberg $($g.Count), Internet Archive $($a.Count), avisos: $(@($r.Errs) -join ' | ')")
                $env:HARRY_NO_GUTENDEX = '1'
                try { $rb = Find-Books 'dom casmurro' $true } finally { Remove-Item Env:HARRY_NO_GUTENDEX -ErrorAction SilentlyContinue }
                $gb = @($rb.Items | Where-Object { $_.Src -eq 'Project Gutenberg' })
                $script:selfLog.Add("INFO  livros (plano B do Gutenberg): $($gb.Count) resultado(s); primeiro: $(if ($gb) { "$($gb[0].Title) / $($gb[0].Author) / $($gb[0].Id)" }); avisos: $(@($rb.Errs) -join ' | ')")
                if ($g.Count + $a.Count -lt 1) { throw "a busca não achou nada ($(@($r.Errs) -join ' | '))" }
                $d = Join-Path $env:TEMP 'harry-livros-teste'
                New-Item -ItemType Directory -Force -Path $d | Out-Null
                if ($g.Count -gt 0) {
                    $dest = Join-Path $d 'livro.epub'
                    $recusou = $false
                    try { Save-Book $g[0].Epub $dest }
                    catch {
                        # O Project Gutenberg costuma recusar computadores de servidores (como o do teste); em casa funciona
                        if ("$($_.Exception.Message)" -match '\((403|429|503)\)') { $recusou = $true; $script:selfLog.Add("INFO  livros: o Gutenberg recusou o computador de teste ($($_.Exception.Message))") } else { throw }
                    }
                    if (-not $recusou) {
                        $bytes = [IO.File]::ReadAllBytes($dest)
                        if ($bytes.Length -lt 10000 -or $bytes[0] -ne 0x50 -or $bytes[1] -ne 0x4B) { throw "o EPUB não veio certo ($($bytes.Length) bytes)" }
                        $script:selfLog.Add("INFO  livros: baixou do Gutenberg '$($g[0].Title)' ($([math]::Round($bytes.Length / 1KB)) KB)")
                    }
                }
                if ($a.Count -gt 0) {
                    $f = $null
                    foreach ($x in ($a | Select-Object -First 4)) { $f = Get-IaBookFiles $x.Ia; if ($f) { break } }
                    if (-not $f) { throw 'nenhum dos livros do Internet Archive tinha arquivo liberado' }
                    $script:selfLog.Add("INFO  livros: Internet Archive: PDF=$([bool]$f.Pdf) EPUB=$([bool]$f.Epub) TXT=$([bool]$f.Txt)")
                    if ($f.Txt) {
                        $dt = Join-Path $d 'livro.txt'
                        try {
                            Save-Book $f.Txt $dt
                            $script:selfLog.Add("INFO  livros: baixou do Internet Archive o texto ($([math]::Round((Get-Item $dt).Length / 1KB)) KB)")
                        } catch {
                            if ("$($_.Exception.Message)" -match '\((403|429|503)\)') { $script:selfLog.Add("INFO  livros: o Internet Archive recusou agora ($($_.Exception.Message))") } else { throw }
                        }
                    }
                }
            }
        }
        Self-Step 'Word em PDF' {
            $d = Join-Path $env:TEMP 'harry-word-teste'
            if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            # Um .docx de verdade, montado à mão (duas páginas, com acentos)
            Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
            $docx = Join-Path $d 'Relatório de teste.docx'
            $z = [IO.Compression.ZipFile]::Open($docx, 'Create')
            $put = { param($n, $t) $e = $z.CreateEntry($n); $sw = New-Object IO.StreamWriter($e.Open(), (New-Object Text.UTF8Encoding $false)); $sw.Write($t); $sw.Dispose() }
            & $put '[Content_Types].xml' '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>'
            & $put '_rels/.rels' '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>'
            & $put 'word/document.xml' '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body><w:p><w:r><w:rPr><w:b/><w:sz w:val="40"/></w:rPr><w:t>Relatório de teste</w:t></w:r></w:p><w:p><w:r><w:t>Olá! Acentuação: ação, coração, pão.</w:t></w:r></w:p><w:p><w:r><w:br w:type="page"/></w:r></w:p><w:p><w:r><w:t>Segunda página.</w:t></w:r></w:p></w:body></w:document>'
            $z.Dispose()
            $ui.NavPdf.IsChecked = $true; $ui.PdfModeWord.IsChecked = $true
            [void](Add-PdfListFiles $script:pdfDocs @($docx, (Join-Path $env:TEMP 'harry-pdf-teste\a.pdf')) $PdfDocExt)
            if ($script:pdfDocs.Count -ne 1) { throw 'a lista aceitou o que não é documento' }
            $eng = Get-WordEngine
            if (-not $eng) {
                if ($ui.PdfWordGetLoBtn.Visibility -ne 'Visible') { throw 'não ofereceu baixar o LibreOffice' }
                $script:selfLog.Add('INFO  Word em PDF: sem Word nem LibreOffice neste computador (teste da conversão pulado)')
            } else {
                $out = @(Invoke-PdfOp 'word' @($docx) $d @{})
                if ($out.Count -ne 1 -or -not (Test-Path -LiteralPath $out[0])) { throw 'não criou o PDF' }
                $np = Get-PdfPageCount $out[0]
                if ($np -ne 2) { throw "o PDF saiu com $np página(s), esperava 2" }
                $out2 = @(Invoke-PdfOp 'word' @($docx) $d @{})
                if ([IO.Path]::GetFileName($out2[0]) -ne 'Relatório de teste (2).pdf') { throw "não evitou sobrescrever: $($out2[0])" }
                $script:selfLog.Add("INFO  Word em PDF com $($eng.Name): $np páginas, $([math]::Round((Get-Item $out[0]).Length / 1KB)) KB")
            }
            $script:pdfDocs.Clear()
        }
        Self-Step 'menu do botão direito e pedidos' {
            Set-ContextMenu $true
            $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes\SystemFileAssociations\.pdf\shell\HarryDownloads')
            if (-not $k -or $k.GetValue('ExtendedSubCommandsKey') -ne 'HarryDownloads.Menu.pdf') { throw 'menu do PDF não foi criado' }
            $k.Close()
            $c = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes\HarryDownloads.Menu.media\shell\01_converter\command')
            if (-not $c -or "$($c.GetValue(''))" -notmatch '-Acao converter -Arquivo "%1"') { throw "comando errado: $(if ($c) { $c.GetValue('') })" }
            $c.Close()
            $d = Join-Path $env:TEMP 'harry-pdf-teste'
            $script:pdfMerge.Clear(); $script:convItems.Clear()
            New-Item -ItemType Directory -Force -Path $InboxDir | Out-Null
            $k2 = 0
            foreach ($par in @(@('pdf-juntar', (Join-Path $d 'a.pdf')), @('pdf-juntar', (Join-Path $d 'b.pdf')), @('converter', (Join-Path $env:TEMP 'harry-conv-teste\saida.mp3')))) {
                $k2++; [IO.File]::WriteAllLines((Join-Path $InboxDir "teste$k2.txt"), [string[]]$par, (New-Object Text.UTF8Encoding $false))
            }
            if (-not (Process-Inbox)) { throw 'não leu os pedidos' }
            if ($script:pdfMerge.Count -ne 2) { throw "juntar recebeu $($script:pdfMerge.Count)" }
            if ($script:convItems.Count -ne 1 -or -not $ui.NavConv.IsChecked) { throw 'converter não recebeu o arquivo' }
            if (@(Get-ChildItem -LiteralPath $InboxDir -Filter *.txt).Count) { throw 'os pedidos não foram apagados' }
            Set-ContextMenu $false
            if ([Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes\SystemFileAssociations\.pdf\shell\HarryDownloads')) { throw 'o menu não saiu' }
            $script:pdfMerge.Clear(); $script:convItems.Clear()
        }
        Self-Step 'busca rápida (Ctrl+K)' {
            Show-Palette
            if ($ui.Palette.Visibility -ne 'Visible') { throw 'não abriu' }
            $ui.PaletteBox.Text = 'juntar pdf'
            if (@($ui.PaletteList.ItemsSource)[0].Nome -ne 'Juntar PDFs') { throw "primeiro resultado: $(@($ui.PaletteList.ItemsSource)[0].Nome)" }
            $ui.PaletteBox.Text = 'marca dagua'
            if (@($ui.PaletteList.ItemsSource).Count -lt 1) { throw 'não achou marca d''água sem acento' }
            $ui.PaletteBox.Text = 'mp3'
            if (-not (@($ui.PaletteList.ItemsSource) | Where-Object { $_.Nome -eq 'Extrair o áudio em MP3' })) { throw 'não achou MP3' }
            $ui.PaletteBox.Text = 'xyzxyz'
            if ($ui.PaletteEmpty.Visibility -ne 'Visible') { throw 'não avisou que não achou' }
            $ui.PaletteBox.Text = 'juntar'
            Invoke-PaletteItem $ui.PaletteList.SelectedItem
            if ($ui.Palette.Visibility -ne 'Collapsed' -or -not $ui.NavPdf.IsChecked -or -not $ui.PdfModeMerge.IsChecked) { throw 'não abriu Juntar PDFs' }
            foreach ($it in $PaletteItems) { if (-not $it.A) { throw "item sem ação: $($it.Nome)" } }
        }
        Self-Step 'canva' {
            $f = Join-Path $env:TEMP 'harry-canva-teste.mp3'
            [IO.File]::WriteAllBytes($f, [byte[]](1..20))
            $script:Cfg.CanvaTip = $true
            $h = [pscustomobject]@{ Arquivo = $f; Titulo = 't' }
            $script:canvaOpened = $null
            function Open-InCanva([string]$x) { $script:canvaOpened = $x }
            Use-InCanva $h
            if ($script:canvaOpened -ne $f) { throw 'não abriu o Canva para MP3' }
            Remove-Item Function:\Open-InCanva
        }
        Self-Step 'prévia do envio' {
            $ui.NavSend.IsChecked = $true
            $img = Join-Path $env:TEMP 'harry-previa-teste.png'
            $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap(60, 40, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
            $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
            $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
            $fs = [IO.File]::Create($img); $enc.Save($fs); $fs.Dispose()
            Add-SendPaths @($img)
            $ui.SendList.SelectedIndex = 0
            if (-not $ui.SendThumb.Source) { throw 'a prévia da imagem não apareceu' }
            $script:sendFiles.Clear(); Update-SendTotal
        }
        Self-Step 'relato no GitHub' {
            $u = Get-GitHubReportUrl
            if ($u -notmatch '^https://github\.com/.+/issues/new\?title=') { throw "endereço errado: $u" }
            if ($env:USERNAME -and $u.Contains([Uri]::EscapeDataString($env:USERNAME))) { throw 'o nome do usuário apareceu no relato' }
        }
        Self-Step 'perfis de um clique' {
            $ui.NavDownload.IsChecked = $true
            $ui.UrlBox.Text = ''
            Apply-Profile 'carro'
            if (-not $ui.OptMp3.IsChecked -or $ui.BitrateBox.SelectedIndex -ne 0) { throw 'perfil carro errado' }
            Apply-Profile 'whats'
            if (-not $ui.OptVideo.IsChecked -or $ui.QualityBox.SelectedIndex -ne 3) { throw 'perfil WhatsApp errado' }
            Apply-Profile 'melhor'
        }
        Self-Step 'fila salva' {
            $env:HARRY_QUEUETEST = '1'
            $it = New-QItem 'https://vimeo.com/76979871' 'mp3' '' '192' $false $false $null $null $null 'fila teste'
            $script:queue.Add($it)
            Save-Queue
            if (-not (Test-Path -LiteralPath $QueuePath)) { throw 'fila.json não foi criado' }
            [void]$script:queue.Remove($it)
            $n = Restore-Queue
            if ($n -ne 1) { throw "retomou $n itens" }
            $volta = @($script:queue | Where-Object { $_.Url -eq 'https://vimeo.com/76979871' })
            foreach ($v in $volta) { [void]$script:queue.Remove($v) }
            Save-Queue
            if (Test-Path -LiteralPath $QueuePath) { throw 'fila.json não foi apagado com a fila vazia' }
            $env:HARRY_QUEUETEST = ''
        }
        Self-Step 'assistente' {
            $st = New-Wizard
            $st.WzNext.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
            if ($st.Page -ne 2) { throw 'não foi para o passo 2' }
            $st.WzColors.Children[1].RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
            if ($script:Cfg.Accent -ne 'azul') { throw 'a cor não mudou' }
            $st.WzNext.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
            if ($st.Page -ne 3) { throw 'não foi para o passo 3' }
            $st.Win.Close()
            $script:Cfg.Accent = 'roxo'; Apply-Theme
        }
        Self-Step 'painel do dono' {
            Set-OwnerTab $true
            Handle-OwnerStats @{ T = 'own'; Ok = $true; Lista = @(@{ Versao = 'v1.0.0'; Data = '2026-12-01T10:00:00Z'; Zip = 7; Exe = 3 }, @{ Versao = 'v0.9.0'; Data = '2026-11-30T10:00:00Z'; Zip = 5; Exe = 2 }) }
            if ($ui.OwnDevices.Text -ne '7' -or $ui.OwnInstalls.Text -ne '5' -or $ui.OwnUpdates.Text -ne '12') { throw "números errados: $($ui.OwnDevices.Text)/$($ui.OwnInstalls.Text)/$($ui.OwnUpdates.Text)" }
            Set-OwnerTab $false
        }
        Self-Step 'tempo de abertura' { $script:selfLog.Add("INFO  janela aberta em $($script:openMs) ms (partes internas: $($script:typesFrom) em $($script:tTypes) ms; janela montada em $($script:tXaml) ms)") }
        Self-Step 'fotos da tela' {
            $dir = Join-Path $env:TEMP 'harry-capturas'
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            $paineis = @(@('NavDownload', '1-baixar'), @('NavMovies', '2-filmes'), @('NavChannels', '3-canais'), @('NavSend', '4-enviar'), @('NavBooks', '2b-livros'), @('NavPdf', '4b-pdf'), @('NavConv', '4c-converter'), @('NavWatch', '5-onde-assistir'), @('NavHistory', '6-historico'), @('NavTutorials', '7-tutoriais'), @('NavSettings', '8-configuracoes'), @('NavOwner', '9-painel-do-dono'))
            $ui.NavOwner.Visibility = 'Visible'
            Handle-OwnerStats @{ T = 'own'; Ok = $true; Lista = @(@{ Versao = 'v1.10.0'; Data = '2026-12-01T10:00:00Z'; Zip = 14; Exe = 6 }, @{ Versao = 'v1.9.0'; Data = '2026-12-01T09:00:00Z'; Zip = 22; Exe = 9 }, @{ Versao = 'v1.8.5'; Data = '2026-11-30T10:00:00Z'; Zip = 19; Exe = 4 }) }
            try { $ui.OwnList.SelectedIndex = 1 } catch {}
            try { $ui.TutList.SelectedIndex = 2 } catch {}
            try { $ui.HistList.SelectedIndex = 0 } catch {}
            # Fila com dois cartões para a foto
            $thumbFoto = Join-Path $env:TEMP 'harry-pdf-teste\thumbs\p0002.png'
            $qa = New-QItem 'https://www.youtube.com/watch?v=foto1' 'video' '1080' '192' $false $false $null $null $null 'Vídeo de exemplo: como fazer pão caseiro'
            $qa.State = 'done'; $qa.Status = 'Concluído'; $qa.Percent = 100; if (Test-Path -LiteralPath $thumbFoto) { $qa.Thumb = $thumbFoto }
            $qb = New-QItem 'https://www.youtube.com/watch?v=foto2' 'mp3' '' '320' $false $false $null $null $null 'Podcast semanal: episódio 42'
            $qb.Status = 'Agendado para 02:00'; $qb.Percent = 0
            $script:queue.Add($qa); $script:queue.Add($qb); $ui.QueueCard.Visibility = 'Visible'
            $ui.Progress.IsIndeterminate = $false; $script:busy = $false; $ui.StatusText.Text = 'Pronto.'; Update-StatusBar
            foreach ($tema in @('light', 'dark')) {
                $script:Cfg.Theme = $tema; Apply-Theme
                foreach ($pn in $paineis) {
                    $ui[$pn[0]].IsChecked = $true
                    $win.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::ApplicationIdle)
                    $el = $win.Content
                    $w = [int]$el.ActualWidth; $hh = [int]$el.ActualHeight
                    $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $hh, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
                    $dv = New-Object System.Windows.Media.DrawingVisual
                    $dc = $dv.RenderOpen()
                    $ret = New-Object System.Windows.Rect(0, 0, $w, $hh)
                    $dc.DrawRectangle($win.Background, $null, $ret)
                    $dc.DrawRectangle((New-Object System.Windows.Media.VisualBrush($el)), $null, $ret)
                    $dc.Close()
                    $rtb.Render($dv)
                    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
                    $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
                    $fs = [IO.File]::Create((Join-Path $dir "$($pn[1])-$tema.png")); $enc.Save($fs); $fs.Dispose()
                }
            }
            # Busca rápida aberta e a fila em cartões (tema escuro)
            $script:Cfg.Theme = 'dark'; Apply-Theme
            $ui.NavDownload.IsChecked = $true
            $fotoExtra = {
                param([string]$nome)
                $win.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::ApplicationIdle)
                $el = $win.Content
                $w = [int]$el.ActualWidth; $hh = [int]$el.ActualHeight
                $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $hh, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
                $dv = New-Object System.Windows.Media.DrawingVisual
                $dc = $dv.RenderOpen()
                $ret = New-Object System.Windows.Rect(0, 0, $w, $hh)
                $dc.DrawRectangle($win.Background, $null, $ret)
                $dc.DrawRectangle((New-Object System.Windows.Media.VisualBrush($el)), $null, $ret)
                $dc.Close()
                $rtb.Render($dv)
                $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
                $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
                $fs = [IO.File]::Create((Join-Path $dir $nome)); $enc.Save($fs); $fs.Dispose()
            }
            $ui.SchedChk.IsChecked = $true
            $ui.PanelDownload.ScrollToVerticalOffset(330)
            & $fotoExtra '1b-fila-dark.png'
            $ui.SchedChk.IsChecked = $false
            $ui.PanelDownload.ScrollToVerticalOffset(0)
            Show-Palette; $ui.PaletteBox.Text = 'pdf'
            $win.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::ApplicationIdle)
            $el = $win.Content
            $w = [int]$el.ActualWidth; $hh = [int]$el.ActualHeight
            $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $hh, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
            $dv = New-Object System.Windows.Media.DrawingVisual
            $dc = $dv.RenderOpen()
            $ret = New-Object System.Windows.Rect(0, 0, $w, $hh)
            $dc.DrawRectangle($win.Background, $null, $ret)
            $dc.DrawRectangle((New-Object System.Windows.Media.VisualBrush($el)), $null, $ret)
            $dc.Close()
            $rtb.Render($dv)
            $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
            $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
            $fs = [IO.File]::Create((Join-Path $dir '0-busca-dark.png')); $enc.Save($fs); $fs.Dispose()
            Hide-Palette
            [void]$script:queue.Remove($qa); [void]$script:queue.Remove($qb)
            $script:Cfg.Theme = 'auto'; Apply-Theme; $ui.NavDownload.IsChecked = $true; $ui.NavOwner.Visibility = 'Collapsed'
            $script:selfLog.Add("INFO  fotos da tela: $((Get-ChildItem $dir -Filter *.png).Count)")
        }
        Self-Step 'novidades (montagem)' { if (@($Novidades.Keys)[0] -ne $AppVersion) { throw "a primeira versão em Novidades não é $AppVersion" } }
        Self-Step 'status' { Handle-Msg @{ T = 'prog'; S = 'teste'; V = 50 }; Handle-Msg @{ T = 'log'; V = 'teste' } }
        $out = Join-Path $env:TEMP 'harry-selftest.txt'
        if ($env:HARRY_NETTEST -eq '1') {
            # Teste de download de verdade: 3 itens na fila, 3 ao mesmo tempo
            $script:Out = Join-Path $env:TEMP 'harry-downloads-teste'
            $script:netOut = $out
            $script:Cfg.Parallel = 3; $script:Cfg.Organize = $true
            Start-Bg $JobTools @{ Deno = $false } 'tools'
            foreach ($t in @(@('https://download.samplelib.com/mp4/sample-5s.mp4', 'video'), @('https://download.samplelib.com/mp4/sample-5s.mp4', 'mp3'), @('https://download.samplelib.com/mp4/sample-10s.mp4', 'm4a'))) {
                Add-QueueItem (New-QItem $t[0] $t[1] '720' '192' $false $false $null $null $null "teste $($t[1])")
            }
            $script:netStart = Get-Date
            $script:netTimer = New-Object System.Windows.Threading.DispatcherTimer
            $script:netTimer.Interval = [TimeSpan]::FromSeconds(3)
            $script:netTimer.Add_Tick({
                $left = @($script:queue | Where-Object { $_.State -in @('pending', 'running') }).Count
                if ($left -gt 0 -and ((Get-Date) - $script:netStart).TotalMinutes -lt 8) { return }
                # depois dos downloads: envia o MP3 baixado pelos dois serviços de envio
                if (-not $script:ownTried) { $script:ownTried = $true; Start-OwnerStats }
                if (-not $script:netX) { $script:netX = @(@('gofile', '', ''), @('gofile', '', 'deno-nome'), @('gofile', '', 'bloq'), @('gofile', '', 'bloq2')); $script:netXi = 0 }
                if ($script:sending -and ((Get-Date) - $script:netStart).TotalMinutes -lt 12) { return }
                if ($script:netXi -gt 0) { $script:selfLog.Add("ENVIO $($script:netX[$script:netXi - 1][0]) $($script:netX[$script:netXi - 1][2]): $($ui.SendStatus.Text) | link: $(if ($ui.SendResult.Visibility -eq 'Visible') { $ui.SendLink.Text } else { '-' })") }
                if ($script:netXi -lt $script:netX.Count) {
                    $mp3 = Get-ChildItem -LiteralPath $script:Out -Recurse -Filter '*.mp3' -File | Select-Object -First 1
                    if ($mp3) {
                        $o = $script:netX[$script:netXi]; $script:netXi++
                        $ui.SendResult.Visibility = 'Collapsed'
                        $env:HARRY_FORCE_DENO = if ($o[2] -like 'deno*') { '1' } else { '' }
                        $env:HARRY_FAIL_HOSTS = switch ($o[2]) { 'bloq' { 'upload.gofile.io' } 'bloq2' { 'upload.gofile.io,temp.sh' } default { '' } }
                        $arq = $mp3.FullName
                        if ($o[2] -eq 'deno-nome') { $d = Join-Path $env:TEMP 'Músicas, ção'; New-Item -ItemType Directory -Force -Path $d | Out-Null; $arq = Join-Path $d 'Olá, canção (teste) ção.mp3'; Copy-Item -LiteralPath $mp3.FullName -Destination $arq -Force }
                        Start-Transfer @($arq) $o[0] $o[1] 'teste'
                        return
                    }
                }
                $script:netTimer.Stop()
                $script:selfLog.Add("PAINEL DO DONO: dispositivos=$($ui.OwnDevices.Text) instalador=$($ui.OwnInstalls.Text) atualizacoes=$($ui.OwnUpdates.Text) | $($ui.OwnStatus.Text)")
                foreach ($q in $script:queue) { $script:selfLog.Add("DOWNLOAD $($q.State) | $($q.Kind) | $($q.Title) | $($q.Status)") }
                if (Test-Path -LiteralPath $script:Out) { Get-ChildItem -LiteralPath $script:Out -Recurse -File | ForEach-Object { $script:selfLog.Add("ARQUIVO $($_.FullName.Substring($script:Out.Length)) ($($_.Length) bytes)") } }
                $script:selfLog.Add('--- detalhes ---')
                foreach ($l in ($ui.LogBox.Text -split "`r?`n" | Select-Object -Last 60)) { $script:selfLog.Add($l) }
                $script:selfLog.Add("TOTAL_FALHAS=$($script:selfFail)")
                [IO.File]::WriteAllLines($script:netOut, $script:selfLog, [Text.Encoding]::UTF8)
                Quit-App
            })
            $script:netTimer.Start()
            $guard.Stop()
            return
        }
        $script:selfLog.Add("TOTAL_FALHAS=$($script:selfFail)")
        [IO.File]::WriteAllLines($out, $script:selfLog, [Text.Encoding]::UTF8)
        Quit-App
    })
    $win.Add_ContentRendered({
        if ($env:HARRY_OPENTIME -eq '1') { [IO.File]::WriteAllText((Join-Path $env:TEMP 'harry-abertura.txt'), "$($script:openMs)"); Quit-App; return }
        $selfTimer.Start()
    })
    $guard = New-Object System.Windows.Threading.DispatcherTimer
    $guard.Interval = [TimeSpan]::FromSeconds(90)
    $guard.Add_Tick({ $guard.Stop(); [IO.File]::AppendAllText((Join-Path $env:TEMP 'harry-selftest.txt'), "TEMPO ESGOTADO`r`n"); Quit-App })
    $guard.Start()
}

# Rede de segurança: um erro em algum botão não fecha o programa, só fica registrado
$win.Dispatcher.Add_UnhandledException({
    param($s, $e)
    $ex = $e.Exception
    $txt = "$($ex.Message)"
    try { if ($ex.ErrorRecord) { $txt += " (linha $($ex.ErrorRecord.InvocationInfo.ScriptLineNumber))" } } catch {}
    Write-LogFile "Erro inesperado: $txt"
    try { Add-Log "Erro inesperado: $txt" } catch {}
    $e.Handled = $true
})
if ($Tray -and -not $SelfTest) { Write-LogFile 'Aberto junto com o Windows (perto do relógio).' }
else { $win.Show() }
[System.Windows.Threading.Dispatcher]::Run()
