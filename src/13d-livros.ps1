# ---------- Livros grátis ----------
$JobBooks = @'
try { $r = Find-Books $Q $Pt; Send @{ T = 'books'; Seq = $Seq; Ok = $true; Items = $r.Items; Errs = $r.Errs } }
catch { Send @{ T = 'books'; Seq = $Seq; Ok = $false; Msg = "$($_.Exception.Message)" } }
'@
$JobBookFiles = @'
try { $r = Get-IaBookFiles $Ids; Send @{ T = 'bookfiles'; Key = $Key; Files = $r } }
catch { Send @{ T = 'bookfiles'; Key = $Key; Files = $null } }
'@
$JobBookDl = @'
try { Save-Book $Url $Dest; Send @{ T = 'bookdl'; Ok = $true; File = $Dest; Title = $Title; Url = $Url; Fmt = $Fmt } }
catch { Remove-Item -LiteralPath "$Dest.part" -Force -ErrorAction SilentlyContinue; Send @{ T = 'bookdl'; Ok = $false; Msg = "$($_.Exception.Message)" } }
'@
$script:bookSeq = 0
$script:bookSel = $null
$script:bookBusy = $false
$script:bookLast = $null
$script:bookItems = New-Object System.Collections.ObjectModel.ObservableCollection[object]
$ui.BookList.ItemsSource = $script:bookItems
function Start-BookSearch {
    $q = $ui.BookQuery.Text.Trim()
    if (-not $q) { [void](Show-Msg 'Digite o nome de um livro ou de um autor.'); return }
    $script:bookSeq++
    $script:bookItems.Clear()
    Show-BookDetails $null
    $ui.BookInfo.Text = 'Procurando no Project Gutenberg e no Internet Archive...'
    $ui.BookSearchBtn.IsEnabled = $false
    Start-Bg $JobBooks @{ Q = $q; Pt = ($ui.BookLang.SelectedIndex -eq 0); Seq = $script:bookSeq } 'books'
}
function Get-LangName([string]$l) {
    $map = @{ pt = 'português'; por = 'português'; en = 'inglês'; eng = 'inglês'; es = 'espanhol'; spa = 'espanhol'; fr = 'francês'; fre = 'francês'; fra = 'francês'; it = 'italiano'; ita = 'italiano'; de = 'alemão'; ger = 'alemão'; deu = 'alemão'; la = 'latim'; lat = 'latim' }
    return ((@($l -split ',\s*' | Where-Object { $_ } | ForEach-Object { if ($map[$_]) { $map[$_] } else { $_ } }) | Select-Object -Unique) -join ', ')
}
function Handle-Books($m) {
    if ($m.Seq -ne $script:bookSeq) { return }
    $ui.BookSearchBtn.IsEnabled = $true
    if (-not $m.Ok) { $ui.BookInfo.Text = "⚠  Não consegui buscar: $($m.Msg)"; return }
    foreach ($b in @($m.Items)) {
        $b.Lang = Get-LangName $b.Lang
        $sub = (@($b.Author, $b.Year, $b.Lang, $b.Src) | Where-Object { $_ }) -join '   •   '
        $script:bookItems.Add([pscustomobject]@{ B = $b; Title = $b.Title; Sub = $sub; Cover = $(if ($b.Cover) { $b.Cover } else { $null }) })
    }
    $n = $script:bookItems.Count
    $ui.BookInfo.Text = if ($n -gt 0) { "$n livro(s) encontrado(s). Clique em um para ver as opções de download." } elseif (@($m.Errs).Count) { "⚠  Não consegui buscar agora. $(@($m.Errs)[0])" } elseif ($ui.BookLang.SelectedIndex -eq 0) { 'Nada encontrado em português. Tente outro nome, ou escolha "Todos os idiomas".' } else { 'Nada encontrado. Tente o nome do autor, ou outro título.' }
}
function Show-BookDetails($it) {
    $script:bookSel = $it
    $b = if ($it) { $it.B } else { $null }
    $ui.BookTitle.Text = if ($b) { $b.Title } else { 'Escolha um livro' }
    $ui.BookAuthor.Text = if ($b) { $b.Author } else { '' }
    $ui.BookMeta.Text = if ($b) { (@($(if ($b.Year) { "Ano: $($b.Year)" }), $(if ($b.Lang) { "Idioma: $($b.Lang)" }), "Fonte: $($b.Src)") | Where-Object { $_ }) -join "`n" } else { '' }
    $ui.BookCover.Source = $null
    if ($b -and $b.Cover) { try { $bmp = New-Object System.Windows.Media.Imaging.BitmapImage; $bmp.BeginInit(); $bmp.UriSource = [Uri]$b.Cover; $bmp.DecodePixelWidth = 240; $bmp.EndInit(); $ui.BookCover.Source = $bmp } catch {} }
    $ui.BookStatus.Text = ''
    $ui.BookOpenBtn.Visibility = 'Collapsed'
    Update-BookButtons
    if ($b -and $b.Src -eq 'Internet Archive' -and -not $b.Checked) {
        $ui.BookStatus.Text = 'Vendo os formatos disponíveis...'
        Start-Bg $JobBookFiles @{ Ids = [string[]]@($b.Ia); Key = $b.Id } 'books'
    }
}
function Update-BookButtons {
    $b = if ($script:bookSel) { $script:bookSel.B } else { $null }
    $free = -not $script:bookBusy
    $ui.BookEpubBtn.Visibility = if ($b -and $b.Epub) { 'Visible' } else { 'Collapsed' }
    $ui.BookPdfBtn.Visibility = if ($b -and $b.Pdf) { 'Visible' } else { 'Collapsed' }
    $ui.BookTxtBtn.Visibility = if ($b -and $b.Txt) { 'Visible' } else { 'Collapsed' }
    foreach ($n in @('BookEpubBtn', 'BookPdfBtn', 'BookTxtBtn')) { $ui[$n].IsEnabled = $free }
    $ui.BookSiteBtn.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    $ui.BookKindleTip.Visibility = if ($b -and $b.Epub) { 'Visible' } else { 'Collapsed' }
}
function Handle-BookFiles($m) {
    $it = @($script:bookItems | Where-Object { $_.B.Id -eq $m.Key })[0]
    if (-not $it) { return }
    $it.B.Checked = $true
    if ($m.Files) { $it.B.Pdf = $m.Files.Pdf; $it.B.Epub = $m.Files.Epub; $it.B.Txt = $m.Files.Txt; $it.B.Id2 = $m.Files.Id }
    if ([object]::ReferenceEquals($it, $script:bookSel)) {
        $ui.BookStatus.Text = if ($m.Files) { '' } else { 'Este livro não tem arquivo liberado para baixar. Use "Ver no site" para ler online.' }
        Update-BookButtons
    }
}
function Start-BookDownload([string]$fmt) {
    $b = if ($script:bookSel) { $script:bookSel.B } else { $null }
    if (-not $b -or $script:bookBusy) { return }
    $url = switch ($fmt) { 'epub' { $b.Epub } 'pdf' { $b.Pdf } default { $b.Txt } }
    if (-not $url) { return }
    $dir = Join-Path $script:Out 'Livros'
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $nome = if ($b.Author) { "$($b.Title) - $($b.Author)" } else { $b.Title }
    if ($nome.Length -gt 120) { $nome = $nome.Substring(0, 120) }
    $dest = Get-FreePath $dir $nome ".$fmt"
    $script:bookBusy = $true
    Update-BookButtons
    $ui.BookStatus.Text = "Baixando o livro em $($fmt.ToUpper())..."
    Start-Bg $JobBookDl @{ Url = $url; Dest = $dest; Title = $b.Title; Fmt = $fmt } 'bookdl'
}
function Handle-BookDl($m) {
    $script:bookBusy = $false
    Update-BookButtons
    if (-not $m.Ok) {
        $ui.BookStatus.Text = if ("$($m.Msg)" -match '\((403|429|503)\)') { '⚠  O site do livro recusou o download agora (está ocupado ou limitando acessos). Tente de novo em alguns minutos, ou escolha outra versão do mesmo livro na lista.' } else { "⚠  Não consegui baixar: $($m.Msg)" }
        return
    }
    $script:bookLast = $m.File
    $ui.BookStatus.Text = "✔  Pronto! Salvo em: $($m.File)"
    $ui.BookOpenBtn.Visibility = 'Visible'
    try { Add-History $m.Title "Livro ($($m.Fmt.ToUpper()))" $m.Url $m.File ([IO.Path]::GetDirectoryName($m.File)) 'livro' '' '' } catch {}
    if (-not $win.IsActive) { Show-Toast 'Livro baixado' $m.Title }
}
$ui.BookSearchBtn.Add_Click({ Start-BookSearch })
$ui.BookQuery.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { Start-BookSearch } })
$ui.BookList.Add_SelectionChanged({ Show-BookDetails $ui.BookList.SelectedItem })
$ui.BookEpubBtn.Add_Click({ Start-BookDownload 'epub' })
$ui.BookPdfBtn.Add_Click({ Start-BookDownload 'pdf' })
$ui.BookTxtBtn.Add_Click({ Start-BookDownload 'txt' })
$ui.BookSiteBtn.Add_Click({ if ($script:bookSel) { try { Start-Process $script:bookSel.B.Page } catch {} } })
$ui.BookOpenBtn.Add_Click({ if ($script:bookLast) { try { Start-Process -FilePath 'explorer.exe' -ArgumentList "/select,`"$($script:bookLast)`"" } catch {} } })

