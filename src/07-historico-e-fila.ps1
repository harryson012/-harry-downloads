# ---------- Histórico ----------
$HistPath = Join-Path $AppDir 'historico.json'
$script:hist = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
function Load-History {
    try {
        if (Test-Path -LiteralPath $HistPath) {
            $arr = [IO.File]::ReadAllText($HistPath, [Text.Encoding]::UTF8) | ConvertFrom-Json
            foreach ($h in @($arr)) { if ($h) { $script:hist.Add($h) } }
        }
    } catch {}
    $ui.HistList.ItemsSource = $script:hist
}
function Save-History {
    try {
        New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
        $json = ConvertTo-Json -InputObject @($script:hist | Select-Object -First 500) -Depth 4
        [IO.File]::WriteAllText($HistPath, $json, [Text.Encoding]::UTF8)
    } catch {}
}
function Add-History($title, $kind, $url, $file, $folder, $mode, $quality, $bitrate) {
    $h = [pscustomobject]@{
        Data = (Get-Date).ToString('dd/MM/yyyy HH:mm'); Titulo = "$title"; Tipo = "$kind"; Url = "$url"
        Arquivo = "$file"; Pasta = "$folder"; Mode = "$mode"; Quality = "$quality"; Bitrate = "$bitrate"
    }
    $script:hist.Insert(0, $h)
    while ($script:hist.Count -gt 500) { $script:hist.RemoveAt($script:hist.Count - 1) }
    Save-History
}

