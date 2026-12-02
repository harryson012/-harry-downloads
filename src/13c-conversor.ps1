# ---------- Converter arquivos ----------
$JobConv = @'
$i = 0
$res = @()
$n = @($Items).Count
foreach ($x in $Items) {
    $i++
    if ($Ctl.Cancel) { break }
    $nome = [IO.Path]::GetFileName($x.In)
    Send @{ T = 'convprog'; I = $i; N = $n; Path = $x.In; Pct = 0; Name = $nome }
    try {
        $cb = { param($p) Send @{ T = 'convprog'; I = $i; N = $n; Path = $x.In; Pct = $p; Name = $nome } }
        if ($Fmt -eq 'small') {
            $orig = (Get-Item -LiteralPath $x.In).Length
            if ($orig -le $Mb * 1024 * 1024) { $res += @{ In = $x.In; Ok = $true; Skip = $true }; continue }
            $tam = Compress-Video $x.In $x.Out $Mb $Ctl $cb
            $res += @{ In = $x.In; Out = $x.Out; Ok = $true; De = $orig; Para = $tam }
        } else {
            Convert-Media $x.In $x.Out $Fmt $Br $Ctl $cb
            $res += @{ In = $x.In; Out = $x.Out; Ok = $true }
        }
    } catch {
        $res += @{ In = $x.In; Ok = $false; Msg = "$($_.Exception.Message)" }
        if ($Ctl.Cancel) { break }
    }
}
Send @{ T = 'convdone'; Res = $res; Cancel = [bool]$Ctl.Cancel }
'@
$ConvExt = @('.mp4', '.mkv', '.mov', '.avi', '.webm', '.wmv', '.flv', '.m4v', '.mpg', '.mpeg', '.3gp', '.ts', '.mp3', '.m4a', '.wav', '.flac', '.ogg', '.opus', '.aac', '.wma', '.amr')
$ConvAudioExt = @('.mp3', '.m4a', '.wav', '.flac', '.ogg', '.opus', '.aac', '.wma', '.amr')
$script:convItems = New-Object System.Collections.ObjectModel.ObservableCollection[object]
$ui.ConvList.ItemsSource = $script:convItems
$script:convBusy = $false
$script:convCtl = $null
$script:convLast = $null

