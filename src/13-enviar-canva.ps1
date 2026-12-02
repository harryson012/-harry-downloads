# ---------- Enviar arquivos ----------
$SentPath = Join-Path $AppDir 'enviados.json'
$script:sendFiles = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$script:sentList = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$script:xsync = $null
$ui.SendList.ItemsSource = $script:sendFiles
$ui.SendHist.ItemsSource = $script:sentList
function Get-PathSize([string]$pth) {
    if (Test-Path -LiteralPath $pth -PathType Container) {
        $m = Get-ChildItem -LiteralPath $pth -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum
        return [double]$m.Sum
    }
    return [double](Get-Item -LiteralPath $pth).Length
}
function Update-SendTotal {
    $n = $script:sendFiles.Count
    if ($n -eq 0) { $ui.SendTotal.Text = 'Nenhum arquivo escolhido.'; return }
    $tot = ($script:sendFiles | Measure-Object -Property Size -Sum).Sum
    $extra = if ($n -gt 1 -or ($script:sendFiles | Where-Object { $_.Pasta })) { ' (vão juntos num arquivo .zip)' } else { '' }
    $ui.SendTotal.Text = "$n item(ns) • $(Format-Size $tot) no total$extra"
}
function Add-SendPaths([string[]]$paths) {
    foreach ($pth in $paths) {
        if (-not $pth -or -not (Test-Path -LiteralPath $pth)) { continue }
        if ($script:sendFiles | Where-Object { $_.Path -eq $pth }) { continue }
        $pasta = Test-Path -LiteralPath $pth -PathType Container
        $sz = Get-PathSize $pth
        $icone = if ($pasta) { [string][char]0xE838 } else { [string][char]0xE7C3 }
        $script:sendFiles.Add([pscustomobject]@{ Path = $pth; Pasta = $pasta; Size = $sz; Ico = $icone; Texto = "$([IO.Path]::GetFileName($pth.TrimEnd('\')))   ($(Format-Size $sz))" })
    }
    Update-SendTotal
    $ui.SendResult.Visibility = 'Collapsed'
}
function Load-Sent {
    $script:sentList.Clear()
    try {
        if (Test-Path -LiteralPath $SentPath) {
            foreach ($x in @([IO.File]::ReadAllText($SentPath, [Text.Encoding]::UTF8) | ConvertFrom-Json)) { if ($x -and $x.Link) { $script:sentList.Add($x) } }
        }
    } catch {}
}
function Save-Sent {
    try {
        New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
        [IO.File]::WriteAllText($SentPath, (ConvertTo-Json -InputObject @($script:sentList) -Depth 3), [Text.Encoding]::UTF8)
    } catch {}
}
function Set-SendBusy([bool]$b) {
    $script:sending = $b
    $ui.SendBtn.IsEnabled = -not $b
    $ui.SendAddFilesBtn.IsEnabled = -not $b; $ui.SendAddFolderBtn.IsEnabled = -not $b
    $ui.SendRemoveBtn.IsEnabled = -not $b; $ui.SendClearBtn.IsEnabled = -not $b
    $ui.SendCancelBtn.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    $ui.SendProgress.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
}
function Format-Eta([double]$sec) {
    if ($sec -lt 0) { return '' }
    if ($sec -lt 60) { return "$([int]$sec) s" }
    if ($sec -lt 3600) { return "$([int]($sec / 60)) min" }
    return ('{0:N1} h' -f ($sec / 3600))
}
function Handle-XProg($m) {
    if ($m.V -lt 0) { $ui.SendProgress.IsIndeterminate = $true; $ui.SendStatus.Text = $m.S; return }
    $ui.SendProgress.IsIndeterminate = $false
    $ui.SendProgress.Value = $m.V
    if ($m.Total) {
        $txt = "$($m.S)  $([Math]::Round($m.V))% • $(Format-Size $m.Sent) de $(Format-Size $m.Total)"
        if ($m.Speed -gt 0) { $txt += " • $(Format-Size $m.Speed)/s" }
        $eta = Format-Eta $m.Eta
        if ($eta -and $m.V -lt 100) { $txt += " • falta(m) cerca de $eta" }
        if ($m.V -ge 100) { $txt = $m.S }
        $ui.SendStatus.Text = $txt
    } else { $ui.SendStatus.Text = $m.S }
}
function Get-SendExpiry([string]$time) {
    switch ($time) {
        '72h' { return (Get-Date).AddHours(72).ToString('dd/MM/yyyy HH:mm') }
        '24h' { return (Get-Date).AddHours(24).ToString('dd/MM/yyyy HH:mm') }
        '12h' { return (Get-Date).AddHours(12).ToString('dd/MM/yyyy HH:mm') }
        '1h' { return (Get-Date).AddHours(1).ToString('dd/MM/yyyy HH:mm') }
        default { return 'Sem prazo fixo' }
    }
}
function Handle-XDone($m) {
    Set-SendBusy $false
    if (-not $m.Ok) {
        $ui.SendStatus.Text = if ($m.Cancel) { 'Envio cancelado.' } else { "⚠  $($m.Msg)" }
        if (-not $m.Cancel -and -not $win.IsActive) { Show-Toast 'Envio não concluído' "$($m.Msg)" }
        return
    }
    $exp = Get-SendExpiry "$($m.Time)"
    $item = [pscustomobject]@{ Data = (Get-Date).ToString('dd/MM/yyyy HH:mm'); Nome = "$($m.Name)"; Tamanho = (Format-Size $m.Size); Expira = $exp; Link = "$($m.Link)"; Mensagem = $ui.SendMsg.Text.Trim(); Servico = "$($m.Service)" }
    $script:sentList.Insert(0, $item)
    Save-Sent
    $script:lastSent = $item
    $ui.SendLink.Text = $item.Link
    $ui.SendLinkInfo.Text = if ($exp -eq 'Sem prazo fixo') { "$($item.Nome) ($($item.Tamanho)). O link fica no ar enquanto as pessoas continuarem baixando; sai do ar se ficar muito tempo sem downloads." } else { "$($item.Nome) ($($item.Tamanho)). O link funciona até $exp." }
    if ($m.Aviso) { $ui.SendLinkInfo.Text += "`n⚠  $($m.Aviso)" }
    $ui.SendResult.Visibility = 'Visible'
    $ui.SendStatus.Text = '✔  Enviado!'
    try { [Windows.Clipboard]::SetText($item.Link); $ui.SendStatus.Text = '✔  Enviado! O link já foi copiado: é só colar (Ctrl+V) onde quiser.' } catch {}
    $script:sendFiles.Clear(); Update-SendTotal
    if (-not $win.IsActive) { Show-Toast 'Envio concluído' "O link de $($item.Nome) foi copiado." }
}
function Start-Transfer([string[]]$paths, [string]$service, [string]$time, [string]$zipName) {
    $script:xsync = [hashtable]::Synchronized(@{ Queue = $sync.Queue; Cancel = $false; XReq = $null; Proc = $null; HasFF = $sync.HasFF })
    Set-SendBusy $true
    $ui.SendProgress.Value = 0
    $ui.SendStatus.Text = 'Começando o envio...'
    $ui.SendResult.Visibility = 'Collapsed'
    Start-Bg $JobTransfer @{ sync = $script:xsync; Paths = $paths; Service = $service; Time = $time; ZipName = $zipName } 'xfer'
}
function Get-SendShareText($it) {
    $t = ''
    if ($it.Mensagem) { $t += "$($it.Mensagem)`n`n" }
    $t += "Baixe aqui: $($it.Link)`n($($it.Nome), $($it.Tamanho)"
    if ($it.Expira -and $it.Expira -ne 'Sem prazo fixo') { $t += "; disponível até $($it.Expira)" }
    $t += ")`n`nEnviado com o Harry Downloads"
    return $t
}
$ui.SendAddFilesBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Multiselect = $true
    $dlg.Title = 'Escolha os arquivos para enviar'
    if ($dlg.ShowDialog($win)) { Add-SendPaths $dlg.FileNames }
})
$ui.SendAddFolderBtn.Add_Click({
    $fb = New-Object System.Windows.Forms.FolderBrowserDialog
    $fb.Description = 'Escolha a pasta para enviar (ela vai inteira, num arquivo .zip)'
    if ($fb.ShowDialog() -eq 'OK') { Add-SendPaths @($fb.SelectedPath) }
})
$ui.SendDrop.Add_DragOver({ param($s, $e) if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) { $e.Effects = 'Copy' } else { $e.Effects = 'None' }; $e.Handled = $true })
$ui.SendDrop.Add_Drop({ param($s, $e) if ($script:sending) { return }; $f = $e.Data.GetData([Windows.DataFormats]::FileDrop); if ($f) { Add-SendPaths ([string[]]$f) } })
$ui.SendRemoveBtn.Add_Click({ $x = $ui.SendList.SelectedItem; if ($x) { [void]$script:sendFiles.Remove($x); Update-SendTotal } })
$ui.SendClearBtn.Add_Click({ $script:sendFiles.Clear(); Update-SendTotal })
$ui.SendBtn.Add_Click({
    if ($script:sendFiles.Count -eq 0) { $ui.SendStatus.Text = 'Escolha primeiro os arquivos (ou arraste para o quadro acima).'; return }
    $opt = @(@('gofile', ''), @('tempsh', '72h'), @('tmpfiles', '1h'))[[Math]::Max(0, [Math]::Min(2, $ui.SendTime.SelectedIndex))]
    $tot = ($script:sendFiles | Measure-Object -Property Size -Sum).Sum
    $lim = switch ($opt[0]) { 'tempsh' { 2GB } 'tmpfiles' { 100MB } default { 0 } }
    if ($lim -and $tot -gt $lim) {
        [void](Show-Msg "Os arquivos somam $(Format-Size $tot), mais que o limite dessa opção ($(Format-Size $lim)).`n`nEscolha a opção ""Sem prazo fixo"", que não tem limite de tamanho." 'Warning')
        return
    }
    $nome = $ui.SendMsg.Text.Trim()
    if ($nome.Length -gt 60) { $nome = $nome.Substring(0, 60) }
    if (-not $nome) { $nome = 'Arquivos ' + (Get-Date).ToString('yyyy-MM-dd HHmm') }
    Start-Transfer @($script:sendFiles | ForEach-Object { $_.Path }) $opt[0] $opt[1] $nome
})
$ui.SendCancelBtn.Add_Click({
    if (-not $script:xsync) { return }
    $script:xsync.Cancel = $true
    $ui.SendStatus.Text = 'Cancelando...'
    try { if ($script:xsync.XReq) { $script:xsync.XReq.Abort() } } catch {}
    try { if ($script:xsync.Proc) { $script:xsync.Proc.Kill() } } catch {}
})
$ui.SendCopyBtn.Add_Click({ try { [Windows.Clipboard]::SetText($ui.SendLink.Text); $ui.SendStatus.Text = 'Link copiado.' } catch {} })
$ui.SendOpenBtn.Add_Click({ if ($ui.SendLink.Text) { Start-Process $ui.SendLink.Text } })
$ui.SendMailBtn.Add_Click({
    $it = $script:lastSent; if (-not $it) { return }
    $assunto = if ($it.Mensagem) { $it.Mensagem } else { "Arquivo para você: $($it.Nome)" }
    $u = 'mailto:?subject=' + [Uri]::EscapeDataString($assunto) + '&body=' + [Uri]::EscapeDataString((Get-SendShareText $it))
    try { Start-Process $u } catch { [void](Show-Msg 'Não encontrei um programa de e-mail neste computador. Use Copiar link e cole no seu e-mail.' 'Warning') }
})
$ui.SendWhatsBtn.Add_Click({
    $it = $script:lastSent; if (-not $it) { return }
    Start-Process ('https://wa.me/?text=' + [Uri]::EscapeDataString((Get-SendShareText $it)))
})
$ui.SendHCopyBtn.Add_Click({ $x = $ui.SendHist.SelectedItem; if ($x) { try { [Windows.Clipboard]::SetText("$($x.Link)"); $ui.SendStatus.Text = 'Link copiado.' } catch {} } })
$ui.SendHOpenBtn.Add_Click({ $x = $ui.SendHist.SelectedItem; if ($x) { Start-Process "$($x.Link)" } })
$ui.SendHist.Add_MouseDoubleClick({ $x = $ui.SendHist.SelectedItem; if ($x) { try { [Windows.Clipboard]::SetText("$($x.Link)"); $ui.SendStatus.Text = 'Link copiado.' } catch {} } })
$ui.SendHRemoveBtn.Add_Click({ $x = $ui.SendHist.SelectedItem; if ($x) { [void]$script:sentList.Remove($x); Save-Sent } })
Load-Sent