# ---------- Fila ----------
$script:queue = New-Object 'System.Collections.ObjectModel.ObservableCollection[HarryItem]'
$script:curItem = $null
$script:toolsReady = $false
$script:batch = @{ N = 0; Ok = 0 }
function New-QItem($url, $mode, $q, $br, $pl, $subs, $items, $cs, $ce, $title) {
    $it = New-Object HarryItem
    $it.Url = $url; $it.Mode = $mode; $it.Quality = $q; $it.Bitrate = $br
    $it.Playlist = [bool]$pl; $it.Subs = [bool]$subs; $it.Items = $items; $it.ClipStart = $cs; $it.ClipEnd = $ce
    $site = Get-Site $url
    $k = switch ($mode) { 'video' { 'Vídeo' } 'mp3' { 'MP3' } default { 'M4A' } }
    if ($site -eq 'Spotify') { $k = "Spotify • MP3 $($br)k" }
    elseif ($mode -eq 'video' -and $q -and $site -notin @('Instagram', 'Twitter', 'TikTok', 'Facebook')) { $k += " • $($q)p" }
    elseif ($mode -eq 'mp3') { $k += " • $br kbps" }
    if ($items) { $k += ' • vídeos escolhidos' } elseif ($pl) { $k += ' • playlist' }
    if ($cs -or $ce) { $k += " • trecho $(if ($cs) { $cs } else { '0:00' })–$(if ($ce) { $ce } else { 'fim' })" }
    $it.Kind = $k
    $it.Glyph = if ($mode -eq 'video') { [string][char]0xE714 } else { [string][char]0xEC4F }
    if ($script:pv -and $script:pv.Thumb -and $script:pv.Url -eq $url) { $it.Thumb = [string]$script:pv.Thumb }
    $it.Title = $title
    $it.State = 'pending'
    $it.Status = 'Aguardando'
    $it.Percent = 0
    return $it
}
function Add-QueueItem($it) {
    $script:queue.Add($it)
    $ui.QueueCard.Visibility = 'Visible'
    Pump-Queue
}
function Get-ItemOut($it) {
    if ($it.Folder) { return $it.Folder }
    if (-not $script:Cfg.Organize) { return $script:Out }
    $site = Get-Site $it.Url
    $tipo = if ($it.Mode -eq 'video') { 'Vídeos' } else { 'Músicas' }
    $nome = switch ($site) { 'Outro' { 'Outros sites' } 'Twitter' { 'Twitter (X)' } default { $site } }
    return (Join-Path (Join-Path $script:Out $tipo) $nome)
}
function Update-QueueStatus {
    $n = $script:running.Count
    if ($n -eq 0) { return }
    $rs = @($script:running.Values)
    if ($n -eq 1) {
        $r = $rs[0]
        $ui.StatusText.Text = $r.Item.Status
        if ($r.V -ge 0) { $ui.Progress.IsIndeterminate = $false; $ui.Progress.Value = $r.V } else { $ui.Progress.IsIndeterminate = $true }
    } else {
        $known = @($rs | Where-Object { $_.V -ge 0 })
        $ui.StatusText.Text = "Baixando $n itens ao mesmo tempo..."
        if ($known.Count -gt 0) {
            $ui.Progress.IsIndeterminate = $false
            $ui.Progress.Value = (($known | ForEach-Object { $_.V } | Measure-Object -Average).Average)
        } else { $ui.Progress.IsIndeterminate = $true }
    }
}
function Start-QueueJob($it) {
    $script:jobSeq++
    $id = [int]$script:jobSeq
    $js = [hashtable]::Synchronized(@{
        Queue = $sync.Queue; Cancel = $false; Proc = $null; HasFF = $sync.HasFF; Prefix = ''; Note = ''
        PrintFile = $null; SpTitle = $null; JobId = $id; ToolsUpdated = $false; LastErr = ''
    })
    $script:running[$id] = @{ Item = $it; Sync = $js; V = -1 }
    $it.State = 'running'
    Save-Queue
    $it.Status = 'Iniciando...'
    $it.Percent = 0
    $out = Get-ItemOut $it
    try { New-Item -ItemType Directory -Force -Path $out | Out-Null } catch {}
    Add-Log ''
    Add-Log "=== $($it.Title) ==="
    $organized = [bool]($script:Cfg.Organize -or $it.Folder)
    Start-Bg $JobMedia @{ sync = $js; Url = $it.Url; Mode = $it.Mode; Quality = $it.Quality; Bitrate = $it.Bitrate; Playlist = $it.Playlist
                          Subs = $it.Subs; Items = $it.Items; ClipStart = $it.ClipStart; ClipEnd = $it.ClipEnd; Out = $out
                          Organized = $organized; Archive = $it.Archive } 'q' $id
}
$script:jobSeq = 0
function Pump-Queue {
    if (-not $script:toolsReady -or $script:dlRunning) { return }
    if ($script:schedAt -and (Get-Date) -lt $script:schedAt) {
        $np = @($script:queue | Where-Object { $_.State -eq 'pending' }).Count
        foreach ($q in $script:queue) { if ($q.State -eq 'pending') { $q.Status = "Agendado para $($script:schedAt.ToString('HH:mm'))" } }
        if ($np -gt 0 -and $script:running.Count -eq 0) { $ui.StatusText.Text = "Fila agendada: $np download(s) começam às $($script:schedAt.ToString('HH:mm'))." }
        if ($script:running.Count -gt 0) { Set-Busy $true; Update-QueueStatus }
        return
    }
    $max = [Math]::Min(3, [Math]::Max(1, [int]$script:Cfg.Parallel))
    while ($script:running.Count -lt $max) {
        $next = $null
        foreach ($q in $script:queue) { if ($q.State -eq 'pending') { $next = $q; break } }
        if (-not $next) { break }
        Start-QueueJob $next
    }
    if ($script:running.Count -gt 0) { Set-Busy $true; Update-QueueStatus; return }
    Set-Busy $false
    if ($script:pendingGh) { Start-GhAutoUpdate $script:pendingGh }
    if ($script:batch.N -gt 1) {
        $ui.StatusText.Text = "✔  Fila concluída: $($script:batch.Ok) de $($script:batch.N) downloads deram certo."
        if (-not $win.IsActive) { Show-Toast 'Fila concluída' "$($script:batch.Ok) de $($script:batch.N) downloads deram certo." }
    }
    $script:batch = @{ N = 0; Ok = 0 }
}
function Cancel-Job($r) {
    if (-not $r) { return }
    $r.Sync.Cancel = $true
    $r.Item.Status = 'Cancelando...'
    $p = $r.Sync.Proc
    if ($p) { try { Start-Process taskkill.exe -ArgumentList "/PID $($p.Id) /T /F" -WindowStyle Hidden } catch {} }
}
function Finish-QueueItem($m) {
    $r = $null
    if ($m.J -and $script:running.ContainsKey([int]$m.J)) { $r = $script:running[[int]$m.J]; $script:running.Remove([int]$m.J) }
    if (-not $r) { Pump-Queue; return }
    $it = $r.Item
    $script:queueDirty = $true
    if ($m.ToolsUpd) { $script:Cfg.ToolsUpd = (Get-Date).ToString('o'); try { Save-Config } catch {} }
    $script:batch.N++
    $files = @($m.Files | Where-Object { $_ })
    $multi = $script:running.Count -gt 0
    if ($m.Ok) {
        $script:batch.Ok++
        if ($m.SpTitle) { $it.Title = $m.SpTitle }
        elseif (($it.Title -eq $it.Url -or $it.Title -like '🔗*') -and $files.Count -eq 1) { $it.Title = [IO.Path]::GetFileNameWithoutExtension($files[0]) }
        $it.State = 'done'; $it.Percent = 100
        $it.Status = if ($files.Count -gt 1) { "✔ Concluído ($($files.Count) arquivos)" } elseif ($files.Count -eq 0 -and $it.Archive) { '✔ Já tinha sido baixado' } else { '✅ Concluído' }
        if (-not $multi) { $ui.Progress.IsIndeterminate = $false; $ui.Progress.Value = 100; $ui.StatusText.Text = "✔  Concluído: $($it.Title)" }
        Add-Log "OK: $($it.Title)"
        if ($files.Count -gt 0 -or -not $it.Archive) {
            $first = if ($files.Count -gt 0) { $files[0] } else { '' }
            $folder = if ($first) { Split-Path -Parent $first } else { Get-ItemOut $it }
            $ht = if ($files.Count -gt 1) { "$($it.Title) ($($files.Count) arquivos)" } else { $it.Title }
            Add-History $ht $it.Kind $it.Url $first $folder $it.Mode $it.Quality $it.Bitrate
            if ($it.Archive) { Count-ChannelDownload $it.Archive }
            if (-not $win.IsActive) { Show-Toast 'Download concluído' $it.Title }
        }
        if ($m.Note) { [void](Show-Msg $m.Note) }
    } elseif ($m.Cancel) {
        $it.State = 'canceled'; $it.Status = 'Cancelado'; $it.Percent = 0
        if (-not $multi) { $ui.Progress.Value = 0; $ui.StatusText.Text = 'Download cancelado.' }
    } else {
        $it.State = 'error'; $it.Percent = 0
        $it.Status = '⚠ ' + (($m.Msg -split "`n")[0])
        if (-not $multi) { $ui.Progress.Value = 0; $ui.StatusText.Text = "⚠  $($m.Msg -replace "`n+", ' ')" }
        Add-Log "ERRO: $($it.Title): $($m.Msg)"
        $pend = @($script:queue | Where-Object { $_.State -in @('pending', 'running') }).Count
        if (-not $win.IsActive) { Show-Toast 'Falha no download' "$($it.Title): $(($m.Msg -split "`n")[0])" }
        elseif ($pend -eq 0 -and -not $it.Archive) { [void](Show-Msg $m.Msg 'Warning') }
    }
    Pump-Queue
}

# ---------- Não baixar repetido ----------
function Get-UrlKey([string]$u) {
    $u = "$u".Trim()
    $m = [regex]::Match($u, '(?:youtube\.com/(?:watch\?(?:.*&)?v=|shorts/|live/|embed/)|youtu\.be/)([\w-]{11})')
    if ($m.Success) { return 'yt:' + $m.Groups[1].Value }
    return ($u.ToLowerInvariant() -replace '[?#].*$', '' -replace '/+$', '')
}
function Find-Dup([string]$url, [string]$mode) {
    $k = Get-UrlKey $url
    foreach ($h in $script:hist) {
        if ("$($h.Mode)" -ne $mode) { continue }
        if ((Get-UrlKey "$($h.Url)") -ne $k) { continue }
        if ($h.Arquivo -and (Test-Path -LiteralPath "$($h.Arquivo)")) { return $h }
    }
    return $null
}
function In-Queue([string]$url, [string]$mode) {
    $k = Get-UrlKey $url
    foreach ($q in $script:queue) {
        if ($q.State -in @('pending', 'running') -and $q.Mode -eq $mode -and (Get-UrlKey $q.Url) -eq $k) { return $true }
    }
    return $false
}

