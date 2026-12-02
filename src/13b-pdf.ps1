# ---------- Ferramentas de PDF ----------
$JobPdf = @'
function Status([string]$s, [double]$p = -2) { Send @{ T = 'pdfprog'; S = $s } }
try {
    $files = Invoke-PdfOp $Op $Files $Out $Opt
    Send @{ T = 'pdfdone'; Ok = $true; Op = $Op; Out = $Out; Files = @($files) }
} catch {
    Send @{ T = 'pdfdone'; Ok = $false; Op = $Op; Msg = "$($_.Exception.Message)" }
}
'@
$JobPdfPages = @'
function Status([string]$s, [double]$p = -2) { Send @{ T = 'pdfprog'; S = $s } }
$cb = { param($i, $n, $png) if ($i -eq 0) { Send @{ T = 'pdfpages'; Seq = $Seq; Ok = $true; Count = $n; Src = $Src } } else { Send @{ T = 'pdfthumb'; Seq = $Seq; I = $i; File = $png } } }
try {
    if ($Count) { Send @{ T = 'pdfpages'; Seq = $Seq; Ok = $true; Count = (Get-PdfPageCount $Src); Src = $Src; CountOnly = $true }; return }
    try { [void](Save-PdfThumbs $Src $Dir 220 $cb) }
    catch {
        # Sem o leitor do Windows: mostra as páginas sem miniatura
        $n = Get-PdfPageCount $Src
        Send @{ T = 'pdfpages'; Seq = $Seq; Ok = $true; Count = $n; Src = $Src; NoThumbs = $true; Why = "$($_.Exception.Message)" }
    }
} catch {
    Send @{ T = 'pdfpages'; Seq = $Seq; Ok = $false; Src = $Src; CountOnly = [bool]$Count; Msg = "$($_.Exception.Message)" }
}
'@

$script:pdfMerge = New-Object System.Collections.ObjectModel.ObservableCollection[object]
$script:pdfImgs = New-Object System.Collections.ObjectModel.ObservableCollection[object]
$script:pdfPages = New-Object System.Collections.ObjectModel.ObservableCollection[object]
$script:pdfThumbs = @{}
$script:pdfSeq = 0
$script:pdfBusy = $false
$script:pdfLast = @()
$script:pdfSplitSrc = $null
$script:pdfEditSrc = $null
$ui.PdfMergeList.ItemsSource = $script:pdfMerge
$ui.PdfImgList.ItemsSource = $script:pdfImgs
$ui.PdfPages.ItemsSource = $script:pdfPages
$PdfImgExt = @('.jpg', '.jpeg', '.png', '.bmp', '.gif', '.tif', '.tiff', '.jfif')

function Show-PdfMode {
    $map = @{ PdfModeMerge = 'PdfMerge'; PdfModeSplit = 'PdfSplit'; PdfModeEdit = 'PdfEdit'; PdfModeImg = 'PdfImg'; PdfModeLock = 'PdfLock'; PdfModeStamp = 'PdfStamp'; PdfModeToImg = 'PdfToImg'; PdfModeWord = 'PdfWord' }
    foreach ($k in $map.Keys) { $ui[$map[$k]].Visibility = if ($ui[$k].IsChecked) { 'Visible' } else { 'Collapsed' } }
}
foreach ($k in @('PdfModeMerge', 'PdfModeSplit', 'PdfModeEdit', 'PdfModeImg', 'PdfModeLock', 'PdfModeStamp', 'PdfModeToImg', 'PdfModeWord')) { $ui[$k].Add_Checked({ Show-PdfMode }) }

