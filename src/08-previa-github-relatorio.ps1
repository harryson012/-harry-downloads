# ---------- Prévia do link ----------
$script:pv = $null
$script:pvId = 0
$script:pvItems = $null
$script:pvSel = $null
$pvTimer = New-Object System.Windows.Threading.DispatcherTimer
$pvTimer.Interval = [TimeSpan]::FromMilliseconds(800)
function Hide-Preview {
    $script:pv = $null; $script:pvItems = $null; $script:pvSel = $null
    $ui.PreviewCard.Visibility = 'Collapsed'
    $ui.PvPickBtn.Visibility = 'Collapsed'; $ui.PvPickInfo.Text = ''
}
function Start-PreviewSoon {
    $pvTimer.Stop()
    $u = $ui.UrlBox.Text.Trim()
    if ($script:pasted -or $script:multi -or $u -notmatch '^https?://\S+$' -or (Get-Site $u) -eq 'Spotify') { Hide-Preview; return }
    if ($script:pv -and $script:pv.Url -eq $u -and $script:pv.ForPl -eq [bool]$ui.PlaylistChk.IsChecked) { return }
    $pvTimer.Start()
}
$pvTimer.Add_Tick({
    $pvTimer.Stop()
    if (-not $script:toolsReady) { return }
    $u = $ui.UrlBox.Text.Trim()
    if ($u -notmatch '^https?://\S+$') { return }
    $script:pvId++
    $pl = ($ui.PlaylistChk.Visibility -eq 'Visible') -and [bool]$ui.PlaylistChk.IsChecked
    if ($u -match 'youtube\.com/playlist\?') { $pl = $true }
    $script:pvForPl = [bool]$ui.PlaylistChk.IsChecked
    $ui.PreviewCard.Visibility = 'Visible'
    $ui.PvTitle.Text = 'Carregando informações do link...'
    $ui.PvInfo.Text = ''; $ui.PvSize.Text = ''; $ui.PvThumb.Source = $null
    $ui.PvPickBtn.Visibility = 'Collapsed'; $ui.PvPickInfo.Text = ''
    Start-Bg $JobPreview @{ Url = $u; PvId = $script:pvId; Playlist = $pl }
})
function Format-Size([double]$b) {
    if ($b -le 0) { return '' }
    if ($b -ge 1GB) { return ('{0:N1} GB' -f ($b / 1GB)) }
    return ('{0:N0} MB' -f [Math]::Max(1, $b / 1MB))
}
function Update-PvSize {
    $pv = $script:pv
    if (-not $pv -or -not $pv.Ok -or $pv.IsList) { return }
    $key = 'audio'
    if ($ui.OptVideo.IsChecked) {
        $key = if ($script:site -in @('Instagram', 'Twitter', 'TikTok', 'Facebook')) { '0' } else { @('0', '1080', '720', '480', '360')[[Math]::Max(0, $ui.QualityBox.SelectedIndex)] }
    }
    $txt = Format-Size ([double]$pv.Sizes[$key])
    if ($txt -and $ui.ClipChk.IsChecked) { $txt += ' (o vídeo inteiro; o trecho fica menor)' }
    $ui.PvSize.Text = if ($txt) { "Tamanho aproximado: $txt" } else { '' }
}
function Show-Preview($m) {
    if ($m.Pid -ne $script:pvId) { return }
    if ($ui.UrlBox.Text.Trim() -ne $m.Url) { return }
    if (-not $m.Ok) {
        $script:pv = $null
        $ui.PvTitle.Text = 'Não consegui ler as informações deste link.'
        $ui.PvInfo.Text = 'O download ainda pode funcionar. Se for um post privado, pode ser preciso login.'
        Write-LogFile "Prévia: $($m.Msg)"
        return
    }
    $m.ForPl = $script:pvForPl
    $script:pv = $m
    $script:pvItems = $null; $script:pvSel = $null
    $ui.PvTitle.Text = $m.Title
    if ($m.Thumb) {
        try {
            $bmp = New-Object System.Windows.Media.Imaging.BitmapImage
            $bmp.BeginInit(); $bmp.UriSource = [Uri]$m.Thumb; $bmp.DecodePixelWidth = 320; $bmp.EndInit()
            $ui.PvThumb.Source = $bmp
        } catch {}
    }
    if ($m.IsList) {
        $n = @($m.Entries).Count
        $ui.PvInfo.Text = (@($m.Uploader, "Playlist com $n vídeo(s)") | Where-Object { $_ }) -join '   •   '
        $ui.PvSize.Text = ''
        if ($n -gt 1) {
            $ui.PvPickBtn.Visibility = 'Visible'
            $ui.PvPickBtn.Content = "Escolher vídeos ($n)..."
            $ui.PvPickInfo.Text = 'Todos serão baixados'
            if ($ui.PlaylistChk.Visibility -ne 'Visible' -and $script:site -eq 'YouTube') { $ui.PlaylistChk.Visibility = 'Visible'; $ui.PlaylistChk.IsChecked = $true }
        }
    } else {
        $ui.PvInfo.Text = (@($m.Uploader, $m.Duration) | Where-Object { $_ }) -join '   •   '
        Update-PvSize
    }
}
function Compress-Indices([int[]]$idx) {
    $parts = @(); $i = 0
    while ($i -lt $idx.Count) {
        $a = $idx[$i]; $b = $a
        while ($i + 1 -lt $idx.Count -and $idx[$i + 1] -eq $b + 1) { $i++; $b = $idx[$i] }
        $parts += $(if ($b -gt $a) { "$a-$b" } else { "$a" })
        $i++
    }
    return ($parts -join ',')
}
function Pick-PlaylistItems {
    $ents = @($script:pv.Entries)
    $c = if ($script:isDark) { @{ bg = '#14121C'; card = '#1F1B2C'; ink = '#ECEAF6'; sub = '#A9A4C0'; sec = '#2D2650'; secf = '#CFC4FF' } }
         else { @{ bg = '#F4F5FA'; card = '#FFFFFF'; ink = '#1B1730'; sub = '#6B6880'; sec = '#ECE9FE'; secf = '#4B33C9' } }
    [xml]$px = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Escolher vídeos" Width="600" Height="640" WindowStartupLocation="CenterOwner" Background="$($c.bg)" FontFamily="Segoe UI" FontSize="14" Foreground="$($c.ink)">
  <Grid Margin="18">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <StackPanel>
      <TextBlock Text="Marque os vídeos que você quer baixar" FontSize="18" FontWeight="Bold"/>
      <TextBlock x:Name="PkCount" Foreground="$($c.sub)" Margin="0,4,0,12"/>
    </StackPanel>
    <Border Grid.Row="1" Background="$($c.card)" CornerRadius="10" Padding="8">
      <ListBox x:Name="PkList" BorderThickness="0" Background="Transparent" Foreground="$($c.ink)">
        <ListBox.ItemTemplate>
          <DataTemplate>
            <CheckBox IsChecked="{Binding On, Mode=TwoWay}" Content="{Binding Label}" Foreground="$($c.ink)" Margin="2,3"/>
          </DataTemplate>
        </ListBox.ItemTemplate>
      </ListBox>
    </Border>
    <DockPanel Grid.Row="2" Margin="0,14,0,0">
      <Button x:Name="PkAll" Content="Marcar todos" Padding="14,8" Background="$($c.sec)" Foreground="$($c.secf)" BorderThickness="0"/>
      <Button x:Name="PkNone" Content="Desmarcar todos" Padding="14,8" Margin="8,0,0,0" Background="$($c.sec)" Foreground="$($c.secf)" BorderThickness="0"/>
      <Button x:Name="PkOk" DockPanel.Dock="Right" Content="Confirmar" Padding="22,8" Background="$($script:AccHex)" Foreground="White" BorderThickness="0" FontWeight="SemiBold" IsDefault="True"/>
      <Button x:Name="PkCancel" DockPanel.Dock="Right" Content="Cancelar" Padding="14,8" Margin="0,0,8,0" Background="$($c.sec)" Foreground="$($c.secf)" BorderThickness="0" IsCancel="True"/>
      <Border/>
    </DockPanel>
  </Grid>
</Window>
"@
    $dlg = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $px))
    $dlg.Owner = $win
    $list = New-Object 'System.Collections.ObjectModel.ObservableCollection[HarryPick]'
    for ($i = 0; $i -lt $ents.Count; $i++) {
        $pk = New-Object HarryPick
        $pk.Index = $i + 1
        $pk.Label = ('{0:D2}. {1}' -f ($i + 1), $ents[$i])
        $pk.On = if ($script:pvSel) { [bool]$script:pvSel[$i] } else { $true }
        $list.Add($pk)
    }
    $lb = $dlg.FindName('PkList'); $lb.ItemsSource = $list
    $cnt = $dlg.FindName('PkCount')
    $upd = { $cnt.Text = "$(@($list | Where-Object { $_.On }).Count) de $($list.Count) selecionados" }.GetNewClosure()
    & $upd
    foreach ($pk in $list) { $pk.add_PropertyChanged({ & $upd }.GetNewClosure()) }
    $dlg.FindName('PkAll').Add_Click({ foreach ($pk in $list) { $pk.On = $true } }.GetNewClosure())
    $dlg.FindName('PkNone').Add_Click({ foreach ($pk in $list) { $pk.On = $false } }.GetNewClosure())
    $dlg.FindName('PkOk').Add_Click({ $dlg.DialogResult = $true }.GetNewClosure())
    if (-not $dlg.ShowDialog()) { return }
    $sel = @($list | Where-Object { $_.On } | ForEach-Object { $_.Index })
    if ($sel.Count -eq 0) { [void](Show-Msg 'Nenhum vídeo foi marcado. A seleção anterior foi mantida.' 'Warning'); return }
    $script:pvSel = @($list | ForEach-Object { $_.On })
    if ($sel.Count -eq $list.Count) { $script:pvItems = $null; $ui.PvPickInfo.Text = 'Todos serão baixados' }
    else { $script:pvItems = Compress-Indices $sel; $ui.PvPickInfo.Text = "$($sel.Count) de $($list.Count) selecionados" }
}