function New-ConvRow([string]$f, [string]$estado) {
    $ico = if ([IO.Path]::GetExtension($f).ToLower() -in $ConvAudioExt) { [string][char]0xEC4F } else { [string][char]0xE714 }
    $sz = try { (Get-Item -LiteralPath $f).Length } catch { 0 }
    return [pscustomobject]@{ Path = $f; Ico = $ico; Texto = "$([IO.Path]::GetFileName($f))   ($(Format-Size $sz))"; Estado = $estado }
}
function Set-ConvRowState([string]$f, [string]$estado) {
    for ($i = 0; $i -lt $script:convItems.Count; $i++) {
        $r = $script:convItems[$i]
        if ($r.Path -eq $f -and $r.Estado -ne $estado) { $n = New-ConvRow $f $estado; $n.Texto = $r.Texto; $script:convItems[$i] = $n }
    }
}
function Add-ConvFiles([string[]]$paths) {
    $ign = 0
    foreach ($f in $paths) {
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { continue }
        if ([IO.Path]::GetExtension($f).ToLower() -notin $ConvExt) { $ign++; continue }
        if (@($script:convItems | Where-Object { $_.Path -eq $f }).Count) { continue }
        $script:convItems.Add((New-ConvRow $f ''))
    }
    if ($ign -gt 0) { $ui.ConvStatus.Text = "$ign arquivo(s) ignorado(s): não são vídeo nem música." }
}
function Get-ConvFmt {
    if ($ui.ConvMp3.IsChecked) { return 'mp3' }
    if ($ui.ConvM4a.IsChecked) { return 'm4a' }
    if ($ui.ConvWav.IsChecked) { return 'wav' }
    if ($ui.ConvSmall.IsChecked) { return 'small' }
    return 'mp4'
}
function Update-ConvFmtUi {
    $f = Get-ConvFmt
    $ui.ConvBrRow.Visibility = if ($f -in @('mp3', 'm4a')) { 'Visible' } else { 'Collapsed' }
    $ui.ConvSizeRow.Visibility = if ($f -eq 'small') { 'Visible' } else { 'Collapsed' }
    $ui.ConvHint.Text = switch ($f) {
        'mp3' { 'MP3 toca em qualquer aparelho. De um vídeo, só o som é aproveitado. O arquivo novo fica na mesma pasta do original.' }
        'm4a' { 'M4A tem som um pouco melhor que o MP3 no mesmo tamanho, e toca no iPhone e no WhatsApp. O arquivo novo fica na mesma pasta do original.' }
        'wav' { 'WAV não tem compressão: ótimo para editar áudio, mas o arquivo fica bem grande. O arquivo novo fica na mesma pasta do original.' }
        'small' { 'O vídeo é comprimido para caber no tamanho escolhido (vídeos longos ficam com imagem menor). Sai uma cópia "(menor)" em MP4, na mesma pasta; o original não muda. Pode levar alguns minutos.' }
        default { 'MP4 funciona em qualquer celular, TV e computador. O arquivo novo fica na mesma pasta do original.' }
    }
}
foreach ($k in @('ConvMp4', 'ConvMp3', 'ConvM4a', 'ConvWav', 'ConvSmall')) { $ui[$k].Add_Checked({ Update-ConvFmtUi }) }
$ui.ConvSize.Add_SelectionChanged({
    $v = if ($ui.ConvSize.SelectedIndex -eq 4) { 'Visible' } else { 'Collapsed' }
    $ui.ConvSizeMB.Visibility = $v; $ui.ConvSizeMBLabel.Visibility = $v
})
function Get-ConvSizeMB {
    $i = [Math]::Max(0, $ui.ConvSize.SelectedIndex)
    if ($i -lt 4) { return @(16, 25, 50, 100)[$i] }
    $v = 0.0
    $t = $ui.ConvSizeMB.Text.Trim().Replace(',', '.')
    if (-not [double]::TryParse($t, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v) -or $v -lt 1 -or $v -gt 4000) { return 0 }
    return $v
}
function Set-ConvBusy([bool]$b) {
    $script:convBusy = $b
    $ui.ConvBtn.IsEnabled = -not $b
    $ui.ConvCancelBtn.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    $ui.ConvProgress.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    if ($b) { $ui.ConvOpenBtn.Visibility = 'Collapsed'; $ui.ConvProgress.Value = 0 }
}
function Start-Conversion {
    if ($script:convBusy) { return }
    if ($script:convItems.Count -eq 0) { [void](Show-Msg 'Adicione pelo menos um vídeo ou música.'); return }
    if (-not (Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe'))) { [void](Show-Msg 'O FFmpeg ainda está sendo baixado. Espere aparecer "Tudo pronto" no canto de baixo do menu e tente de novo.'); return }
    $fmt = Get-ConvFmt
    $br = @(320, 192, 128)[[Math]::Max(0, $ui.ConvBr.SelectedIndex)]
    $mb = 0
    if ($fmt -eq 'small') {
        $mb = Get-ConvSizeMB
        if (-not $mb) { [void](Show-Msg 'Digite o tamanho máximo em MB (um número, como 10).'); return }
        if (-not @($script:convItems | Where-Object { [IO.Path]::GetExtension($_.Path).ToLower() -notin $ConvAudioExt }).Count) { [void](Show-Msg 'Para diminuir, adicione vídeos (MP4, MKV, MOV...). Músicas não entram nessa opção.'); return }
    }
    $items = @()
    foreach ($r in @($script:convItems)) {
        $dir = [IO.Path]::GetDirectoryName($r.Path)
        $base = [IO.Path]::GetFileNameWithoutExtension($r.Path)
        if ($fmt -eq 'small') {
            if ([IO.Path]::GetExtension($r.Path).ToLower() -in $ConvAudioExt) { Set-ConvRowState $r.Path 'não é vídeo'; continue }
            $items += @{ In = $r.Path; Out = (Get-FreePath $dir "$base (menor)" '.mp4') }
        } else {
            if ([IO.Path]::GetExtension($r.Path).ToLower() -eq ".$fmt") { $base += ' (convertido)' }
            $items += @{ In = $r.Path; Out = (Get-FreePath $dir $base ".$fmt") }
        }
        Set-ConvRowState $r.Path 'na fila'
    }
    $script:convCtl = [hashtable]::Synchronized(@{ Cancel = $false; Proc = $null })
    Set-ConvBusy $true
    $ui.ConvStatus.Text = 'Começando...'
    Start-Bg $JobConv @{ Items = $items; Fmt = $fmt; Br = $br; Mb = $mb; Ctl = $script:convCtl } 'conv'
}
function Handle-ConvProg($m) {
    $ui.ConvProgress.Value = (([double]$m.I - 1) * 100 + [double]$m.Pct) / [Math]::Max(1, [double]$m.N)
    $ui.ConvStatus.Text = "Convertendo $($m.I) de $($m.N): $($m.Name) ($($m.Pct)%)"
    Set-ConvRowState $m.Path "$($m.Pct)%"
}
function Handle-ConvDone($m) {
    Set-ConvBusy $false
    $ok = @($m.Res | Where-Object { $_.Ok })
    $bad = @($m.Res | Where-Object { -not $_.Ok })
    foreach ($r in $ok) { Set-ConvRowState $r.In $(if ($r.Skip) { 'já cabia' } elseif ($r.Para) { "✔ $(Format-Size $r.De) → $(Format-Size $r.Para)" } else { '✔ pronto' }) }
    foreach ($r in $bad) { Set-ConvRowState $r.In $(if ($m.Cancel) { 'cancelado' } else { '⚠ erro' }) }
    $pulados = @($ok | Where-Object { $_.Skip }).Count
    $ok = @($ok | Where-Object { -not $_.Skip })
    $txt = if ($m.Cancel) { "Conversão cancelada. $($ok.Count) arquivo(s) ficaram prontos." } elseif ($bad.Count -eq 0) { "✔  Pronto! $($ok.Count) arquivo(s) convertido(s), na mesma pasta dos originais." } else { "$($ok.Count) arquivo(s) convertido(s), $($bad.Count) com erro." }
    if ($pulados -gt 0) { $txt += "`n$pulados vídeo(s) já cabiam no tamanho escolhido e ficaram como estavam." }
    if (-not $m.Cancel) { foreach ($r in $bad) { $txt += "`n⚠  $([IO.Path]::GetFileName($r.In)): $($r.Msg)" } }
    $ui.ConvStatus.Text = $txt
    if ($ok.Count -gt 0) { $script:convLast = $ok[-1].Out; $ui.ConvOpenBtn.Visibility = 'Visible' }
    if ($ok.Count -gt 0 -and -not $win.IsActive) { Show-Toast 'Conversão concluída' "$($ok.Count) arquivo(s) convertido(s)." }
}
$ui.ConvAddBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Escolha os vídeos ou músicas'
    $dlg.Multiselect = $true
    $dlg.Filter = 'Vídeos e músicas|' + (($ConvExt | ForEach-Object { "*$_" }) -join ';') + '|Todos os arquivos|*.*'
    if ($dlg.ShowDialog($win)) { Add-ConvFiles $dlg.FileNames }
})
$ui.ConvRemoveBtn.Add_Click({ $x = $ui.ConvList.SelectedItem; if ($x -and -not $script:convBusy) { [void]$script:convItems.Remove($x) } })
$ui.ConvClearBtn.Add_Click({ if (-not $script:convBusy) { $script:convItems.Clear(); $ui.ConvStatus.Text = ''; $ui.ConvOpenBtn.Visibility = 'Collapsed' } })
$ui.ConvBtn.Add_Click({ Start-Conversion })
$ui.ConvCancelBtn.Add_Click({ if ($script:convCtl) { $script:convCtl.Cancel = $true; try { $script:convCtl.Proc.Kill() } catch {} }; $ui.ConvStatus.Text = 'Cancelando...' })
$ui.ConvOpenBtn.Add_Click({ if ($script:convLast) { try { Start-Process -FilePath 'explorer.exe' -ArgumentList "/select,`"$($script:convLast)`"" } catch {} } })
$ui.ConvDrop.Add_DragOver({ param($s, $e) if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) { $e.Effects = 'Copy' } else { $e.Effects = 'None' }; $e.Handled = $true })
$ui.ConvDrop.Add_Drop({ param($s, $e) $f = [string[]]$e.Data.GetData([Windows.DataFormats]::FileDrop); if ($f -and -not $script:convBusy) { Add-ConvFiles $f } })

