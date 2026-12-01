# ======================================================================
#  Código compartilhado (roda na janela e nas tarefas em segundo plano)
# ======================================================================
$Common = @'
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]12288 } catch {}
$UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36'

function Send($m) { if ($sync.JobId) { $m.J = $sync.JobId }; $sync.Queue.Enqueue($m) }
function Log([string]$t) { Send @{ T = 'log'; V = $t } }
# Progresso: -1 = barra animada (sem porcentagem), -2 = manter
function Status([string]$s, [double]$p = -2) { Send @{ T = 'prog'; S = $s; V = $p } }

function Get-Site([string]$u) {
    if ($u -match 'spotify\.(com|link)') { return 'Spotify' }
    if ($u -match 'instagram\.com') { return 'Instagram' }
    if ($u -match 'twitter\.com|(^|[/.])x\.com/') { return 'Twitter' }
    if ($u -match 'youtube\.com|youtu\.be') { return 'YouTube' }
    if ($u -match 'tiktok\.com') { return 'TikTok' }
    if ($u -match 'facebook\.com|fb\.watch|(^|[/.])fb\.com/') { return 'Facebook' }
    if ($u -match 'soundcloud\.com|snd\.sc') { return 'SoundCloud' }
    if ($u -match 'twitch\.tv') { return 'Twitch' }
    if ($u -match 'vimeo\.com') { return 'Vimeo' }
    return 'Outro'
}

function Get-Page([string]$u) {
    $r = Invoke-WebRequest -UseBasicParsing -Uri $u -Headers @{ 'User-Agent' = $UA }
    $text = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
    $final = $null
    try { $final = $r.BaseResponse.ResponseUri.AbsoluteUri } catch {}
    if (-not $final) { try { $final = $r.BaseResponse.RequestMessage.RequestUri.AbsoluteUri } catch {} }
    return @{ Text = $text; Uri = $final }
}

function Save-Url([string]$u, [string]$dest) {
    $tmp = "$dest.part"
    Invoke-WebRequest -UseBasicParsing -Uri $u -OutFile $tmp -Headers @{ 'User-Agent' = $UA }
    Move-Item -LiteralPath $tmp -Destination $dest -Force
}

function Clean([string]$s) {
    $s = ($s -replace '[\\/:*?"<>|]', '_') -replace '\s+', ' '
    return $s.Trim().TrimEnd('.')
}
function MetaLit([string]$s) { return $s.Replace('%', '%%').Replace(':', '\:') }

function Quote-Arg([string]$s) {
    if ($s -and $s -notmatch '[\s"]') { return $s }
    $s = $s -replace '(\\*)"', '$1$1\"'
    $s = $s -replace '(\\+)$', '$1$1'
    return '"' + $s + '"'
}

# Capa das músicas: recorta a miniatura no centro, em formato quadrado
$CoverPpa = 'ThumbnailsConvertor+ffmpeg_o:-c:v mjpeg -vf crop="''if(gt(ih,iw),iw,ih)'':''if(gt(iw,ih),ih,iw)''"'
function Get-CoverArgs { return @('--embed-thumbnail', '--convert-thumbnails', 'jpg', '--ppa', $CoverPpa) }
# Artista, título, álbum e faixa nas músicas baixadas
function Get-MusicMetaArgs {
    return @('--embed-metadata',
             '--parse-metadata', 'post_process:title:%(artist)s - %(title)s',
             '--replace-in-metadata', 'post_process:title', '(?i)\s*[\(\[](?:official|oficial|lyrics?|letra|audio|áudio|video|vídeo|clipe|clip|visualizer|hd|4k)[^\)\]]*[\)\]]', '',
             '--parse-metadata', 'post_process:%(album,playlist_title|)s:%(meta_album)s',
             '--parse-metadata', 'post_process:%(playlist_index|)s:%(meta_track)s')
}

function Update-Deno {
    $dn = Join-Path $Tools 'deno.exe'
    if (-not (Test-Path -LiteralPath $dn)) { return }
    Status 'Atualizando o Deno...' -1
    try {
        $p = Start-Process -FilePath $dn -ArgumentList @('upgrade', '--quiet') -WindowStyle Hidden -PassThru
        if (-not $p.WaitForExit(240000)) { try { $p.Kill() } catch {} }
    } catch {}
}