function Get-FreePath([string]$dir, [string]$name, [string]$ext) {
    $name = Clean $name
    $p = Join-Path $dir "$name$ext"
    $k = 2
    while (Test-Path -LiteralPath $p) { $p = Join-Path $dir "$name ($k)$ext"; $k++ }
    return $p
}
function Add-PdfListFiles($coll, [string[]]$paths, [string[]]$exts) {
    $ign = 0
    foreach ($f in $paths) {
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { continue }
        if ([IO.Path]::GetExtension($f).ToLower() -notin $exts) { $ign++; continue }
        $sz = (Get-Item -LiteralPath $f).Length
        $ico = if ([IO.Path]::GetExtension($f).ToLower() -eq '.pdf') { [string][char]0xEA90 } else { [string][char]0xEB9F }
        $coll.Add([pscustomobject]@{ Path = $f; Ico = $ico; Texto = "$([IO.Path]::GetFileName($f))   ($(Format-Size $sz))" })
    }
    return $ign
}
function Move-PdfListItem($lb, $coll, [int]$dir) {
    $i = $lb.SelectedIndex
    if ($i -lt 0) { return }
    $j = $i + $dir
    if ($j -lt 0 -or $j -ge $coll.Count) { return }
    $coll.Move($i, $j); $lb.SelectedIndex = $j
}
function Pick-Pdf([string]$title, [switch]$Multi, [switch]$Images, [switch]$Mixed) {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = $title
    $dlg.Multiselect = [bool]$Multi
    $dlg.Filter = if ($Mixed) { 'PDF e imagens (PDF, JPG, PNG)|*.pdf;*.jpg;*.jpeg;*.png;*.bmp;*.gif;*.tif;*.tiff;*.jfif|Arquivos PDF (*.pdf)|*.pdf|Imagens JPG e PNG|*.jpg;*.jpeg;*.png' } elseif ($Images) { 'Imagens (JPG, PNG, BMP, GIF, TIFF)|*.jpg;*.jpeg;*.png;*.bmp;*.gif;*.tif;*.tiff;*.jfif|Só JPG|*.jpg;*.jpeg;*.jfif|Só PNG|*.png' } else { 'Arquivos PDF (*.pdf)|*.pdf' }
    if ($dlg.ShowDialog($win)) { return @($dlg.FileNames) }
    return @()
}
function Set-PdfBusy([bool]$b, [string]$msg) {
    $script:pdfBusy = $b
    $ui.PdfResult.Visibility = 'Visible'
    $ui.PdfProgress.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    if ($b) { $ui.PdfDoneBtns.Visibility = 'Collapsed' }
    if ($msg) { $ui.PdfStatus.Text = $msg }
    foreach ($n in @('PdfMergeBtn', 'PdfSplitBtn', 'PdfEditSaveBtn', 'PdfImgBtn', 'PdfLockBtn', 'PdfUnlockBtn')) { $ui[$n].IsEnabled = -not $b }
}
function Start-PdfOp([string]$op, [string[]]$files, [string]$out, $opt) {
    if ($script:pdfBusy) { return }
    Set-PdfBusy $true 'Trabalhando...'
    Start-Bg $JobPdf @{ Op = $op; Files = $files; Out = $out; Opt = $opt } 'pdfop'
}
function Handle-PdfDone($m) {
    Set-PdfBusy $false ''
    if (-not $m.Ok) {
        $ui.PdfStatus.Text = "⚠  Não deu certo: $($m.Msg)"
        return
    }
    $script:pdfLast = @($m.Files)
    $n = $script:pdfLast.Count
    $ui.PdfStatus.Text = switch ($m.Op) {
        'merge'  { "✔  Pronto! Os PDFs foram juntados em: $($m.Out)" }
        'split'  { "✔  Pronto! $n arquivo(s) criados na pasta: $($m.Out)" }
        'pages'  { "✔  Pronto! PDF editado salvo em: $($m.Out)" }
        'images' { "✔  Pronto! PDF criado em: $($m.Out)" }
        'imageseach' { "✔  Pronto! $n PDF(s) criados ao lado das imagens, na pasta: $($m.Out)" }
        'word'   { if ($n -eq 1) { "✔  Pronto! PDF criado em: $($script:pdfLast[0])" } else { "✔  Pronto! $n PDF(s) criados ao lado dos documentos, na pasta: $($m.Out)" } }
        'toimages' { "✔  Pronto! $n imagem(ns) criadas na pasta: $($m.Out)" }
        'stamp'  { "✔  Pronto! PDF salvo em: $($m.Out)" }
        'lock'   { "✔  Pronto! Cópia com senha salva em: $($m.Out)" }
        'unlock' { "✔  Pronto! Cópia sem senha salva em: $($m.Out)" }
        default  { '✔  Pronto!' }
    }
    if ($m.Op -eq 'word' -and $script:pdfLast.Count -eq 1) { $m.Out = $script:pdfLast[0] }
    if ($m.Op -in @('split', 'imageseach', 'toimages') -or ($m.Op -eq 'word' -and $script:pdfLast.Count -gt 1)) { Set-Btn $ui.PdfOpenBtn 0xE838 'Abrir a pasta'; $ui.PdfFolderBtn.Visibility = 'Collapsed' }
    else { Set-Btn $ui.PdfOpenBtn 0xE8E5 'Abrir PDF'; $ui.PdfFolderBtn.Visibility = 'Visible' }
    $ui.PdfDoneBtns.Visibility = 'Visible'
    $script:pdfLastOut = $m.Out
}
$ui.PdfOpenBtn.Add_Click({ if ($script:pdfLastOut) { try { Start-Process -FilePath $script:pdfLastOut } catch { [void](Show-Msg "Não consegui abrir: $($_.Exception.Message)" 'Warning') } } })
$ui.PdfFolderBtn.Add_Click({ if ($script:pdfLastOut) { try { Start-Process -FilePath 'explorer.exe' -ArgumentList "/select,`"$($script:pdfLastOut)`"" } catch {} } })

# Juntar
$ui.PdfMergeAddBtn.Add_Click({ [void](Add-PdfListFiles $script:pdfMerge (Pick-Pdf 'Escolha os PDFs e imagens para juntar' -Multi -Mixed) (@('.pdf') + $PdfImgExt)) })
$ui.PdfMergeUpBtn.Add_Click({ Move-PdfListItem $ui.PdfMergeList $script:pdfMerge -1 })
$ui.PdfMergeDownBtn.Add_Click({ Move-PdfListItem $ui.PdfMergeList $script:pdfMerge 1 })
$ui.PdfMergeRemoveBtn.Add_Click({ $x = $ui.PdfMergeList.SelectedItem; if ($x) { [void]$script:pdfMerge.Remove($x) } })
$ui.PdfMergeClearBtn.Add_Click({ $script:pdfMerge.Clear() })
$ui.PdfMergeBtn.Add_Click({
    if ($script:pdfMerge.Count -lt 2) { [void](Show-Msg 'Adicione pelo menos 2 arquivos (PDFs ou imagens) para juntar.'); return }
    $f = @($script:pdfMerge | ForEach-Object { $_.Path })
    $out = Get-FreePath ([IO.Path]::GetDirectoryName($f[0])) 'PDFs juntos' '.pdf'
    Start-PdfOp 'merge' $f $out @{}
})

# Fotos em PDF
$ui.PdfImgAddBtn.Add_Click({ [void](Add-PdfListFiles $script:pdfImgs (Pick-Pdf 'Escolha as imagens JPG ou PNG' -Multi -Images) $PdfImgExt) })
$ui.PdfImgUpBtn.Add_Click({ Move-PdfListItem $ui.PdfImgList $script:pdfImgs -1 })
$ui.PdfImgDownBtn.Add_Click({ Move-PdfListItem $ui.PdfImgList $script:pdfImgs 1 })
$ui.PdfImgRemoveBtn.Add_Click({ $x = $ui.PdfImgList.SelectedItem; if ($x) { [void]$script:pdfImgs.Remove($x) } })
$ui.PdfImgClearBtn.Add_Click({ $script:pdfImgs.Clear() })
$ui.PdfImgBtn.Add_Click({
    if ($script:pdfImgs.Count -lt 1) { [void](Show-Msg 'Adicione pelo menos uma imagem JPG ou PNG.'); return }
    $f = @($script:pdfImgs | ForEach-Object { $_.Path })
    if ($ui.PdfImgEach.IsChecked) { Start-PdfOp 'imageseach' $f ([IO.Path]::GetDirectoryName($f[0])) @{}; return }
    $nome = if ($f.Count -eq 1) { [IO.Path]::GetFileNameWithoutExtension($f[0]) } else { 'Imagens em PDF' }
    $out = Get-FreePath ([IO.Path]::GetDirectoryName($f[0])) $nome '.pdf'
    Start-PdfOp 'images' $f $out @{}
})

# Separar
function Set-SplitFile([string]$f) {
    $script:pdfSplitSrc = $f
    $ui.PdfSplitFile.Text = $f
    $ui.PdfSplitInfo.Text = 'Contando as páginas...'
    $script:pdfSeq++
    Start-Bg $JobPdfPages @{ Src = $f; Seq = $script:pdfSeq; Count = $true; Dir = '' } 'pdf'
}
$ui.PdfSplitPickBtn.Add_Click({ $f = @(Pick-Pdf 'Escolha o PDF para separar'); if ($f.Count) { Set-SplitFile $f[0] } })
$ui.PdfSplitPages.Add_GotFocus({ $ui.PdfSplitRange.IsChecked = $true })
$ui.PdfSplitN.Add_GotFocus({ $ui.PdfSplitEvery.IsChecked = $true })
$ui.PdfSplitBtn.Add_Click({
    $f = $script:pdfSplitSrc
    if (-not $f) { [void](Show-Msg 'Escolha primeiro o PDF que vai ser separado.'); return }
    $opt = @{ Mode = 'each' }
    if ($ui.PdfSplitEvery.IsChecked) {
        $k = 0
        if (-not [int]::TryParse($ui.PdfSplitN.Text.Trim(), [ref]$k) -or $k -lt 1) { [void](Show-Msg 'Digite de quantas em quantas páginas dividir (um número, como 2).'); return }
        $opt = @{ Mode = 'every'; Every = $k }
    } elseif ($ui.PdfSplitRange.IsChecked) {
        if (-not (Test-PageRange $ui.PdfSplitPages.Text)) { [void](Show-Msg 'Digite as páginas assim: 1-3, 5, 8'); return }
        $opt = @{ Mode = 'range'; Range = $ui.PdfSplitPages.Text }
    }
    $base = [IO.Path]::GetFileNameWithoutExtension($f)
    $out = Get-FreePath ([IO.Path]::GetDirectoryName($f)) "$base - separado" ''
    Start-PdfOp 'split' @($f) $out $opt
})

# Editar páginas
function Load-PdfEdit([string]$f) {
    $script:pdfEditSrc = $f
    $ui.PdfEditFile.Text = $f
    $script:pdfPages.Clear()
    $script:pdfThumbs = @{}
    $ui.PdfEditInfo.Text = 'Abrindo o PDF e preparando as miniaturas...'
    $script:pdfSeq++
    $h = [BitConverter]::ToString((New-Object Security.Cryptography.SHA1Managed).ComputeHash([Text.Encoding]::UTF8.GetBytes("$f|$((Get-Item -LiteralPath $f).LastWriteTimeUtc.Ticks)"))).Replace('-', '').Substring(0, 12)
    $dir = Join-Path $AppDir "cache\pdf-$h"
    Start-Bg $JobPdfPages @{ Src = $f; Seq = $script:pdfSeq; Count = $false; Dir = $dir } 'pdf'
}
function Update-PdfEditInfo {
    $n = $script:pdfPages.Count
    $s = $ui.PdfPages.SelectedItems.Count
    $ui.PdfEditInfo.Text = if ($n -eq 0) { 'Escolha um PDF. Clique nas páginas para selecionar (Ctrl ou Shift para várias).' } else { "$n página(s) • $s selecionada(s). Clique nas páginas para selecionar (Ctrl ou Shift para várias)." }
}
function Reset-PdfPages([int]$n) {
    $script:pdfPages.Clear()
    for ($i = 1; $i -le $n; $i++) {
        $p = New-Object HarryPage
        $p.N = $i
        if ($script:pdfThumbs[$i]) { $p.Thumb = $script:pdfThumbs[$i] }
        $script:pdfPages.Add($p)
    }
    Update-PdfEditInfo
}
function Handle-PdfPages($m) {
    if ($m.Seq -ne $script:pdfSeq) { return }
    if ($m.CountOnly) {
        $ui.PdfSplitInfo.Text = if ($m.Ok) { "$($m.Count) página(s)." } else { "⚠  $($m.Msg)" }
        return
    }
    if (-not $m.Ok) { $ui.PdfEditInfo.Text = "⚠  Não consegui abrir: $($m.Msg)"; return }
    if ($m.NoThumbs -and $m.Why) { Add-Log "Miniaturas do PDF indisponíveis: $($m.Why)" }
    $script:pdfCount = [int]$m.Count
    Reset-PdfPages $m.Count
}
function Handle-PdfThumb($m) {
    if ($m.Seq -ne $script:pdfSeq) { return }
    $script:pdfThumbs[[int]$m.I] = $m.File
    foreach ($p in $script:pdfPages) { if ($p.N -eq [int]$m.I) { $p.Thumb = $m.File } }
}
function Get-PdfSelIdx { return @($ui.PdfPages.SelectedItems | ForEach-Object { $script:pdfPages.IndexOf($_) } | Sort-Object) }
$ui.PdfEditPickBtn.Add_Click({ $f = @(Pick-Pdf 'Escolha o PDF para editar'); if ($f.Count) { Load-PdfEdit $f[0] } })
$ui.PdfPages.Add_SelectionChanged({ Update-PdfEditInfo })
$ui.PdfRotLBtn.Add_Click({ foreach ($p in @($ui.PdfPages.SelectedItems)) { $p.Rot = ($p.Rot + 270) % 360 } })
$ui.PdfRotRBtn.Add_Click({ foreach ($p in @($ui.PdfPages.SelectedItems)) { $p.Rot = ($p.Rot + 90) % 360 } })
$ui.PdfMoveLBtn.Add_Click({
    $sel = @($ui.PdfPages.SelectedItems)
    foreach ($i in (Get-PdfSelIdx)) { if ($i -gt 0 -and -not ($sel -contains $script:pdfPages[$i - 1])) { $script:pdfPages.Move($i, $i - 1) } }
    foreach ($p in $sel) { [void]$ui.PdfPages.SelectedItems.Add($p) }
})
$ui.PdfMoveRBtn.Add_Click({
    $sel = @($ui.PdfPages.SelectedItems)
    $idx = @(Get-PdfSelIdx); [array]::Reverse($idx)
    foreach ($i in $idx) { if ($i -lt $script:pdfPages.Count - 1 -and -not ($sel -contains $script:pdfPages[$i + 1])) { $script:pdfPages.Move($i, $i + 1) } }
    foreach ($p in $sel) { [void]$ui.PdfPages.SelectedItems.Add($p) }
})
$ui.PdfDelBtn.Add_Click({
    $sel = @($ui.PdfPages.SelectedItems)
    if ($sel.Count -eq 0) { return }
    if ($sel.Count -ge $script:pdfPages.Count) { [void](Show-Msg 'O PDF precisa ficar com pelo menos uma página.'); return }
    foreach ($p in $sel) { [void]$script:pdfPages.Remove($p) }
    Update-PdfEditInfo
})
$ui.PdfResetBtn.Add_Click({ if ($script:pdfCount) { Reset-PdfPages $script:pdfCount } })
function Get-PdfEditOpt {
    $order = @(); $rot = @(); $k = 0
    foreach ($p in $script:pdfPages) { $k++; $order += $p.N; if ($p.Rot) { $rot += "$($p.Rot):$k" } }
    return @{ Order = ($order -join ','); Rot = $rot }
}
$ui.PdfEditSaveBtn.Add_Click({
    if (-not $script:pdfEditSrc -or $script:pdfPages.Count -eq 0) { [void](Show-Msg 'Escolha primeiro o PDF que vai ser editado.'); return }
    $f = $script:pdfEditSrc
    $base = [IO.Path]::GetFileNameWithoutExtension($f)
    $out = Get-FreePath ([IO.Path]::GetDirectoryName($f)) "$base (editado)" '.pdf'
    Start-PdfOp 'pages' @($f) $out (Get-PdfEditOpt)
})

# Senha
$script:pdfLockSrc = $null
$ui.PdfLockPickBtn.Add_Click({ $f = @(Pick-Pdf 'Escolha o PDF'); if ($f.Count) { $script:pdfLockSrc = $f[0]; $ui.PdfLockFile.Text = $f[0] } })
foreach ($b in @('PdfLockBtn', 'PdfUnlockBtn')) {
    $ui[$b].Add_Click({
        param($s, $e)
        $f = $script:pdfLockSrc
        if (-not $f) { [void](Show-Msg 'Escolha primeiro o PDF.'); return }
        $pw = $ui.PdfLockPw.Text
        if (-not $pw) { [void](Show-Msg 'Digite a senha.'); return }
        $op = if ($s -eq $ui.PdfLockBtn) { 'lock' } else { 'unlock' }
        $base = [IO.Path]::GetFileNameWithoutExtension($f)
        $suf = if ($op -eq 'lock') { 'com senha' } else { 'sem senha' }
        $out = Get-FreePath ([IO.Path]::GetDirectoryName($f)) "$base ($suf)" '.pdf'
        Start-PdfOp $op @($f) $out @{ Pw = $pw }
    })
}

# Arrastar arquivos para a aba de PDF: vai para a opção aberta
$ui.PdfDrop.Add_DragOver({ param($s, $e) if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) { $e.Effects = 'Copy' } else { $e.Effects = 'None' }; $e.Handled = $true })
$ui.PdfDrop.Add_Drop({
    param($s, $e)
    $f = [string[]]$e.Data.GetData([Windows.DataFormats]::FileDrop)
    if (-not $f) { return }
    $docs = @($f | Where-Object { [IO.Path]::GetExtension($_).ToLower() -in $PdfDocExt })
    if ($docs.Count -gt 0) { $ui.PdfModeWord.IsChecked = $true; [void](Add-PdfListFiles $script:pdfDocs $docs $PdfDocExt); return }
    $pdfs = @($f | Where-Object { [IO.Path]::GetExtension($_).ToLower() -eq '.pdf' })
    $imgs = @($f | Where-Object { [IO.Path]::GetExtension($_).ToLower() -in $PdfImgExt })
    if ($imgs.Count -gt 0 -and $pdfs.Count -eq 0 -and -not $ui.PdfModeMerge.IsChecked) { $ui.PdfModeImg.IsChecked = $true; [void](Add-PdfListFiles $script:pdfImgs $imgs $PdfImgExt); return }
    if ($ui.PdfModeMerge.IsChecked -or ($imgs.Count -gt 0 -and $pdfs.Count -gt 0)) { $ui.PdfModeMerge.IsChecked = $true; [void](Add-PdfListFiles $script:pdfMerge @($f | Where-Object { [IO.Path]::GetExtension($_).ToLower() -in (@('.pdf') + $PdfImgExt) }) (@('.pdf') + $PdfImgExt)); return }
    if ($pdfs.Count -eq 0) { return }
    if ($ui.PdfModeSplit.IsChecked) { Set-SplitFile $pdfs[0] }
    elseif ($ui.PdfModeEdit.IsChecked) { Load-PdfEdit $pdfs[0] }
    elseif ($ui.PdfModeLock.IsChecked) { $script:pdfLockSrc = $pdfs[0]; $ui.PdfLockFile.Text = $pdfs[0] }
    elseif ($ui.PdfModeStamp.IsChecked) { Set-StampFile $pdfs[0] }
    elseif ($ui.PdfModeToImg.IsChecked) { Set-ToImgFile $pdfs[0] }
    else { $ui.PdfModeMerge.IsChecked = $true; [void](Add-PdfListFiles $script:pdfMerge $pdfs @('.pdf')) }
})

# Word em PDF
$PdfDocExt = @('.docx', '.doc', '.docm', '.dotx', '.rtf', '.odt', '.txt')
$script:pdfDocs = New-Object System.Collections.ObjectModel.ObservableCollection[object]
$ui.PdfWordList.ItemsSource = $script:pdfDocs
$script:wordEng = $null
function Update-WordEngine {
    $script:wordEng = Get-WordEngine
    if ($script:wordEng) {
        $ui.PdfWordEngine.Text = "Vai usar o $($script:wordEng.Name), que está instalado neste computador."
        $ui.PdfWordGetLoBtn.Visibility = 'Collapsed'
    } else {
        $ui.PdfWordEngine.Text = '⚠  Para converter documentos, o programa usa o Microsoft Word ou o LibreOffice, e nenhum dos dois está instalado. O LibreOffice é gratuito: instale e volte aqui.'
        $ui.PdfWordGetLoBtn.Visibility = 'Visible'
    }
}
$ui.PdfModeWord.Add_Checked({ Update-WordEngine })
$ui.PdfWordGetLoBtn.Add_Click({ try { Start-Process 'https://www.libreoffice.org/download/download-libreoffice/' } catch {} })
$ui.PdfWordAddBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Escolha os documentos'
    $dlg.Multiselect = $true
    $dlg.Filter = 'Documentos (Word, RTF, ODT, TXT)|*.docx;*.doc;*.docm;*.dotx;*.rtf;*.odt;*.txt|Todos os arquivos|*.*'
    if ($dlg.ShowDialog($win)) { [void](Add-PdfListFiles $script:pdfDocs $dlg.FileNames $PdfDocExt) }
})
$ui.PdfWordRemoveBtn.Add_Click({ $x = $ui.PdfWordList.SelectedItem; if ($x) { [void]$script:pdfDocs.Remove($x) } })
$ui.PdfWordClearBtn.Add_Click({ $script:pdfDocs.Clear() })
$ui.PdfWordBtn.Add_Click({
    if ($script:pdfDocs.Count -lt 1) { [void](Show-Msg 'Adicione pelo menos um documento.'); return }
    Update-WordEngine
    if (-not $script:wordEng) { [void](Show-Msg 'Instale o LibreOffice (gratuito) ou o Microsoft Word para converter documentos em PDF.' 'Warning'); return }
    $f = @($script:pdfDocs | ForEach-Object { $_.Path })
    Start-PdfOp 'word' $f ([IO.Path]::GetDirectoryName($f[0])) @{}
})

# Numerar e marca d'água / PDF em imagens
$script:pdfStampSrc = $null
$script:pdfToImgSrc = $null
function Set-StampFile([string]$f) { $script:pdfStampSrc = $f; $ui.PdfStampFile.Text = $f }
function Set-ToImgFile([string]$f) { $script:pdfToImgSrc = $f; $ui.PdfToImgFile.Text = $f }
$ui.PdfStampPickBtn.Add_Click({ $f = @(Pick-Pdf 'Escolha o PDF'); if ($f.Count) { Set-StampFile $f[0] } })
$ui.PdfToImgPickBtn.Add_Click({ $f = @(Pick-Pdf 'Escolha o PDF'); if ($f.Count) { Set-ToImgFile $f[0] } })
$ui.PdfMarkOpts.IsEnabled = $false
$ui.PdfNumChk.Add_Checked({ $ui.PdfNumOpts.IsEnabled = $true }); $ui.PdfNumChk.Add_Unchecked({ $ui.PdfNumOpts.IsEnabled = $false })
$ui.PdfMarkChk.Add_Checked({ $ui.PdfMarkOpts.IsEnabled = $true }); $ui.PdfMarkChk.Add_Unchecked({ $ui.PdfMarkOpts.IsEnabled = $false })
function Get-StampOpt {
    $num = [bool]$ui.PdfNumChk.IsChecked
    $mark = [bool]$ui.PdfMarkChk.IsChecked
    if (-not $num -and -not $mark) { throw 'Ligue "Numerar as páginas" ou "Colocar marca d''água".' }
    $st = 0
    if ($num -and (-not [int]::TryParse($ui.PdfNumStart.Text.Trim(), [ref]$st) -or $st -lt 1)) { throw 'Em "Numerar a partir da página", digite um número (1 numera todas).' }
    if ($mark -and -not $ui.PdfMarkText.Text.Trim()) { throw 'Digite o texto da marca d''água.' }
    return @{ Numbers = $num; Start = [Math]::Max(1, $st)
              Format = @('num', 'de', 'barra')[[Math]::Max(0, $ui.PdfNumFmt.SelectedIndex)]
              Pos = @('center', 'right', 'topright')[[Math]::Max(0, $ui.PdfNumPos.SelectedIndex)]
              Mark = $(if ($mark) { $ui.PdfMarkText.Text.Trim() } else { $null }) }
}
$ui.PdfStampBtn.Add_Click({
    $f = $script:pdfStampSrc
    if (-not $f) { [void](Show-Msg 'Escolha primeiro o PDF.'); return }
    try { $opt = Get-StampOpt } catch { [void](Show-Msg "$($_.Exception.Message)"); return }
    $suf = if ($opt.Numbers -and $opt.Mark) { "numerado e com marca d'água" } elseif ($opt.Numbers) { 'numerado' } else { "com marca d'água" }
    $out = Get-FreePath ([IO.Path]::GetDirectoryName($f)) "$([IO.Path]::GetFileNameWithoutExtension($f)) ($suf)" '.pdf'
    Start-PdfOp 'stamp' @($f) $out $opt
})
$ui.PdfToImgBtn.Add_Click({
    $f = $script:pdfToImgSrc
    if (-not $f) { [void](Show-Msg 'Escolha primeiro o PDF.'); return }
    $out = Get-FreePath ([IO.Path]::GetDirectoryName($f)) "$([IO.Path]::GetFileNameWithoutExtension($f)) - imagens" ''
    $opt = @{ Fmt = $(if ($ui.PdfToImgPng.IsChecked) { 'png' } else { 'jpg' }); Dpi = @(150, 300, 96)[[Math]::Max(0, $ui.PdfToImgDpi.SelectedIndex)] }
    Start-PdfOp 'toimages' @($f) $out $opt
})