# ---------- Relatar erro no GitHub ----------
function Hide-Personal([string]$t) {
    if ($env:USERPROFILE) { $t = $t.Replace($env:USERPROFILE, '%USERPROFILE%') }
    if ($env:USERNAME) { $t = $t -replace [regex]::Escape($env:USERNAME), '<usuario>' }
    if ($env:COMPUTERNAME) { $t = $t -replace [regex]::Escape($env:COMPUTERNAME), '<computador>' }
    return $t
}
function Get-GitHubReportUrl {
    $L = Get-ReportLines
    $i = $L.IndexOf('--- Registro (últimas 500 linhas) ---')
    $cab = if ($i -gt 0) { $L.GetRange(0, $i) } else { $L }
    $reg = if ($i -gt 0) { @($L.GetRange($i + 1, $L.Count - $i - 1) | Select-Object -Last 40) } else { @() }
    $txt = "**O que aconteceu:**`n(escreva aqui o que você estava fazendo e o que deu errado)`n`n**Detalhes técnicos (gerados pelo programa):**`n``````n" + (($cab | Where-Object { $_ -notmatch '^Pasta de downloads' }) -join "`n") + "`n--- Registro (últimas linhas) ---`n" + ($reg -join "`n") + "`n``````"
    $txt = Hide-Personal $txt
    # sem os endereços que a pessoa baixou
    $txt = $txt -replace 'https?://[^\s''"<>]+', '<link>'
    if ($txt.Length -gt 6000) { $txt = $txt.Substring(0, 6000) + "`n``````" }
    $titulo = "Erro no Harry Downloads $AppVersion"
    return "https://github.com/$($script:Cfg.GhRepo)/issues/new?title=" + [Uri]::EscapeDataString($titulo) + '&body=' + [Uri]::EscapeDataString($txt)
}
function Report-GitHub {
    $ok = Show-Msg "Vou abrir o GitHub com um relato de erro já preenchido com os detalhes técnicos (sem seu nome de usuário, nome do computador nem os links que você baixou).`n`n1. Escreva no começo o que aconteceu.`n2. Confira o texto.`n3. Clique em ""Create"" (ou ""Submit new issue"").`n`nÉ preciso entrar numa conta gratuita do GitHub. Continuar?" 'Question' 'YesNo'
    if ($ok -ne 'Yes') { return }
    try { Start-Process (Get-GitHubReportUrl) } catch { [void](Show-Msg "Não consegui abrir o navegador: $($_.Exception.Message)" 'Warning') }
}
$ui.GhReportBtn.Add_Click({ Report-GitHub })
$ui.GhReport2Btn.Add_Click({ Report-GitHub })

