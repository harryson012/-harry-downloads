# ---------- Busca rápida e menu do botão direito ----------
# Agendar a fila de downloads
$script:schedAt = $null
function Get-SchedTime([string]$t) {
    if ($t -notmatch '^\s*(\d{1,2})(?:\s*[:hH.]\s*(\d{2}))?\s*h?\s*$') { return $null }
    $h = [int]$matches[1]; $mi = if ($matches[2]) { [int]$matches[2] } else { 0 }
    if ($h -gt 23 -or $mi -gt 59) { return $null }
    $at = (Get-Date).Date.AddHours($h).AddMinutes($mi)
    if ($at -le (Get-Date)) { $at = $at.AddDays(1) }
    return $at
}
function Set-KeepAwake([bool]$on) {
    # Enquanto houver fila agendada, o computador não entra em repouso sozinho
    try { [void][HarryNative.Win]::SetThreadExecutionState($(if ($on) { [uint32]2147483649 } else { [uint32]2147483648 })) } catch {}
}
function Update-SchedLabels {
    $hora = if ($script:schedAt) { $script:schedAt.ToString('HH:mm') } else { '' }
    foreach ($q in $script:queue) { if ($q.State -eq 'pending') { $q.Status = if ($script:schedAt) { "Agendado para $hora" } else { 'Aguardando' } } }
    if ((Is-Downloading) -or $script:schedAt) { Set-Btn $ui.DownloadBtn 0xE710 'Adicionar à fila' } else { Set-Btn $ui.DownloadBtn 0xE896 'Baixar agora' }
}
function Set-Schedule([bool]$on) {
    if ($on) {
        $at = Get-SchedTime $ui.SchedTime.Text
        if (-not $at) { $ui.SchedInfo.Text = '⚠  Digite o horário assim: 02:00'; $script:schedAt = $null; $ui.SchedChk.IsChecked = $false; return }
        $ui.SchedTime.Text = $at.ToString('HH:mm')
        $script:schedAt = $at
        $script:Cfg.SchedAt = $at.ToString('o')
        $dia = if ($at.Date -eq (Get-Date).Date) { 'hoje' } else { 'amanhã' }
        $ui.SchedInfo.Text = "A fila começa $dia às $($at.ToString('HH:mm')). Deixe o computador ligado e o programa aberto (pode ficar perto do relógio)."
        Set-KeepAwake $true
    } else {
        $script:schedAt = $null
        $script:Cfg.SchedAt = ''
        if ($ui.SchedInfo.Text -notlike '⚠*') { $ui.SchedInfo.Text = '' }
        Set-KeepAwake $false
    }
    Save-Config
    Update-SchedLabels
    if (-not $on) { Pump-Queue }
}
$ui.SchedChk.Add_Checked({ Set-Schedule $true })
$ui.SchedChk.Add_Unchecked({ Set-Schedule $false })
$ui.SchedTime.Add_LostFocus({ if ($ui.SchedChk.IsChecked) { Set-Schedule $true } })
function Test-ScheduleDue {
    if ($script:schedAt -and (Get-Date) -ge $script:schedAt) {
        $n = @($script:queue | Where-Object { $_.State -eq 'pending' }).Count
        $ui.SchedChk.IsChecked = $false
        if ($n -gt 0) { Show-Toast 'Downloads agendados' "Começou a fila: $n download(s)." }
    }
}
if ($script:Cfg.SchedAt) {
    try {
        $at = [datetime]::Parse($script:Cfg.SchedAt, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind)
        if ($at -gt (Get-Date)) { $ui.SchedTime.Text = $at.ToString('HH:mm'); $ui.SchedChk.IsChecked = $true } else { $script:Cfg.SchedAt = '' }
    } catch { $script:Cfg.SchedAt = '' }
}