# ---------- Atualização pelo GitHub ----------
$script:ghChecked = $false
function Handle-Gh($m) {
    if ($m.Manual) { $ui.GhSaved.Text = '' }
    if (-not $m.Ok) {
        if ($m.Manual) { [void](Show-Msg "Não consegui verificar o GitHub: $($m.Msg)" 'Warning') }
        else { Write-LogFile "GitHub: $($m.Msg)" }
        return
    }
    $v = $null
    try { $v = [version]$m.Version } catch {}
    if ($v -and $v -gt $CurVersion) {
        if ($script:Cfg.AutoUpd -and -not $m.Manual) {
            if (Is-Downloading) { $script:pendingGh = $m; Write-LogFile "GitHub: versão $($m.Version) encontrada; será instalada quando a fila terminar."; return }
            Start-GhAutoUpdate $m
            return
        }
        $notes = "$($m.Notes)".Trim()
        if ($notes.Length -gt 600) { $notes = $notes.Substring(0, 600) + '...' }
        $txt = "Há uma versão nova do Harry Downloads na internet: $($m.Version) (você está usando a $AppVersion)."
        if ($notes) { $txt += "`n`nNovidades:`n$notes" }
        $txt += "`n`nBaixar e atualizar agora? O programa vai fechar e abrir de novo sozinho."
        if ((Show-Msg $txt 'Question' 'YesNo') -eq 'Yes') {
            if (Is-Downloading) { [void](Show-Msg 'Espere o download atual terminar (ou cancele) antes de atualizar.' 'Warning'); return }
            $script:ghBusy = $true
            Start-Bg $JobGhDownload @{ Url = $m.Url; Version = $m.Version; Dest = (Split-Path (Get-DefaultOut) -Parent) }
        }
    } elseif ($m.Manual) {
        [void](Show-Msg "Você já está usando a versão mais recente ($AppVersion).")
    }
}