function Ensure-Tools([switch]$Update, [switch]$Deno) {
    New-Item -ItemType Directory -Force -Path $Tools | Out-Null
    $yt = Join-Path $Tools 'yt-dlp.exe'
    if (-not (Test-Path -LiteralPath $yt)) {
        Status 'Baixando o yt-dlp (só na primeira vez)...' -1
        Save-Url 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe' $yt
    } elseif ($Update) {
        Status 'Procurando atualizações...' -1
        try { Run-YtDlp @('-U') | Out-Null } catch {}
        if ($Deno) { Update-Deno }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $Tools 'deno.exe'))) {
        Status 'Baixando o Deno (só na primeira vez)...' -1
        try {
            $z = Join-Path $Tools 'deno.zip'
            Save-Url 'https://github.com/denoland/deno/releases/latest/download/deno-x86_64-pc-windows-msvc.zip' $z
            Expand-Archive -LiteralPath $z -DestinationPath $Tools -Force
            Remove-Item -LiteralPath $z -Force
        } catch { Log "Aviso: não consegui baixar o Deno ($($_.Exception.Message)). Alguns vídeos do YouTube podem falhar." }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe'))) {
        Status 'Baixando o FFmpeg (cerca de 100 MB, só na primeira vez)...' -1
        try {
            $z = Join-Path $Tools 'ffmpeg.zip'
            Save-Url 'https://github.com/yt-dlp/FFmpeg-Builds/releases/latest/download/ffmpeg-master-latest-win64-gpl.zip' $z
            Expand-Archive -LiteralPath $z -DestinationPath $Tools -Force
            Get-ChildItem -LiteralPath $Tools -Directory -Filter 'ffmpeg-*' | ForEach-Object {
                Copy-Item -Path (Join-Path $_.FullName 'bin\*.exe') -Destination $Tools -Force
                Remove-Item -LiteralPath $_.FullName -Recurse -Force
            }
            Remove-Item -LiteralPath $z -Force
        } catch { Log "Aviso: não consegui baixar o FFmpeg ($($_.Exception.Message)). Vídeos ficam limitados a ~720p e não há MP3." }
    }
    $sync.HasFF = Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe')
}

function Run-YtDlp([string[]]$a) {
    $code = Run-YtDlpOnce $a
    $i = [array]::IndexOf($a, $CoverPpa)
    if ($code -ne 0 -and $i -ge 1 -and -not $sync.Cancel -and "$($sync.LastErr)" -match 'humbnail|Convertor|crop|mjpeg') {
        Log 'A capa deu problema; baixando de novo sem recortar a capa...'
        $b = @(for ($k = 0; $k -lt $a.Count; $k++) { if ($k -ne $i -and $k -ne ($i - 1)) { $a[$k] } })
        $code = Run-YtDlpOnce $b
    }
    return $code
}

function Run-YtDlpOnce([string[]]$a) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = Join-Path $Tools 'yt-dlp.exe'
    $all = @('--newline', '--encoding', 'utf-8', '--ffmpeg-location', $Tools,
             '--progress-template', 'download:[P]%(progress._percent_str)s|%(progress._speed_str)s|%(progress._eta_str)s') + $a
    if ($sync.PrintFile -and ($a -notcontains '-U')) { $all = @('--print-to-file', 'after_move:%(filepath)s', $sync.PrintFile) + $all }
    $psi.Arguments = (($all | ForEach-Object { Quote-Arg $_ }) -join ' ')
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
    $psi.EnvironmentVariables['PATH'] = $Tools + ';' + $psi.EnvironmentVariables['PATH']
    $p = [System.Diagnostics.Process]::Start($psi)
    $sync.Proc = $p
    $errTask = $p.StandardError.ReadToEndAsync()
    while ($null -ne ($line = $p.StandardOutput.ReadLine())) {
        if ($line.StartsWith('[P]')) {
            $parts = $line.Substring(3).Split('|')
            $v = 0.0
            [void][double]::TryParse(($parts[0] -replace '[^\d\.]', ''), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v)
            $txt = '{0}Baixando... {1}' -f $sync.Prefix, $parts[0].Trim()
            if ($parts.Count -ge 3) { $txt += "   •   $($parts[1].Trim())   •   faltam $($parts[2].Trim())" }
            Status $txt $v
        } elseif ($line -match '^\[(Merger|ExtractAudio|EmbedThumbnail|Metadata|VideoConvertor|FixupM3u8|FixupM4a)\]') {
            Status ('{0}Finalizando o arquivo...' -f $sync.Prefix) -1
            Log $line
        } elseif ($line.Trim()) {
            Log $line
        }
    }
    $p.WaitForExit()
    $err = $errTask.Result
    $sync.LastErr = $err
    if ($err) {
        $err -split "`r?`n" | Where-Object { $_ -match 'ERROR' } | Select-Object -Last 3 | ForEach-Object { Log $_ }
    }
    $sync.Proc = $null
    return $p.ExitCode
}