# Menu do botão direito do mouse no Windows (só para este usuário, sem precisar de administrador)
$CtxGroups = [ordered]@{
    pdf   = @{ Ext = @('.pdf'); Itens = @(@('01', 'pdf-juntar', 'Juntar PDFs'), @('02', 'pdf-editar', 'Editar páginas (girar, apagar, reordenar)'), @('03', 'pdf-separar', 'Separar páginas'), @('04', 'pdf-numerar', "Numerar páginas e marca d'água"), @('05', 'pdf-imagens', 'Transformar em imagens'), @('06', 'pdf-senha', 'Colocar ou tirar senha')) }
    img   = @{ Ext = @('.jpg', '.jpeg', '.png', '.bmp', '.gif', '.tif', '.tiff', '.jfif'); Itens = @(@('01', 'img-pdf', 'Converter em PDF'), @('02', 'pdf-juntar', 'Juntar com PDFs')) }
    doc   = @{ Ext = @('.docx', '.doc', '.rtf', '.odt'); Itens = @(, @('01', 'word-pdf', 'Converter em PDF')) }
    media = @{ Ext = $ConvExt; Itens = @(@('01', 'converter', 'Converter vídeo ou áudio'), @('02', 'conv-menor', 'Diminuir vídeo (WhatsApp, e-mail)')) }
}
function Set-ContextMenu([bool]$on) {
    $hk = [Microsoft.Win32.Registry]::CurrentUser
    $exe = Join-Path $AppDir 'Harry Downloads.exe'
    $ps1 = Join-Path $AppDir 'HarryDownloads.ps1'
    if (-not (Test-Path -LiteralPath $ps1)) { $ps1 = $PSCommandPath }
    $cmd = if (Test-Path -LiteralPath $exe) { "`"$exe`"" } else { "`"$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe`" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File `"$ps1`"" }
    $ico = if (Test-Path -LiteralPath $exe) { "`"$exe`",0" } elseif (Test-Path -LiteralPath $IconPath) { $IconPath } else { '' }
    foreach ($g in $CtxGroups.Keys) {
        $menu = "Software\Classes\HarryDownloads.Menu.$g"
        try { $hk.DeleteSubKeyTree($menu, $false) } catch {}
        foreach ($ext in $CtxGroups[$g].Ext) { try { $hk.DeleteSubKeyTree("Software\Classes\SystemFileAssociations\$ext\shell\HarryDownloads", $false) } catch {} }
        if (-not $on) { continue }
        foreach ($it in $CtxGroups[$g].Itens) {
            $k = $hk.CreateSubKey("$menu\shell\$($it[0])_$($it[1])")
            $k.SetValue('MUIVerb', $it[2]); if ($ico) { $k.SetValue('Icon', $ico) }; $k.Close()
            $k = $hk.CreateSubKey("$menu\shell\$($it[0])_$($it[1])\command")
            $k.SetValue('', "$cmd -Acao $($it[1]) -Arquivo `"%1`""); $k.Close()
        }
        foreach ($ext in $CtxGroups[$g].Ext) {
            $k = $hk.CreateSubKey("Software\Classes\SystemFileAssociations\$ext\shell\HarryDownloads")
            $k.SetValue('MUIVerb', 'Harry Downloads'); if ($ico) { $k.SetValue('Icon', $ico) }
            $k.SetValue('ExtendedSubCommandsKey', "HarryDownloads.Menu.$g"); $k.Close()
        }
    }
}
$ui.CtxMenuChk.IsChecked = [bool]$script:Cfg.CtxMenu
$ui.CtxMenuChk.Add_Click({
    $on = [bool]$ui.CtxMenuChk.IsChecked
    try { Set-ContextMenu $on; $script:Cfg.CtxMenu = $on; Save-Config }
    catch { $ui.CtxMenuChk.IsChecked = -not $on; [void](Show-Msg "Não consegui mudar isso: $($_.Exception.Message)" 'Warning') }
})
if ($script:Cfg.CtxMenu -and -not $SelfTest) {
    # Depois da janela aparecer, para não atrasar a abertura
    [void]$win.Dispatcher.BeginInvoke([Action]{ try { Set-ContextMenu $true } catch { Write-LogFile "Menu do botão direito: $($_.Exception.Message)" } }, [System.Windows.Threading.DispatcherPriority]::ApplicationIdle)
}