# ---------- Usar no Canva ----------
$CanvaOk = @('.jpg', '.jpeg', '.png', '.heic', '.webp', '.svg', '.gif', '.mp4', '.mov', '.webm', '.mkv', '.mpeg', '.mpg', '.mp3', '.m4a', '.wav', '.ogg', '.pdf')
$JobConvert = @'
try {
    Ensure-Tools
    if (-not (Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe'))) { throw 'O FFmpeg não está disponível.' }
    Send @{ T = 'prog'; S = "Convertendo para o Canva: $([IO.Path]::GetFileName($Src))..."; V = -1 }
    $a = if ($Kind -eq 'audio') { @('-y', '-i', $Src, '-vn', '-c:a', 'libmp3lame', '-b:a', '192k', $Dst) } else { @('-y', '-i', $Src, '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '21', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', $Dst) }
    $code = Run-Ffmpeg $a
    if ($code -ne 0 -or -not (Test-Path -LiteralPath $Dst)) { throw 'Não consegui converter o arquivo.' }
    Send @{ T = 'canva'; Ok = $true; File = $Dst }
} catch { Send @{ T = 'canva'; Ok = $false; Msg = $_.Exception.Message } }
'@
function Open-InCanva([string]$f) {
    try { Start-Process 'https://www.canva.com/' } catch {}
    try { Start-Process explorer.exe -ArgumentList "/select,`"$f`"" } catch {}
    try {
        $col = New-Object System.Collections.Specialized.StringCollection
        [void]$col.Add($f)
        [Windows.Clipboard]::SetFileDropList($col)
    } catch {}
    $ui.StatusText.Text = "Canva aberto: arraste $([IO.Path]::GetFileName($f)) da pasta para a página do Canva (ou clique em Uploads)."
    if (-not $script:Cfg.CanvaTip) {
        $script:Cfg.CanvaTip = $true; try { Save-Config } catch {}
        [void](Show-Msg "Abri o Canva no navegador e a pasta com o arquivo já selecionado.`n`nPara usar no seu design: arraste o arquivo da pasta para a página do Canva. Também dá para clicar em Uploads, no Canva, e escolher o arquivo.`n`n(Se você entrar no Canva pela primeira vez, faça o login antes.)")
    }
}
function Use-InCanva($h) {
    $f = "$($h.Arquivo)"
    if (-not $f -or -not (Test-Path -LiteralPath $f)) { [void](Show-Msg 'Não encontrei o arquivo. Ele pode ter sido movido ou apagado.' 'Warning'); return }
    $ext = [IO.Path]::GetExtension($f).ToLowerInvariant()
    if ($ext -in $CanvaOk) { Open-InCanva $f; return }
    $audio = @('.opus', '.flac', '.aac', '.wma', '.oga', '.m4b')
    $kind = if ($ext -in $audio) { 'audio' } else { 'video' }
    $novo = [IO.Path]::ChangeExtension($f, $(if ($kind -eq 'audio') { '.mp3' } else { '.mp4' }))
    if (Test-Path -LiteralPath $novo) { Open-InCanva $novo; return }
    if ((Show-Msg "O Canva não aceita arquivos $ext. Posso criar uma cópia em $([IO.Path]::GetExtension($novo).ToUpper().TrimStart('.')) ao lado do original e abrir no Canva. Continuar?" 'Question' 'YesNo') -ne 'Yes') { return }
    $ui.HCanvaBtn.IsEnabled = $false
    Start-Bg $JobConvert @{ Src = $f; Dst = $novo; Kind = $kind }
}
function Handle-Canva($m) {
    $ui.HCanvaBtn.IsEnabled = $true
    $ui.Progress.IsIndeterminate = $false
    if ($m.Ok) { Open-InCanva $m.File } else { $ui.StatusText.Text = "⚠  $($m.Msg)"; [void](Show-Msg $m.Msg 'Warning') }
}
$ui.HCanvaBtn.Add_Click({ $h = Get-HistSel; if ($h) { Use-InCanva $h } })

# ---------- Enviar arquivos: prévia ----------
$JobThumb = @'
try {
    $out = Join-Path $env:TEMP ('harry-previa-' + [guid]::NewGuid().ToString('N').Substring(0, 8) + '.jpg')
    $code = Run-Ffmpeg @('-y', '-ss', '1', '-i', $Src, '-frames:v', '1', '-vf', 'scale=340:-2', $out)
    if ($code -ne 0 -or -not (Test-Path -LiteralPath $out)) { $code = Run-Ffmpeg @('-y', '-i', $Src, '-frames:v', '1', '-vf', 'scale=340:-2', $out) }
    Send @{ T = 'thumb'; Src = $Src; File = $(if (Test-Path -LiteralPath $out) { $out } else { '' }) }
} catch { Send @{ T = 'thumb'; Src = $Src; File = '' } }
'@
function Set-SendThumbImage([string]$f) {
    try {
        $bi = New-Object System.Windows.Media.Imaging.BitmapImage
        $bi.BeginInit()
        $bi.CacheOption = 'OnLoad'
        $bi.DecodePixelWidth = 340
        $bi.UriSource = [Uri]$f
        $bi.EndInit()
        $bi.Freeze()
        $ui.SendThumb.Source = $bi
        $ui.SendThumbText.Text = ''
    } catch { $ui.SendThumb.Source = $null; $ui.SendThumbText.Text = 'Sem prévia' }
}
function Update-SendThumb {
    $x = $ui.SendList.SelectedItem
    $ui.SendThumb.Source = $null
    if (-not $x) { $ui.SendThumbText.Text = "Clique num item`npara ver a prévia"; return }
    if ($x.Pasta) { Set-IconText $ui.SendThumbText 0xE838 'Pasta' 30; return }
    $ext = [IO.Path]::GetExtension($x.Path).ToLowerInvariant()
    if ($ext -in @('.jpg', '.jpeg', '.png', '.bmp', '.gif', '.tif', '.tiff', '.ico', '.webp', '.heic')) { $ui.SendThumbText.Text = '...'; Set-SendThumbImage $x.Path; return }
    if ($ext -in @('.mp4', '.mov', '.mkv', '.webm', '.avi', '.wmv', '.m4v', '.mpg', '.mpeg', '.flv') -and (Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe'))) {
        $ui.SendThumbText.Text = 'Gerando prévia...'
        Start-Bg $JobThumb @{ Src = $x.Path }
        return
    }
    Set-IconText $ui.SendThumbText 0xE7C3 $ext.TrimStart('.').ToUpper() 30
}
$ui.SendList.Add_SelectionChanged({ Update-SendThumb })

# ---------- Fila salva ----------
$QueuePath = Join-Path $AppDir 'fila.json'
$script:queueDirty = $false
function Save-Queue {
    $script:queueDirty = $false
    if ($SelfTest -and -not $env:HARRY_QUEUETEST) { return }
    try {
        $itens = @($script:queue | Where-Object { $_.State -in @('pending', 'running') } | ForEach-Object {
            [ordered]@{ Url = $_.Url; Mode = $_.Mode; Quality = $_.Quality; Bitrate = $_.Bitrate; Playlist = $_.Playlist; Subs = $_.Subs
                        Items = $_.Items; ClipStart = $_.ClipStart; ClipEnd = $_.ClipEnd; Title = $_.Title; Archive = $_.Archive; Folder = $_.Folder; Thumb = $_.Thumb }
        })
        if ($itens.Count -eq 0) { Remove-Item -LiteralPath $QueuePath -Force -ErrorAction SilentlyContinue; return }
        New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
        [IO.File]::WriteAllText($QueuePath, (ConvertTo-Json -InputObject $itens -Depth 3), [Text.Encoding]::UTF8)
    } catch {}
}
function Restore-Queue {
    if (-not (Test-Path -LiteralPath $QueuePath)) { return 0 }
    $n = 0
    try {
        foreach ($x in @([IO.File]::ReadAllText($QueuePath, [Text.Encoding]::UTF8) | ConvertFrom-Json)) {
            if (-not $x -or -not $x.Url) { continue }
            $it = New-QItem "$($x.Url)" "$($x.Mode)" "$($x.Quality)" "$($x.Bitrate)" ([bool]$x.Playlist) ([bool]$x.Subs) $(if ($x.Items) { "$($x.Items)" } else { $null }) $(if ($x.ClipStart) { "$($x.ClipStart)" } else { $null }) $(if ($x.ClipEnd) { "$($x.ClipEnd)" } else { $null }) "$($x.Title)"
            if ($x.Archive) { $it.Archive = "$($x.Archive)" }
            if ($x.Folder) { $it.Folder = "$($x.Folder)" }
            if ($x.Thumb) { $it.Thumb = "$($x.Thumb)" }
            $it.Status = 'Retomado: aguardando'
            $script:queue.Add($it)
            $n++
        }
    } catch { Write-LogFile "Não consegui retomar a fila: $($_.Exception.Message)" }
    if ($n -gt 0) {
        $ui.QueueCard.Visibility = 'Visible'
        $ui.StatusText.Text = "↻  $n download(s) da última vez voltaram para a fila e vão continuar de onde pararam."
        Write-LogFile "Fila retomada: $n item(ns)."
    }
    return $n
}
$script:queue.Add_CollectionChanged({ $script:queueDirty = $true })
$queueSaveTimer = New-Object System.Windows.Threading.DispatcherTimer
$queueSaveTimer.Interval = [TimeSpan]::FromSeconds(2)
$queueSaveTimer.Add_Tick({ if ($script:queueDirty) { Save-Queue } })
$queueSaveTimer.Start()

# ---------- Perfis de um clique ----------
function Apply-Profile([string]$nome) {
    switch ($nome) {
        'carro' { $ui.OptMp3.IsChecked = $true; $ui.BitrateBox.SelectedIndex = 0; $txt = 'Música para o carro (MP3 320 kbps)' }
        'podcast' { $ui.OptMp3.IsChecked = $true; $ui.BitrateBox.SelectedIndex = 2; $txt = 'Podcast leve (MP3 128 kbps)' }
        'whats' { $ui.OptVideo.IsChecked = $true; $ui.QualityBox.SelectedIndex = 3; $txt = 'Vídeo para WhatsApp (MP4 480p)' }
        default { $ui.OptVideo.IsChecked = $true; $ui.QualityBox.SelectedIndex = 0; $txt = 'Melhor qualidade' }
    }
    $u = $ui.UrlBox.Text.Trim()
    if ($u -or $script:multi -or $script:pasted) {
        $ui.StatusText.Text = "Perfil: $txt"
        $ui.DownloadBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
    } else {
        $ui.StatusText.Text = "Perfil escolhido: $txt. Agora cole o link e clique em Baixar."
        $ui.UrlBox.Focus() | Out-Null
    }
}
$ui.ProfCarBtn.Add_Click({ Apply-Profile 'carro' })
$ui.ProfPodBtn.Add_Click({ Apply-Profile 'podcast' })
$ui.ProfWhatsBtn.Add_Click({ Apply-Profile 'whats' })
$ui.ProfBestBtn.Add_Click({ Apply-Profile 'melhor' })

# ---------- Painel do dono ----------
$JobOwnerStats = @'
try {
    $h = @{ 'Accept' = 'application/vnd.github+json'; 'User-Agent' = 'HarryDownloads' }
    $rels = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases?per_page=100" -Headers $h -TimeoutSec 30
    $lista = @()
    foreach ($r in @($rels)) {
        $zip = 0; $exe = 0
        foreach ($a in @($r.assets)) {
            if ($a.name -like '*.zip') { $zip += [int]$a.download_count }
            elseif ($a.name -like '*.exe') { $exe += [int]$a.download_count }
        }
        $lista += @{ Versao = "$($r.tag_name)"; Data = "$($r.published_at)"; Zip = $zip; Exe = $exe }
    }
    Send @{ T = 'own'; Ok = $true; Lista = $lista }
} catch { Send @{ T = 'own'; Ok = $false; Msg = $_.Exception.Message } }
'@
function Start-OwnerStats {
    $ui.OwnStatus.Text = 'Buscando os números no GitHub...'
    $ui.OwnRefreshBtn.IsEnabled = $false
    Start-Bg $JobOwnerStats @{ Repo = $script:Cfg.GhRepo }
}
function Handle-OwnerStats($m) {
    $ui.OwnRefreshBtn.IsEnabled = $true
    if (-not $m.Ok) { $ui.OwnStatus.Text = "⚠  Não consegui buscar os números: $($m.Msg)"; return }
    $script:ownLoaded = $true
    $l = @($m.Lista)
    $max = 1; foreach ($x in $l) { if ($x.Zip + $x.Exe -gt $max) { $max = $x.Zip + $x.Exe } }
    $rows = foreach ($x in $l) {
        $d = ''; try { $d = ([datetime]$x.Data).ToLocalTime().ToString('dd/MM/yyyy HH:mm') } catch {}
        [pscustomobject]@{ Versao = $x.Versao; Data = $d; Zip = $x.Zip; Exe = $x.Exe; Barra = "$([Math]::Max(2, [int](160 * ($x.Zip + $x.Exe) / $max)))" }
    }
    $ui.OwnList.ItemsSource = @($rows)
    $sumZip = ($l | ForEach-Object { $_.Zip } | Measure-Object -Sum).Sum
    $sumExe = ($l | ForEach-Object { $_.Exe } | Measure-Object -Sum).Sum
    # cada dispositivo baixa uma vez a atualização de cada versão: o pico por versão estima os dispositivos
    $pico = $l | Sort-Object { $_.Zip } -Descending | Select-Object -First 1
    $ui.OwnDevices.Text = if ($pico) { "$($pico.Zip)" } else { '0' }
    $ui.OwnDevicesInfo.Text = if ($pico) { "Maior número de atualizações numa versão ($($pico.Versao)). Versões novas levam até 3 horas para chegar a todos." } else { '' }
    $ui.OwnInstalls.Text = "$sumExe"
    $ui.OwnUpdates.Text = "$sumZip"
    $ui.OwnStatus.Text = "Atualizado às $((Get-Date).ToString('HH:mm')). $($l.Count) versões publicadas."
}
function Set-OwnerTab([bool]$on) {
    $script:Cfg.Owner = $on
    try { Save-Config } catch {}
    $ui.NavOwner.Visibility = if ($on) { 'Visible' } else { 'Collapsed' }
    if ($on) { $ui.NavOwner.IsChecked = $true } elseif ($ui.NavOwner.IsChecked) { $ui.NavDownload.IsChecked = $true }
}
$ui.OwnRefreshBtn.Add_Click({ Start-OwnerStats })
$ui.OwnHideBtn.Add_Click({ Set-OwnerTab $false; $ui.StatusText.Text = 'Painel do dono escondido. Para mostrar de novo: Ctrl+Shift+D.' })
$ui.NavOwner.Visibility = if ($script:Cfg.Owner) { 'Visible' } else { 'Collapsed' }
$win.Add_PreviewKeyDown({
    param($s, $e)
    $mods = [System.Windows.Input.Keyboard]::Modifiers
    if ($e.Key -eq 'D' -and ($mods -band [System.Windows.Input.ModifierKeys]::Control) -and ($mods -band [System.Windows.Input.ModifierKeys]::Shift)) {
        Set-OwnerTab (-not $script:Cfg.Owner)
        $e.Handled = $true
    }
})

# ---------- Primeira abertura guiada ----------
function New-Wizard {
    $c = if ($script:isDark) { @{ bg = '#14121C'; card = '#1F1B2C'; ink = '#ECEAF6'; sub = '#A9A4C0' } } else { @{ bg = '#F4F5FA'; card = '#FFFFFF'; ink = '#1B1730'; sub = '#6B6880' } }
    $c.acc = $(try { $acx = $Accents["$($script:Cfg.Accent)"]; if (-not $acx) { $acx = $Accents['roxo'] }; if ($script:isDark) { $acx.Text } else { $acx.Acc } } catch { '#6C4DF6' })
    [xml]$wx = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Bem-vindo ao Harry Downloads" Width="580" SizeToContent="Height" ResizeMode="NoResize" WindowStartupLocation="CenterOwner"
        Background="$($c.bg)" FontFamily="Segoe UI" FontSize="14" Foreground="$($c.ink)">
  <StackPanel Margin="26,22">
    <TextBlock x:Name="WzStep" Text="Passo 1 de 3" Foreground="$($c.sub)" FontSize="12"/>
    <Border Background="$($c.card)" CornerRadius="12" Padding="20,16" Margin="0,8,0,0" MinHeight="230">
      <Grid>
        <StackPanel x:Name="WzP1">
          <TextBlock FontSize="20" FontWeight="Bold"><Run Text="&#xE76E;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="$($c.acc)"/><Run Text="  Bem-vindo ao Harry Downloads!"/></TextBlock>
          <TextBlock TextWrapping="Wrap" Margin="0,10,0,0" Foreground="$($c.sub)" Text="Com ele você baixa vídeos e músicas de vários sites, encontra filmes livres e envia arquivos grandes por link. Antes de começar, escolha onde os downloads vão ficar."/>
          <TextBlock Text="Pasta dos downloads" FontWeight="SemiBold" Margin="0,18,0,4"/>
          <TextBlock x:Name="WzFolder" TextWrapping="Wrap" Foreground="$($c.sub)"/>
          <Button x:Name="WzFolderBtn" Content="Escolher outra pasta..." HorizontalAlignment="Left" Margin="0,10,0,0" Padding="14,6"/>
        </StackPanel>
        <StackPanel x:Name="WzP2" Visibility="Collapsed">
          <TextBlock FontSize="20" FontWeight="Bold"><Run Text="&#xE790;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="$($c.acc)"/><Run Text="  Do seu jeito"/></TextBlock>
          <TextBlock Text="Tema" FontWeight="SemiBold" Margin="0,16,0,6"/>
          <StackPanel Orientation="Horizontal">
            <RadioButton x:Name="WzAuto" Content="Igual ao Windows" Margin="0,0,16,0" Foreground="$($c.ink)" IsChecked="True"/>
            <RadioButton x:Name="WzLight" Content="Claro" Margin="0,0,16,0" Foreground="$($c.ink)"/>
            <RadioButton x:Name="WzDark" Content="Escuro" Foreground="$($c.ink)"/>
          </StackPanel>
          <TextBlock Text="Cor do programa" FontWeight="SemiBold" Margin="0,16,0,6"/>
          <WrapPanel x:Name="WzColors"/>
          <CheckBox x:Name="WzTray" Content="Continuar perto do relógio quando eu fechar a janela" Margin="0,16,0,0" Foreground="$($c.ink)" IsChecked="True"/>
        </StackPanel>
        <StackPanel x:Name="WzP3" Visibility="Collapsed">
          <TextBlock FontSize="20" FontWeight="Bold"><Run Text="&#xE8FB;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="$($c.acc)"/><Run Text="  Pronto! Como baixar"/></TextBlock>
          <TextBlock TextWrapping="Wrap" Margin="0,12,0,0" Text="1.  Copie o link do vídeo ou da música (no navegador ou no app)."/>
          <TextBlock TextWrapping="Wrap" Margin="0,6,0,0" Text="2.  Volte para o Harry Downloads: o link aparece sozinho (ou clique em Colar)."/>
          <TextBlock TextWrapping="Wrap" Margin="0,6,0,0" Text="3.  Escolha o formato, ou um dos botões de um clique, como Música para o carro."/>
          <TextBlock TextWrapping="Wrap" Margin="0,6,0,0" Text="4.  Clique em Baixar. Pronto!"/>
          <TextBlock TextWrapping="Wrap" Margin="0,14,0,0" Foreground="$($c.sub)" Text="Na seção Tutoriais tem vídeos curtos, com narração, de cada parte do programa."/>
          <CheckBox x:Name="WzTut" Content="Abrir o primeiro tutorial agora" Margin="0,12,0,0" Foreground="$($c.ink)"/>
        </StackPanel>
      </Grid>
    </Border>
    <Grid Margin="0,16,0,0">
      <Button x:Name="WzBack" Content="Voltar" HorizontalAlignment="Left" Padding="18,8" Visibility="Hidden"/>
      <Button x:Name="WzNext" Content="Próximo" HorizontalAlignment="Right" Padding="26,9" Background="$($script:AccHex)" Foreground="White" BorderThickness="0" FontWeight="SemiBold" IsDefault="True"/>
    </Grid>
  </StackPanel>
</Window>
"@
    $w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $wx))
    $script:wz = @{ Win = $w; Page = 1; OpenTut = $false }
    foreach ($n in @('WzStep', 'WzP1', 'WzP2', 'WzP3', 'WzFolder', 'WzFolderBtn', 'WzAuto', 'WzLight', 'WzDark', 'WzColors', 'WzTray', 'WzTut', 'WzBack', 'WzNext')) { $script:wz[$n] = $w.FindName($n) }
    $script:wz.WzFolder.Text = $script:Out
    $script:wz.WzTray.IsChecked = [bool]$script:Cfg.TrayClose
    switch ($script:Cfg.Theme) { 'light' { $script:wz.WzLight.IsChecked = $true } 'dark' { $script:wz.WzDark.IsChecked = $true } default { $script:wz.WzAuto.IsChecked = $true } }
    foreach ($k in $Accents.Keys) {
        $b = New-Object System.Windows.Controls.Button
        $b.Width = 34; $b.Height = 34; $b.Margin = '0,0,8,0'; $b.Cursor = 'Hand'; $b.Tag = $k
        $b.ToolTip = $k.Substring(0, 1).ToUpper() + $k.Substring(1)
        $b.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFromString($Accents[$k].Acc)
        $b.BorderThickness = if ($k -eq $script:Cfg.Accent) { '3' } else { '0' }
        $b.BorderBrush = 'White'
        $b.Add_Click({ param($s, $e) Set-WizardColor $s })
        [void]$script:wz.WzColors.Children.Add($b)
    }
    $script:wz.WzAuto.Add_Checked({ Set-WizardTheme 'auto' })
    $script:wz.WzLight.Add_Checked({ Set-WizardTheme 'light' })
    $script:wz.WzDark.Add_Checked({ Set-WizardTheme 'dark' })
    $script:wz.WzFolderBtn.Add_Click({
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Escolha onde salvar os downloads'
        $dlg.SelectedPath = $script:Out
        if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $script:Out = $dlg.SelectedPath; Save-Config; Update-FolderUi; $script:wz.WzFolder.Text = $script:Out }
    })
    $script:wz.WzBack.Add_Click({ if ($script:wz.Page -gt 1) { $script:wz.Page--; Show-WizardPage } })
    $script:wz.WzNext.Add_Click({
        if ($script:wz.Page -lt 3) { $script:wz.Page++; Show-WizardPage; return }
        $script:Cfg.TrayClose = [bool]$script:wz.WzTray.IsChecked
        try { $ui.TrayChk.IsChecked = $script:Cfg.TrayClose } catch {}
        $script:wz.OpenTut = [bool]$script:wz.WzTut.IsChecked
        try { $script:wz.Win.DialogResult = $true } catch { $script:wz.Win.Close() }
    })
    Show-WizardPage
    return $script:wz
}
function Set-WizardTheme([string]$t) { $script:Cfg.Theme = $t; Apply-Theme; try { Save-Config } catch {} }
function Set-WizardColor($btn) {
    $script:Cfg.Accent = "$($btn.Tag)"; Apply-Theme; try { Save-Config } catch {}
    foreach ($o in $script:wz.WzColors.Children) { $o.BorderThickness = if ([object]::ReferenceEquals($o, $btn)) { '3' } else { '0' } }
    $script:wz.WzNext.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFromString($script:AccHex)
}
function Show-WizardPage {
    $p = $script:wz.Page
    $script:wz.WzP1.Visibility = if ($p -eq 1) { 'Visible' } else { 'Collapsed' }
    $script:wz.WzP2.Visibility = if ($p -eq 2) { 'Visible' } else { 'Collapsed' }
    $script:wz.WzP3.Visibility = if ($p -eq 3) { 'Visible' } else { 'Collapsed' }
    $script:wz.WzStep.Text = "Passo $p de 3"
    $script:wz.WzBack.Visibility = if ($p -gt 1) { 'Visible' } else { 'Hidden' }
    $script:wz.WzNext.Content = if ($p -lt 3) { 'Próximo' } else { 'Começar' }
}
function Show-Wizard {
    $st = New-Wizard
    $st.Win.Owner = $win
    [void]$st.Win.ShowDialog()
    $script:Cfg.Wizard = $true
    try { Save-Config } catch {}
    try { $ui.AccentBox.SelectedIndex = [Math]::Max(0, [array]::IndexOf(@($Accents.Keys), "$($script:Cfg.Accent)")) } catch {}
    if ($st.OpenTut) { $ui.NavTutorials.IsChecked = $true }
}