function Get-CookieSources {
    $list = @()
    $ct = Join-Path $AppDir 'cookies.txt'
    if (Test-Path -LiteralPath $ct) { $list += [pscustomobject]@{ Name = 'arquivo cookies.txt'; Args = @('--cookies', $ct) } }
    if (Test-Path -LiteralPath (Join-Path $env:APPDATA 'Mozilla\Firefox\Profiles')) { $list += [pscustomobject]@{ Name = 'Firefox'; Args = @('--cookies-from-browser', 'firefox') } }
    if (Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\User Data')) { $list += [pscustomobject]@{ Name = 'Edge'; Args = @('--cookies-from-browser', 'edge') } }
    if (Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data')) { $list += [pscustomobject]@{ Name = 'Chrome'; Args = @('--cookies-from-browser', 'chrome') } }
    return $list
}

# ---------- Narração (voz em português do próprio Windows) ----------
function New-Tts {
    try {
        [void][Windows.Media.SpeechSynthesis.SpeechSynthesizer, Windows.Media.SpeechSynthesis, ContentType = WindowsRuntime]
        Add-Type -AssemblyName System.Runtime.WindowsRuntime
        $all = @([Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices)
        $v = $all | Where-Object { $_.Language -eq 'pt-BR' } | Select-Object -First 1
        if (-not $v) { $v = $all | Where-Object { $_.Language -like 'pt*' } | Select-Object -First 1 }
        if ($v) {
            $sy = New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
            $sy.Voice = $v
            return @{ Kind = 'winrt'; Obj = $sy; Name = "$($v.DisplayName)" }
        }
    } catch {}
    try {
        Add-Type -AssemblyName System.Speech
        $sy = New-Object System.Speech.Synthesis.SpeechSynthesizer
        $v = $sy.GetInstalledVoices() | Where-Object { $_.Enabled -and $_.VoiceInfo.Culture.Name -like 'pt*' } |
             Sort-Object { if ($_.VoiceInfo.Culture.Name -eq 'pt-BR') { 0 } else { 1 } } | Select-Object -First 1
        if ($v) { $sy.SelectVoice($v.VoiceInfo.Name); return @{ Kind = 'sapi'; Obj = $sy; Name = "$($v.VoiceInfo.Name)" } }
        $sy.Dispose()
    } catch {}
    return $null
}

function Save-Speech($tts, [string]$txt, [string]$wav, [double]$speed) {
    if ($tts.Kind -eq 'winrt') {
        try { $tts.Obj.Options.SpeakingRate = $speed } catch {}
        $asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
            $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
        $op = $tts.Obj.SynthesizeTextToStreamAsync($txt)
        $task = $asTask.MakeGenericMethod([Windows.Media.SpeechSynthesis.SpeechSynthesisStream]).Invoke($null, @($op))
        [void]$task.Wait(-1)
        $ns = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($task.Result)
        $fs = [IO.File]::Create($wav)
        try { $ns.CopyTo($fs) } finally { $fs.Dispose(); $ns.Dispose() }
    } else {
        $tts.Obj.Rate = [int][Math]::Round(($speed - 1) * 10)
        $tts.Obj.SetOutputToWaveFile($wav)
        $tts.Obj.Speak($txt)
        $tts.Obj.SetOutputToNull()
    }
}

function Get-WavSeconds([string]$wav) {
    $b = [IO.File]::ReadAllBytes($wav)
    $byteRate = [BitConverter]::ToInt32($b, 28)
    if ($byteRate -le 0) { return 0 }
    $i = 12
    while ($i -lt $b.Length - 8) {
        $id = [Text.Encoding]::ASCII.GetString($b, $i, 4)
        $sz = [BitConverter]::ToInt32($b, $i + 4)
        if ($id -eq 'data') {
            if ($sz -le 0 -or $sz -gt ($b.Length - $i - 8)) { $sz = $b.Length - $i - 8 }
            return $sz / $byteRate
        }
        if ($sz -le 0) { break }
        $i += 8 + $sz
    }
    return ($b.Length - 44) / $byteRate
}

function Run-Ffmpeg([string[]]$a) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = Join-Path $Tools 'ffmpeg.exe'
    $psi.Arguments = (($a | ForEach-Object { Quote-Arg $_ }) -join ' ')
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardError = $true; $psi.RedirectStandardOutput = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $err = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    if ($p.ExitCode -ne 0 -and $err) { Log ("FFmpeg: " + (($err -split "`r?`n" | Where-Object { $_ }) | Select-Object -Last 2) -join ' ') }
    return $p.ExitCode
}

# TMDB (dados de "onde assistir" fornecidos pela JustWatch)
function Invoke-Tmdb([string]$path, [string]$qs) {
    $k = "$Tmdb".Trim()
    if (-not $k) { throw 'NOKEY' }
    $h = @{ 'Accept' = 'application/json'; 'User-Agent' = $UA }
    $u = "https://api.themoviedb.org/3/$path"
    if ($k.Length -gt 60) { $h['Authorization'] = "Bearer $k"; if ($qs) { $u += "?$qs" } }
    else { $u += "?api_key=$k"; if ($qs) { $u += "&$qs" } }
    return Invoke-RestMethod -UseBasicParsing -Uri $u -Headers $h
}

# Roda o yt-dlp e devolve o JSON (para listar vídeos sem baixar)
function Get-YtJson([string[]]$a) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = Join-Path $Tools 'yt-dlp.exe'
    $psi.Arguments = ((@('--encoding', 'utf-8', '-J', '--flat-playlist') + $a | ForEach-Object { Quote-Arg $_ }) -join ' ')
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.EnvironmentVariables['PATH'] = $Tools + ';' + $psi.EnvironmentVariables['PATH']
    $p = [System.Diagnostics.Process]::Start($psi)
    $errTask = $p.StandardError.ReadToEndAsync()
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()
    if ($p.ExitCode -ne 0 -or -not $out) { throw ("Falha ao listar vídeos. " + (($errTask.Result -split "`r?`n" | Where-Object { $_ -match 'ERROR' } | Select-Object -Last 1))) }
    return ($out | ConvertFrom-Json)
}

# Legenda em português pelo OpenSubtitles.com (API oficial)
function Get-OSPortuguese($os, [string]$title, [string]$year, [string]$imdb, [string]$destBase) {
    if (-not $os -or -not $os.ApiKey) { throw 'A busca de legendas no OpenSubtitles não está disponível no momento.' }
    $base = 'https://api.opensubtitles.com/api/v1'
    $h = @{ 'Api-Key' = "$($os.ApiKey)".Trim(); 'User-Agent' = 'Harry Downloads v1.0'; 'Accept' = 'application/json' }
    if ($os.User -and $os.Pass) {
        try {
            $body = @{ username = "$($os.User)"; password = "$($os.Pass)" } | ConvertTo-Json
            $lg = Invoke-RestMethod -UseBasicParsing -Method Post -Uri "$base/login" -Headers $h -ContentType 'application/json' -Body $body
            if ($lg.token) { $h['Authorization'] = "Bearer $($lg.token)" }
            if ("$($lg.base_url)" -match '^[\w.-]+$') { $base = "https://$($lg.base_url)/api/v1" }
        } catch { Log "OpenSubtitles: não consegui entrar na conta ($($_.Exception.Message)). Continuando sem login." }
    }
    $t = (($title -replace '\(.*?\)|\[.*?\]', ' ') -replace '\b(19|20)\d{2}\b', ' ' -replace '\s+', ' ').Trim().ToLowerInvariant()
    $q = [Uri]::EscapeDataString($t)
    $tentativas = @()
    if ($imdb) { $tentativas += "imdb_id=$imdb&languages=pt-br,pt-pt&order_by=download_count" }
    if ($t -and $year) { $tentativas += "languages=pt-br,pt-pt&order_by=download_count&query=$q&year=$year" }
    if ($t) { $tentativas += "languages=pt-br,pt-pt&order_by=download_count&query=$q" }
    $escolhida = $null
    foreach ($qs in $tentativas) {
        $r = Invoke-RestMethod -UseBasicParsing -Uri "$base/subtitles?$qs" -Headers $h
        $cands = @($r.data | Where-Object { $_.attributes -and @($_.attributes.files).Count -gt 0 })
        if ($cands.Count -gt 0) {
            $escolhida = $cands | Sort-Object @{ Expression = { if ($_.attributes.language -eq 'pt-br') { 1 } else { 0 } }; Descending = $true },
                                              @{ Expression = { [double]("0" + $_.attributes.download_count) }; Descending = $true } |
                         Select-Object -First 1
            break
        }
    }
    if (-not $escolhida) { throw 'Nenhuma legenda em português encontrada no OpenSubtitles para este título.' }
    $fid = [int](@($escolhida.attributes.files)[0].file_id)
    try {
        $dl = Invoke-RestMethod -UseBasicParsing -Method Post -Uri "$base/download" -Headers $h -ContentType 'application/json' -Body (@{ file_id = $fid } | ConvertTo-Json)
    } catch {
        throw "O OpenSubtitles recusou o download ($($_.Exception.Message)). Pode ser o limite diário de downloads de legendas: tente de novo amanhã."
    }
    if (-not $dl.link) { throw 'O OpenSubtitles não enviou o link da legenda.' }
    $ext = [IO.Path]::GetExtension("$($dl.file_name)")
    if (-not $ext) { $ext = '.srt' }
    $dest = "$destBase.pt-BR$ext"
    Save-Url $dl.link $dest
    if ($null -ne $dl.remaining) { Log "OpenSubtitles: downloads restantes hoje: $($dl.remaining)" }
    return $dest
}

function Get-SpotifyEntity([string]$tipo, [string]$id) {
    $page = Get-Page "https://open.spotify.com/embed/$tipo/$id"
    $json = [regex]::Match($page.Text, '<script id="__NEXT_DATA__"[^>]*>(.+?)</script>', 'Singleline')
    if (-not $json.Success) { throw 'Não consegui ler a página do Spotify.' }
    $e = ($json.Groups[1].Value | ConvertFrom-Json).props.pageProps.state.data.entity
    if (-not $e) { throw 'A página do Spotify veio sem dados (link privado ou inválido?).' }
    $tok = [regex]::Match($page.Text, '"accessToken":"([^"]+)"')
    return @{ Entity = $e; Token = $(if ($tok.Success) { $tok.Groups[1].Value } else { $null }) }
}

function Get-ArtistText($o) {
    $art = (@($o.artists) | Where-Object { $_ } | ForEach-Object { $_.name }) -join ', '
    if (-not $art) { $art = "$($o.subtitle)" }
    return ($art -replace [char]0xA0, ' ')
}

# Tenta ler a lista completa (mais de 100 músicas) usando o acesso anônimo da própria página do Spotify
function Get-SpotifyAllTracks([string]$tipo, [string]$id, [string]$token) {
    if (-not $token) { return $null }
    $h = @{ Authorization = "Bearer $token"; 'User-Agent' = $UA }
    if ($tipo -eq 'playlist') {
        $bases = @("https://api.spotify.com/v1/playlists/$id/items", "https://api.spotify.com/v1/playlists/$id/tracks"); $lim = 100
    } else {
        $bases = @("https://api.spotify.com/v1/albums/$id/tracks"); $lim = 50
    }
    foreach ($b in $bases) {
        $lista = New-Object System.Collections.ArrayList
        $offset = 0; $ok = $true
        try {
            do {
                Status "Lendo a lista completa no Spotify... ($($lista.Count) músicas até agora)" -1
                $r = Invoke-RestMethod -UseBasicParsing -Uri "$($b)?offset=$offset&limit=$lim" -Headers $h
                foreach ($it in @($r.items)) {
                    $t = if ($it.track) { $it.track } elseif ($it.item) { $it.item } else { $it }
                    if ($t -and $t.name) { [void]$lista.Add([pscustomobject]@{ Titulo = "$($t.name)"; Artista = (Get-ArtistText $t) }) }
                }
                $offset += $lim
            } while ($r.next -and -not $sync.Cancel)
        } catch { $ok = $false }
        if ($ok -and $lista.Count -gt 0) { return ,$lista.ToArray() }
    }
    return $null
}

# Lista de músicas colada do app do Spotify (Ctrl+A, Ctrl+C): qualquer tamanho
function Get-SpotifyPastedTracks([string[]]$ids) {
    $lista = New-Object System.Collections.ArrayList
    $total = $ids.Count
    $first = Get-SpotifyEntity 'track' $ids[0]
    # 1) Tenta em lotes de 50 (rápido)
    if ($first.Token) {
        try {
            $h = @{ Authorization = "Bearer $($first.Token)"; 'User-Agent' = $UA }
            for ($k = 0; $k -lt $total; $k += 50) {
                if ($sync.Cancel) { break }
                Status "Lendo as músicas no Spotify... $k de $total" ([Math]::Round($k * 100 / $total))
                $lote = $ids[$k..([Math]::Min($k + 49, $total - 1))] -join ','
                $r = Invoke-RestMethod -UseBasicParsing -Uri "https://api.spotify.com/v1/tracks?ids=$lote" -Headers $h
                foreach ($t in @($r.tracks)) { if ($t -and $t.name) { [void]$lista.Add([pscustomobject]@{ Titulo = "$($t.name)"; Artista = (Get-ArtistText $t) }) } }
            }
            if ($lista.Count -gt 0) { return ,$lista.ToArray() }
        } catch { $lista.Clear() }
    }
    # 2) Uma por uma pela página pública (mais lento, mas sempre funciona)
    $n = 0
    foreach ($tid in $ids) {
        if ($sync.Cancel) { break }
        $n++
        Status "Lendo as músicas no Spotify... $n de $total" ([Math]::Round($n * 100 / $total))
        try {
            $en = if ($n -eq 1) { $first.Entity } else { (Get-SpotifyEntity 'track' $tid).Entity }
            $nm = if ($en.name) { "$($en.name)" } else { "$($en.title)" }
            [void]$lista.Add([pscustomobject]@{ Titulo = $nm; Artista = (Get-ArtistText $en) })
        } catch { Log "Não consegui ler a música $tid" }
        Start-Sleep -Milliseconds 120
    }
    return ,$lista.ToArray()
}

function Invoke-Spotify([string]$Url, [string]$Out, [string]$Bitrate) {
    if (-not $sync.HasFF) { throw 'Para o Spotify é preciso do FFmpeg. Feche e abra o Harry Downloads de novo (com internet) para ele baixar o FFmpeg.' }
    $rxTrack = '(?:open\.spotify\.com/(?:intl-[\w-]+/)?track/|spotify:track:)([A-Za-z0-9]{22})'
    $ids = @([regex]::Matches($Url, $rxTrack) | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)

    if ($ids.Count -gt 1) {
        # ---- Lista colada ----
        $tipo = 'lista'
        $nome = 'Músicas coladas'
        $sync.SpTitle = "$($ids.Count) músicas do Spotify"
        Log "Spotify: $($ids.Count) músicas coladas"
        $faixas = Get-SpotifyPastedTracks $ids
    } else {
        # ---- Link de música, álbum ou playlist ----
        $rx = 'open\.spotify\.com/(?:intl-[\w-]+/)?(?:embed/)?(track|album|playlist)/([A-Za-z0-9]+)'
        if ($Url -notmatch $rx -and $Url -match 'spotify\.(link|app\.link)') {
            Status 'Abrindo link curto do Spotify...' -1
            $pg = Get-Page $Url
            $Url = "$($pg.Uri) $($pg.Text)"
        }
        $m = [regex]::Match($Url, $rx)
        if (-not $m.Success) { throw 'Link do Spotify não reconhecido. Use links de música, álbum ou playlist.' }
        $tipo = $m.Groups[1].Value
        $id = $m.Groups[2].Value

        Status 'Lendo a lista de músicas no Spotify...' -1
        $info = Get-SpotifyEntity $tipo $id
        $e = $info.Entity
        $nome = if ($e.name) { "$($e.name)" } else { "$($e.title)" }
        $sync.SpTitle = $nome
        $faixas = @()
        if ($e.trackList) {
            foreach ($t in $e.trackList) { $faixas += [pscustomobject]@{ Titulo = "$($t.title)"; Artista = ("$($t.subtitle)" -replace [char]0xA0, ' ') } }
        } else {
            $faixas += [pscustomobject]@{ Titulo = $nome; Artista = (Get-ArtistText $e) }
        }
        # A página pública mostra no máximo ~100 músicas: tenta buscar o resto
        if ($tipo -ne 'track' -and $faixas.Count -ge 50) {
            $todas = Get-SpotifyAllTracks $tipo $id $info.Token
            if ($todas -and @($todas).Count -gt $faixas.Count) {
                Log "Lista completa obtida: $(@($todas).Count) músicas."
                $faixas = @($todas)
            } elseif (-not $todas -and $faixas.Count -in @(50, 100)) {
                $sync.Note = "Atenção: o Spotify só deixou ler as primeiras $($faixas.Count) músicas desse link.`n`nPara baixar a playlist inteira: abra-a no aplicativo do Spotify, clique em uma música, aperte Ctrl+A e depois Ctrl+C. Volte ao Harry Downloads e clique em Colar (ou Ctrl+V no campo do link). As músicas já baixadas não serão baixadas de novo."
                Log $sync.Note
            }
        }
    }
    $faixas = @($faixas | Where-Object { $_ -and $_.Titulo })
    if ($faixas.Count -eq 0) { throw 'Nenhuma música encontrada.' }
    if ($sync.Cancel) { return $false }

    $pasta = $Out
    if ($tipo -ne 'track') { $pasta = Join-Path $Out (Clean $nome) }
    New-Item -ItemType Directory -Force -Path $pasta | Out-Null
    Log "Spotify: $($faixas.Count) música(s) em '$nome'"

    # Músicas já baixadas (em qualquer pasta do Spotify) não são baixadas de novo
    $existentes = @{}
    Get-ChildItem -LiteralPath $Out -Recurse -Filter '*.mp3' -ErrorAction SilentlyContinue | ForEach-Object {
        $existentes[($_.BaseName -replace '^\d+ - ', '').ToLowerInvariant()] = $true
    }

    $total = $faixas.Count; $ok = 0; $falhas = @(); $i = 0
    foreach ($f in $faixas) {
        if ($sync.Cancel) { break }
        $i++
        $sync.Prefix = "[$i/$total] "
        $semNumero = Clean "$($f.Artista) - $($f.Titulo)"
        $base = $semNumero
        if ($tipo -ne 'track') { $base = Clean (('{0:D3} - ' -f $i) + $semNumero) }
        if ($existentes.ContainsKey($semNumero.ToLowerInvariant())) { Log "Já baixada: $semNumero"; $ok++; continue }
        Status "$($sync.Prefix)Procurando: $($f.Artista) - $($f.Titulo)" -1
        $a = @('--no-playlist', '-f', 'ba/b', '-x', '--audio-format', 'mp3', '--audio-quality', "$($Bitrate)K",
               '--embed-metadata') + (Get-CoverArgs) + @(
               '--parse-metadata', ((MetaLit $f.Titulo) + ':(?P<meta_title>.+)'),
               '--parse-metadata', ((MetaLit $f.Artista) + ':(?P<meta_artist>.+)'))
        if ($tipo -eq 'album') { $a += @('--parse-metadata', ((MetaLit $nome) + ':(?P<meta_album>.+)')) }
        $a += @('-o', (Join-Path $pasta ($base.Replace('%', '%%') + '.%(ext)s')))
        $a += "ytsearch1:$($f.Artista) - $($f.Titulo) audio"
        $code = Run-YtDlp $a
        if ($code -eq 0) { $ok++; $existentes[$semNumero.ToLowerInvariant()] = $true } else { $falhas += "$($f.Artista) - $($f.Titulo)" }
    }
    $sync.Prefix = ''
    Log "Baixadas: $ok de $total"
    foreach ($x in $falhas) { Log "Não encontrada: $x" }
    return ($ok -gt 0)
}
'@