# Pedidos vindos do botão direito do mouse (cada arquivo chega num arquivinho em "entrada")
function Open-WithAction([string]$a, [string[]]$files) {
    $files = @($files | Where-Object { $_ -and (Test-Path -LiteralPath $_) })
    if ($files.Count -eq 0) { return }
    switch ($a) {
        'pdf-juntar'  { $ui.NavPdf.IsChecked = $true; $ui.PdfModeMerge.IsChecked = $true; [void](Add-PdfListFiles $script:pdfMerge $files (@('.pdf') + $PdfImgExt)) }
        'pdf-separar' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeSplit.IsChecked = $true; Set-SplitFile $files[0] }
        'pdf-editar'  { $ui.NavPdf.IsChecked = $true; $ui.PdfModeEdit.IsChecked = $true; Load-PdfEdit $files[0] }
        'pdf-numerar' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeStamp.IsChecked = $true; Set-StampFile $files[0] }
        'pdf-imagens' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeToImg.IsChecked = $true; Set-ToImgFile $files[0] }
        'pdf-senha'   { $ui.NavPdf.IsChecked = $true; $ui.PdfModeLock.IsChecked = $true; $script:pdfLockSrc = $files[0]; $ui.PdfLockFile.Text = $files[0] }
        'word-pdf'    { $ui.NavPdf.IsChecked = $true; $ui.PdfModeWord.IsChecked = $true; [void](Add-PdfListFiles $script:pdfDocs $files $PdfDocExt) }
        'img-pdf'     { $ui.NavPdf.IsChecked = $true; $ui.PdfModeImg.IsChecked = $true; [void](Add-PdfListFiles $script:pdfImgs $files $PdfImgExt) }
        'converter'   { $ui.NavConv.IsChecked = $true; Add-ConvFiles $files }
        'conv-menor'  { $ui.NavConv.IsChecked = $true; $ui.ConvSmall.IsChecked = $true; Add-ConvFiles $files }
    }
}
function Process-Inbox {
    if (-not (Test-Path -LiteralPath $InboxDir)) { return $false }
    $arqs = @(Get-ChildItem -LiteralPath $InboxDir -Filter '*.txt' -ErrorAction SilentlyContinue | Sort-Object Name)
    if ($arqs.Count -eq 0) { return $false }
    $acts = [ordered]@{}
    foreach ($a in $arqs) {
        try {
            $l = [IO.File]::ReadAllLines($a.FullName, [Text.Encoding]::UTF8)
            Remove-Item -LiteralPath $a.FullName -Force -ErrorAction SilentlyContinue
            if ($l.Count -ge 2) { if (-not $acts.Contains($l[0])) { $acts[$l[0]] = New-Object System.Collections.Generic.List[string] }; $acts[$l[0]].Add($l[1]) }
        } catch {}
    }
    foreach ($k in $acts.Keys) { try { Open-WithAction $k $acts[$k].ToArray() } catch { Write-LogFile "Botão direito ($k): $($_.Exception.Message)" } }
    if (-not $SelfTest) { Show-Main }
    return $true
}