$script:pendingGh = $null
$script:ghBusy = $false
function Start-GhAutoUpdate($m) {
    if ($script:ghBusy) { return }
    $script:ghBusy = $true
    $script:pendingGh = $null
    Write-LogFile "GitHub: atualizando sozinho para a versão $($m.Version)."
    Show-Toast 'Atualizando o Harry Downloads' "Instalando a versão $($m.Version). O programa vai fechar e abrir de novo sozinho."
    $ui.StatusText.Text = "Atualizando para a versão $($m.Version)..."
    Start-Bg $JobGhDownload @{ Url = $m.Url; Version = $m.Version; Dest = (Split-Path (Get-DefaultOut) -Parent) }
}

# ---------- Relatório de erro ----------
function Get-ToolVersion([string]$exe, [string]$arg) {
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $exe; $psi.Arguments = $arg
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $o = $p.StandardOutput.ReadToEndAsync()
        if (-not $p.WaitForExit(8000)) { try { $p.Kill() } catch {}; return 'não respondeu' }
        return (("$($o.Result)" -split "`r?`n") | Where-Object { $_.Trim() } | Select-Object -First 1)
    } catch { return "erro: $($_.Exception.Message)" }
}
function Get-ReportLines {
    $L = New-Object System.Collections.Generic.List[string]
    $L.Add('RELATÓRIO DO HARRY DOWNLOADS')
    $L.Add(('Gerado em: {0:dd/MM/yyyy HH:mm}' -f (Get-Date)))
    $L.Add("Versão do programa: $AppVersion")
    try { $osi = Get-CimInstance Win32_OperatingSystem; $L.Add("Windows: $($osi.Caption) $($osi.Version) ($($osi.OSArchitecture))") } catch { $L.Add("Windows: $([Environment]::OSVersion.VersionString)") }
    $L.Add("PowerShell: $($PSVersionTable.PSVersion)")
    $L.Add("Pasta do programa: $AppDir")
    $L.Add("Pasta de downloads: $($script:Out)")
    $L.Add("Tema: $($script:Cfg.Theme) | Avisos: $($script:Cfg.Notify) | Detectar link copiado: $($script:Cfg.ClipWatch) | GitHub: $($script:Cfg.GhRepo)")
    $L.Add("OpenSubtitles: chave configurada = $([bool]$script:Os.ApiKey), usuário = $([bool]$script:Os.User) | TMDB: chave configurada = $([bool]$script:Tmdb)")
    $L.Add('')
    $L.Add('--- Ferramentas ---')
    foreach ($t in @(@('yt-dlp.exe', '--version'), @('deno.exe', '--version'), @('ffmpeg.exe', '-version'), @('ffprobe.exe', '-version'))) {
        $p = Join-Path $Tools $t[0]
        if (Test-Path -LiteralPath $p) { $L.Add("$($t[0]): $(Get-ToolVersion $p $t[1])") } else { $L.Add("$($t[0]): NÃO ENCONTRADO") }
    }
    try { $vs = (New-Object -ComObject SAPI.SpVoice).GetVoices(); $L.Add("Vozes SAPI: $($vs.Count)") } catch {}
    $L.Add('')
    $L.Add('--- Tutoriais ---')
    $td = Get-TutDir
    if (Test-Path -LiteralPath $td) { Get-ChildItem -LiteralPath $td -File | ForEach-Object { $L.Add(('{0}  ({1:N0} KB, {2:dd/MM HH:mm})' -f $_.Name, ($_.Length / 1KB), $_.LastWriteTime)) } } else { $L.Add('(pasta não encontrada)') }
    $L.Add('')
    $L.Add('--- Fila ---')
    foreach ($q in $script:queue) { $L.Add("[$($q.State)] $($q.Title) | $($q.Kind) | $($q.Status)") }
    $L.Add('')
    $L.Add('--- Registro (últimas 500 linhas) ---')
    try {
        $lines = @()
        if (Test-Path -LiteralPath "$LogFile.old") { $lines += [IO.File]::ReadAllLines("$LogFile.old", [Text.Encoding]::UTF8) }
        if (Test-Path -LiteralPath $LogFile) { $lines += [IO.File]::ReadAllLines($LogFile, [Text.Encoding]::UTF8) }
        foreach ($linha in ($lines | Select-Object -Last 500)) { $L.Add($linha) }
    } catch { $L.Add("(não consegui ler o registro: $($_.Exception.Message))") }
    return , $L
}
function Make-Report {
    $ui.StatusText.Text = 'Gerando o relatório...'
    $L = Get-ReportLines
    $desk = [Environment]::GetFolderPath('Desktop')
    $file = Join-Path $desk ('Relatorio Harry Downloads {0:yyyy-MM-dd HHmm}.txt' -f (Get-Date))
    [IO.File]::WriteAllLines($file, $L, [Text.Encoding]::UTF8)
    $ui.StatusText.Text = 'Relatório salvo na Área de Trabalho.'
    [void](Show-Msg "Relatório salvo na sua Área de Trabalho:`n$([IO.Path]::GetFileName($file))`n`nMande esse arquivo para mim (no chat) junto com a descrição do problema. Ele não contém suas senhas nem chaves.")
    Start-Process explorer.exe -ArgumentList "/select,`"$file`""
}