# Busca rápida (Ctrl+K)
function New-PItem([int]$g, [string]$nome, [string]$onde, [string]$k, [scriptblock]$a) { [pscustomobject]@{ Ico = [string][char]$g; Nome = $nome; Onde = $onde; K = $k; A = $a } }
$PaletteItems = @(
    New-PItem 0xE896 'Baixar vídeo ou música' 'Baixar' 'youtube instagram tiktok link download' { $ui.NavDownload.IsChecked = $true; [void]$ui.UrlBox.Focus() }
    New-PItem 0xE77F 'Colar o link copiado' 'Baixar' 'colar link' { $ui.NavDownload.IsChecked = $true; Do-Paste }
    New-PItem 0xE81C 'Agendar downloads' 'Baixar' 'agendar horario madrugada fila' { $ui.NavDownload.IsChecked = $true; [void]$ui.SchedTime.Focus() }
    New-PItem 0xE8B2 'Filmes e séries livres' 'Filmes' 'filme serie dominio publico torrent legenda' { $ui.NavMovies.IsChecked = $true }
    New-PItem 0xE8F1 'Livros grátis' 'Livros' 'livro livros ebook epub pdf ler literatura gutenberg machado' { $ui.NavBooks.IsChecked = $true }
    New-PItem 0xE93E 'Canais seguidos' 'Canais' 'canal playlist seguir youtube' { $ui.NavChannels.IsChecked = $true }
    New-PItem 0xE898 'Enviar arquivos grandes por link' 'Enviar' 'enviar compartilhar link wetransfer' { $ui.NavSend.IsChecked = $true }
    New-PItem 0xEA86 'Juntar PDFs' 'PDF' 'juntar unir mesclar pdf' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeMerge.IsChecked = $true }
    New-PItem 0xE8C6 'Separar páginas do PDF' 'PDF' 'separar dividir extrair paginas pdf' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeSplit.IsChecked = $true }
    New-PItem 0xE7C3 'Editar páginas do PDF (girar, apagar, reordenar)' 'PDF' 'editar girar rotacionar apagar excluir ordem pdf' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeEdit.IsChecked = $true }
    New-PItem 0xE8FD 'Numerar páginas do PDF' 'PDF' 'numero numerar paginas pdf' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeStamp.IsChecked = $true; $ui.PdfNumChk.IsChecked = $true }
    New-PItem 0xE8FD "Marca d'água no PDF" 'PDF' 'marca dagua confidencial pdf carimbo' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeStamp.IsChecked = $true; $ui.PdfMarkChk.IsChecked = $true }
    New-PItem 0xE91B 'PDF em imagens (JPG ou PNG)' 'PDF' 'pdf jpg png imagem foto converter' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeToImg.IsChecked = $true }
    New-PItem 0xEB9F 'JPG e PNG em PDF' 'PDF' 'jpg png imagem foto pdf converter' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeImg.IsChecked = $true }
    New-PItem 0xE8A5 'Word em PDF' 'PDF' 'word docx doc documento rtf odt converter pdf' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeWord.IsChecked = $true }
    New-PItem 0xE72E 'Colocar ou tirar senha do PDF' 'PDF' 'senha proteger desbloquear pdf' { $ui.NavPdf.IsChecked = $true; $ui.PdfModeLock.IsChecked = $true }
    New-PItem 0xE714 'Converter vídeo para MP4' 'Converter' 'converter video mp4 mkv avi mov' { $ui.NavConv.IsChecked = $true; $ui.ConvMp4.IsChecked = $true }
    New-PItem 0xEC4F 'Extrair o áudio em MP3' 'Converter' 'converter mp3 audio musica som' { $ui.NavConv.IsChecked = $true; $ui.ConvMp3.IsChecked = $true }
    New-PItem 0xE8C6 'Diminuir vídeo para WhatsApp ou e-mail' 'Converter' 'diminuir reduzir comprimir compactar video tamanho whatsapp email gmail mb' { $ui.NavConv.IsChecked = $true; $ui.ConvSmall.IsChecked = $true }
    New-PItem 0xE7F6 'Converter para M4A' 'Converter' 'converter m4a audio aac' { $ui.NavConv.IsChecked = $true; $ui.ConvM4a.IsChecked = $true }
    New-PItem 0xE767 'Converter para WAV' 'Converter' 'converter wav audio' { $ui.NavConv.IsChecked = $true; $ui.ConvWav.IsChecked = $true }
    New-PItem 0xE7F4 'Onde assistir' 'Onde assistir' 'netflix streaming filme serie anime' { $ui.NavWatch.IsChecked = $true }
    New-PItem 0xE81C 'Histórico de downloads' 'Histórico' 'historico baixados tocar' { $ui.NavHistory.IsChecked = $true }
    New-PItem 0xE768 'Tutoriais em vídeo' 'Tutoriais' 'tutorial ajuda como usar' { $ui.NavTutorials.IsChecked = $true }
    New-PItem 0xE713 'Configurações' 'Configurações' 'configuracoes opcoes ajustes' { $ui.NavSettings.IsChecked = $true }
    New-PItem 0xE790 'Tema escuro' 'Configurações' 'tema escuro dark noite' { $ui.ThemeBox.SelectedIndex = 2 }
    New-PItem 0xE790 'Tema claro' 'Configurações' 'tema claro light dia' { $ui.ThemeBox.SelectedIndex = 1 }
    New-PItem 0xE838 'Abrir a pasta de downloads' 'Pastas' 'pasta abrir arquivos baixados' { $ui.OpenFolderBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) }
    New-PItem 0xE72C 'Procurar atualizações' 'Configurações' 'atualizar versao nova' { $ui.NavSettings.IsChecked = $true; $ui.GhSaveBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) }
    New-PItem 0xE734 'Ver novidades' 'Configurações' 'novidades versao' { $ui.NewsBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) }
    New-PItem 0xE9D9 'Gerar relatório de erro' 'Ajuda' 'erro problema suporte relatorio' { $ui.NavSettings.IsChecked = $true; $ui.SetReportBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) }
)
function Get-Plain([string]$t) {
    $d = $t.ToLowerInvariant().Normalize([Text.NormalizationForm]::FormD)
    return (-join ($d.ToCharArray() | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne [Globalization.UnicodeCategory]::NonSpacingMark })) -replace "[''']", ''
}
foreach ($p in $PaletteItems) { $p | Add-Member -NotePropertyName Busca -NotePropertyValue (Get-Plain "$($p.Nome) $($p.Onde) $($p.K)") }
function Update-Palette {
    $q = Get-Plain $ui.PaletteBox.Text
    $ws = @($q -split '\s+' | Where-Object { $_ })
    $res = @($PaletteItems | Where-Object { $b = $_.Busca; -not @($ws | Where-Object { $b -notlike "*$_*" }).Count })
    $ui.PaletteList.ItemsSource = $res
    $ui.PaletteHint.Visibility = if ($ui.PaletteBox.Text) { 'Collapsed' } else { 'Visible' }
    $ui.PaletteEmpty.Visibility = if ($res.Count) { 'Collapsed' } else { 'Visible' }
    if ($res.Count) { $ui.PaletteList.SelectedIndex = 0 }
}
function Show-Palette {
    $ui.Palette.Visibility = 'Visible'
    $ui.PaletteBox.Text = ''
    Update-Palette
    [void]$win.Dispatcher.BeginInvoke([Action]{ [void]$ui.PaletteBox.Focus() }, [System.Windows.Threading.DispatcherPriority]::Input)
}
function Hide-Palette { $ui.Palette.Visibility = 'Collapsed' }
function Invoke-PaletteItem($it) {
    if (-not $it) { return }
    Hide-Palette
    try { & $it.A } catch { Write-LogFile "Busca rápida ($($it.Nome)): $($_.Exception.Message)" }
}
$ui.PaletteBtn.Add_Click({ Show-Palette })
$ui.PaletteBox.Add_TextChanged({ Update-Palette })
$ui.PaletteBox.Add_PreviewKeyDown({
    param($s, $e)
    $n = @($ui.PaletteList.ItemsSource).Count
    switch ($e.Key) {
        'Down'   { if ($n) { $ui.PaletteList.SelectedIndex = [Math]::Min($n - 1, $ui.PaletteList.SelectedIndex + 1); $ui.PaletteList.ScrollIntoView($ui.PaletteList.SelectedItem) }; $e.Handled = $true }
        'Up'     { if ($n) { $ui.PaletteList.SelectedIndex = [Math]::Max(0, $ui.PaletteList.SelectedIndex - 1); $ui.PaletteList.ScrollIntoView($ui.PaletteList.SelectedItem) }; $e.Handled = $true }
        'Return' { Invoke-PaletteItem $ui.PaletteList.SelectedItem; $e.Handled = $true }
        'Escape' { Hide-Palette; $e.Handled = $true }
    }
})
$ui.PaletteList.Add_PreviewMouseLeftButtonUp({
    param($s, $e)
    $d = $e.OriginalSource
    try { while ($d -and -not ($d -is [System.Windows.Controls.ListBoxItem])) { $d = [System.Windows.Media.VisualTreeHelper]::GetParent($d) } } catch { $d = $null }
    if ($d) { Invoke-PaletteItem $d.DataContext }
})
$ui.Palette.Add_MouseLeftButtonDown({ param($s, $e) if ([object]::ReferenceEquals($e.OriginalSource, $ui.Palette)) { Hide-Palette } })
$win.Add_PreviewKeyDown({
    param($s, $e)
    if ($e.Key -eq 'K' -and ([System.Windows.Input.Keyboard]::Modifiers -band [System.Windows.Input.ModifierKeys]::Control)) { Show-Palette; $e.Handled = $true }
    elseif ($e.Key -eq 'Escape' -and $ui.Palette.Visibility -eq 'Visible') { Hide-Palette; $e.Handled = $true }
})

