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

# ---------- PDF (qpdf + leitor de PDF do próprio Windows) ----------
function Ensure-Qpdf {
    $dir = Join-Path $Tools 'qpdf'
    $exe = Join-Path $dir 'qpdf.exe'
    if (Test-Path -LiteralPath $exe) { return $exe }
    Status 'Baixando a ferramenta de PDF (só na primeira vez, cerca de 15 MB)...' -1
    $url = $null
    try {
        $r = Invoke-RestMethod -UseBasicParsing -Uri 'https://api.github.com/repos/qpdf/qpdf/releases/latest' -Headers @{ 'User-Agent' = 'HarryDownloads' }
        $url = @($r.assets | Where-Object { $_.name -like 'qpdf-*-msvc64.zip' } | ForEach-Object { $_.browser_download_url })[0]
    } catch {}
    if (-not $url) { $url = 'https://github.com/qpdf/qpdf/releases/download/v12.4.2/qpdf-12.4.2-msvc64.zip' }
    New-Item -ItemType Directory -Force -Path $Tools | Out-Null
    $z = Join-Path $Tools 'qpdf.zip'
    $tmp = Join-Path $Tools 'qpdf-tmp'
    Save-Url $url $z
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    Expand-Archive -LiteralPath $z -DestinationPath $tmp -Force
    $bin = Get-ChildItem -LiteralPath $tmp -Recurse -Filter 'qpdf.exe' | Select-Object -First 1
    if (-not $bin) { throw 'o pacote da ferramenta de PDF veio incompleto' }
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item -Path (Join-Path $bin.DirectoryName '*') -Destination $dir -Recurse -Force
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $z -Force -ErrorAction SilentlyContinue
    return $exe
}
function Invoke-Qpdf([string[]]$a) {
    $exe = Ensure-Qpdf
    $psi = New-Object System.Diagnostics.ProcessStartInfo $exe
    $psi.Arguments = (@($a | ForEach-Object { Quote-Arg $_ }) -join ' ')
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $errTask = $p.StandardError.ReadToEndAsync()
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()
    $err = "$($errTask.Result)"
    # 0 = ok, 3 = ok com avisos (PDF um pouco danificado, mas deu certo)
    if ($p.ExitCode -ne 0 -and $p.ExitCode -ne 3) {
        if ($err -match 'invalid password|password') { throw 'esse PDF tem senha. Tire a senha dele primeiro, na opção "Senha".' }
        $linha = @($err -split "`r?`n" | Where-Object { $_.Trim() })[0]
        if (-not $linha) { $linha = "código $($p.ExitCode)" }
        throw "a ferramenta de PDF não conseguiu: $linha"
    }
    return $out
}
function Get-PdfPageCount([string]$f) { return [int]((Invoke-Qpdf @('--show-npages', $f)).Trim()) }
function Test-PageRange([string]$r) {
    $r = ($r -replace '\s', '')
    return ($r -match '^(\d+(-\d+)?)(,\d+(-\d+)?)*$')
}

# Fotos (JPG, PNG, ...) viram páginas A4 de um PDF, uma foto por página
function New-ImagesPdf([string[]]$imgs, [string]$out) {
    Add-Type -AssemblyName PresentationCore, WindowsBase
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $fs = [IO.File]::Create($out)
    try {
        $offs = @{}
        $w = { param([string]$t) $b = [Text.Encoding]::ASCII.GetBytes($t); $fs.Write($b, 0, $b.Length) }
        & $w "%PDF-1.4`n"
        $bin = [byte[]](0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A); $fs.Write($bin, 0, $bin.Length)
        $n = $imgs.Count
        $kids = @(0..($n - 1) | ForEach-Object { "$(3 + 3 * $_) 0 R" }) -join ' '
        $offs[1] = $fs.Position; & $w "1 0 obj`n<< /Type /Catalog /Pages 2 0 R >>`nendobj`n"
        $offs[2] = $fs.Position; & $w "2 0 obj`n<< /Type /Pages /Kids [$kids] /Count $n >>`nendobj`n"
        for ($i = 0; $i -lt $n; $i++) {
            Status "Montando o PDF: imagem $($i + 1) de $n..." -1
            $rd = [IO.File]::OpenRead($imgs[$i])
            try { $dec = [System.Windows.Media.Imaging.BitmapDecoder]::Create($rd, [System.Windows.Media.Imaging.BitmapCreateOptions]::IgnoreColorProfile, [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad) } finally { $rd.Dispose() }
            $src = $dec.Frames[0]
            # Fotos de celular guardam a posição (deitada/em pé) num campo à parte
            $ang = 0
            try { switch ([int]$src.Metadata.GetQuery('/app1/ifd/{ushort=274}')) { 3 { $ang = 180 } 6 { $ang = 90 } 8 { $ang = 270 } } } catch {}
            $bmp = $src
            if ($ang) { $bmp = New-Object System.Windows.Media.Imaging.TransformedBitmap($src, (New-Object System.Windows.Media.RotateTransform $ang)) }
            $pw = $bmp.PixelWidth; $ph = $bmp.PixelHeight
            # Fundo branco (PNG transparente não fica preto)
            $dv = New-Object System.Windows.Media.DrawingVisual
            $dc = $dv.RenderOpen()
            $rect = New-Object System.Windows.Rect(0, 0, $pw, $ph)
            $dc.DrawRectangle([System.Windows.Media.Brushes]::White, $null, $rect)
            $dc.DrawImage($bmp, $rect)
            $dc.Close()
            $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($pw, $ph, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
            $rtb.Render($dv)
            $rgb = New-Object System.Windows.Media.Imaging.FormatConvertedBitmap($rtb, [System.Windows.Media.PixelFormats]::Bgr24, $null, 0)
            $enc = New-Object System.Windows.Media.Imaging.JpegBitmapEncoder
            $enc.QualityLevel = 88
            $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rgb))
            $ms = New-Object IO.MemoryStream
            $enc.Save($ms)
            $jpg = $ms.ToArray(); $ms.Dispose()
            # Página A4, deitada se a foto for mais larga que alta
            $pgW = 595.28; $pgH = 841.89
            if ($pw -gt $ph) { $pgW = 841.89; $pgH = 595.28 }
            $mg = 18
            $sc = [Math]::Min(($pgW - 2 * $mg) / $pw, ($pgH - 2 * $mg) / $ph)
            $dw = $pw * $sc; $dh = $ph * $sc; $x = ($pgW - $dw) / 2; $y = ($pgH - $dh) / 2
            $pg = 3 + 3 * $i; $ct = $pg + 1; $im = $pg + 2
            $cs = 'q {0} 0 0 {1} {2} {3} cm /Im{4} Do Q' -f $dw.ToString('0.##', $inv), $dh.ToString('0.##', $inv), $x.ToString('0.##', $inv), $y.ToString('0.##', $inv), $i
            $offs[$pg] = $fs.Position
            & $w ("$pg 0 obj`n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {0} {1}] /Resources << /XObject << /Im$i $im 0 R >> >> /Contents $ct 0 R >>`nendobj`n" -f $pgW.ToString('0.##', $inv), $pgH.ToString('0.##', $inv))
            $offs[$ct] = $fs.Position
            & $w "$ct 0 obj`n<< /Length $($cs.Length) >>`nstream`n$cs`nendstream`nendobj`n"
            $offs[$im] = $fs.Position
            & $w "$im 0 obj`n<< /Type /XObject /Subtype /Image /Width $pw /Height $ph /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length $($jpg.Length) >>`nstream`n"
            $fs.Write($jpg, 0, $jpg.Length)
            & $w "`nendstream`nendobj`n"
        }
        $total = 3 + 3 * $n
        $xref = $fs.Position
        $sb = New-Object Text.StringBuilder
        [void]$sb.Append("xref`n0 $total`n0000000000 65535 f `n")
        for ($k = 1; $k -lt $total; $k++) { [void]$sb.Append(("{0:D10} 00000 n `n" -f [long]$offs[$k])) }
        [void]$sb.Append("trailer`n<< /Size $total /Root 1 0 R >>`nstartxref`n$xref`n%%EOF`n")
        & $w $sb.ToString()
    } finally { $fs.Dispose() }
}

# Miniaturas das páginas, feitas pelo leitor de PDF que já vem no Windows 10/11
function Save-PdfThumbs([string]$src, [string]$dir, [int]$width, [scriptblock]$onPage, [int]$Dpi = 0) {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
    $null = [Windows.Data.Pdf.PdfDocument, Windows.Data.Pdf, ContentType = WindowsRuntime]
    $null = [Windows.Storage.Streams.InMemoryRandomAccessStream, Windows.Storage.Streams, ContentType = WindowsRuntime]
    $all = [System.WindowsRuntimeSystemExtensions].GetMethods()
    $opM = @($all | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
    $actM = @($all | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' })[0]
    $await = { param($op, [type]$t) $task = $opM.MakeGenericMethod($t).Invoke($null, @($op)); $ok = $false; try { $ok = $task.Wait(60000) } catch { throw ('leitor de PDF do Windows: ' + $task.Exception.GetBaseException().Message) }; if (-not $ok) { throw 'demorou demais' }; $task.Result }
    $file = & $await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($src)) ([Windows.Storage.StorageFile])
    $doc = & $await ([Windows.Data.Pdf.PdfDocument]::LoadFromFileAsync($file)) ([Windows.Data.Pdf.PdfDocument])
    $n = [int]$doc.PageCount
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    & $onPage 0 $n $null
    for ($i = 0; $i -lt $n; $i++) {
        $png = Join-Path $dir ("p{0:D4}.png" -f ($i + 1))
        if (-not (Test-Path -LiteralPath $png)) {
            $page = $doc.GetPage([uint32]$i)
            $st = New-Object Windows.Storage.Streams.InMemoryRandomAccessStream
            $o = New-Object Windows.Data.Pdf.PdfPageRenderOptions
            $o.DestinationWidth = if ($Dpi -gt 0) { [uint32][Math]::Max(1, [Math]::Round([double]$page.Size.Width * $Dpi / 96)) } else { [uint32]$width }
            $t = $actM.Invoke($null, @($page.RenderToStreamAsync($st, $o)))
            $ok = $false; try { $ok = $t.Wait(60000) } catch { throw ('leitor de PDF do Windows: ' + $t.Exception.GetBaseException().Message) }
            if (-not $ok) { throw 'demorou demais' }
            $net = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($st.GetInputStreamAt(0))
            $tmp = "$png.part"
            $f = [IO.File]::Create($tmp); $net.CopyTo($f); $f.Dispose(); $net.Dispose(); $st.Dispose(); $page.Dispose()
            Move-Item -LiteralPath $tmp -Destination $png -Force
        }
        & $onPage ($i + 1) $n $png
    }
    return $n
}

# ---------- Converter vídeo e áudio (FFmpeg) ----------
function Get-MediaSeconds([string]$f) {
    $fp = Join-Path $Tools 'ffprobe.exe'
    if (-not (Test-Path -LiteralPath $fp)) { return 0 }
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo $fp
        $psi.Arguments = "-v error -show_entries format=duration -of csv=p=0 $(Quote-Arg $f)"
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardOutput = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $o = $p.StandardOutput.ReadToEnd(); $p.WaitForExit()
        $v = 0.0
        if ([double]::TryParse($o.Trim(), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v)) { return $v }
    } catch {}
    return 0
}
function Get-ConvArgs([string]$in, [string]$out, [string]$fmt, [int]$br) {
    $a = @('-y', '-hide_banner', '-nostats', '-progress', 'pipe:1', '-i', $in)
    switch ($fmt) {
        'mp4' { $a += @('-map', '0:v:0?', '-map', '0:a:0?', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '23', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart') }
        'mp3' { $a += @('-vn', '-map', '0:a:0', '-c:a', 'libmp3lame', '-b:a', "$($br)k") }
        'm4a' { $a += @('-vn', '-map', '0:a:0', '-c:a', 'aac', '-b:a', "$($br)k") }
        'wav' { $a += @('-vn', '-map', '0:a:0', '-c:a', 'pcm_s16le') }
        default { throw "formato desconhecido: $fmt" }
    }
    return ($a + @($out))
}
# Converte um arquivo; $onPct recebe a porcentagem; $ctl.Cancel = $true interrompe
# Roda o FFmpeg lendo o andamento; $onPct recebe 0-100 (dentro do trecho de $from a $to)
function Invoke-FfProgress([string[]]$a, [double]$dur, $ctl, [scriptblock]$onPct, [double]$from = 0, [double]$to = 100, [string]$out = '') {
    $ff = Join-Path $Tools 'ffmpeg.exe'
    if (-not (Test-Path -LiteralPath $ff)) { throw 'o FFmpeg ainda não foi baixado. Espere o programa terminar de preparar as ferramentas.' }
    $psi = New-Object System.Diagnostics.ProcessStartInfo $ff
    $psi.Arguments = (@($a | ForEach-Object { Quote-Arg $_ }) -join ' ')
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    if ($ctl) { $ctl.Proc = $p }
    $errTask = $p.StandardError.ReadToEndAsync()
    while (-not $p.StandardOutput.EndOfStream) {
        $l = $p.StandardOutput.ReadLine()
        if ($ctl -and $ctl.Cancel) { try { $p.Kill() } catch {}; break }
        if ($dur -gt 0 -and $l -match '^out_time_(?:us|ms)=(\d+)') {
            $f = [Math]::Min(0.99, ([double]$matches[1] / 1000000) / $dur)
            if ($onPct) { & $onPct ([Math]::Round($from + ($to - $from) * $f)) }
        }
    }
    $p.WaitForExit()
    if ($ctl -and $ctl.Cancel) { if ($out) { Remove-Item -LiteralPath $out -Force -ErrorAction SilentlyContinue }; throw 'cancelado' }
    if ($p.ExitCode -ne 0) {
        if ($out) { Remove-Item -LiteralPath $out -Force -ErrorAction SilentlyContinue }
        $txt = "$($errTask.Result)"
        $e = (@($txt -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 4) -join ' | ')
        if ($txt -match 'matches no streams|does not contain any stream|Output file .* does not contain') { throw 'esse arquivo não tem o que converter (sem áudio ou sem vídeo)' }
        throw "o FFmpeg não conseguiu converter ($e)"
    }
}
function Convert-Media([string]$in, [string]$out, [string]$fmt, [int]$br, $ctl, [scriptblock]$onPct) {
    $dur = Get-MediaSeconds $in
    Invoke-FfProgress (Get-ConvArgs $in $out $fmt $br) $dur $ctl $onPct 0 100 $out
}
function Get-VideoHeight([string]$f) {
    $fp = Join-Path $Tools 'ffprobe.exe'
    if (-not (Test-Path -LiteralPath $fp)) { return 0 }
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo $fp
        $psi.Arguments = "-v error -select_streams v:0 -show_entries stream=height -of csv=p=0 $(Quote-Arg $f)"
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardOutput = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $o = $p.StandardOutput.ReadToEnd(); $p.WaitForExit()
        $v = 0; if ([int]::TryParse(($o.Trim() -split "`r?`n")[0], [ref]$v)) { return $v }
    } catch {}
    return 0
}
# Diminui um vídeo para caber em $mb megabytes (duas passadas do x264, para acertar o tamanho)
function Compress-Video([string]$in, [string]$out, [double]$mb, $ctl, [scriptblock]$onPct) {
    $dur = Get-MediaSeconds $in
    if ($dur -le 0) { throw 'não consegui ler a duração do vídeo' }
    $h = Get-VideoHeight $in
    if ($h -le 0) { throw 'esse arquivo não parece ser um vídeo' }
    $alvo = $mb * 1024 * 1024 * 8 * 0.94
    $abr = if ($alvo / $dur -lt 400000) { 64 } else { 96 }
    $vbr = [Math]::Floor(($alvo / $dur - $abr * 1000) / 1000)
    if ($vbr -lt 80) {
        $min = [Math]::Ceiling((($abr + 80) * 1000 * $dur) / (8 * 1024 * 1024 * 0.94))
        throw "o vídeo é longo demais para caber em $mb MB com qualidade aceitável. Escolha pelo menos $min MB."
    }
    # Quanto menos espaço, menor a imagem (fica mais nítido do que espremer em alta resolução)
    $alt = if ($vbr -lt 350) { 360 } elseif ($vbr -lt 700) { 480 } elseif ($vbr -lt 1500) { 720 } else { 1080 }
    $alt = [Math]::Min($alt, $h)
    $vf = "scale=-2:$alt"
    $log = Join-Path ([IO.Path]::GetTempPath()) ('harry-2pass-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    try {
        for ($tent = 1; $tent -le 2; $tent++) {
            $comum = @('-map', '0:v:0', '-c:v', 'libx264', '-preset', 'medium', '-b:v', "$($vbr)k", '-maxrate', "$([int]($vbr * 1.5))k", '-bufsize', "$([int]($vbr * 2))k", '-vf', $vf, '-pix_fmt', 'yuv420p', '-passlogfile:v', $log)
            Invoke-FfProgress (@('-y', '-hide_banner', '-nostats', '-progress', 'pipe:1', '-i', $in) + $comum + @('-pass:v', '1', '-an', '-f', 'null', 'NUL')) $dur $ctl $onPct 0 45
            Invoke-FfProgress (@('-y', '-hide_banner', '-nostats', '-progress', 'pipe:1', '-i', $in) + $comum + @('-pass:v', '2', '-map', '0:a:0?', '-c:a', 'aac', '-b:a', "$($abr)k", '-movflags', '+faststart', $out)) $dur $ctl $onPct 45 100 $out
            $tam = (Get-Item -LiteralPath $out).Length
            if ($tam -le $mb * 1024 * 1024) { return $tam }
            # Passou um pouco do limite: tenta de novo com menos
            $vbr = [Math]::Floor($vbr * ($mb * 1024 * 1024) / $tam * 0.92)
            if ($vbr -lt 60) { break }
        }
        throw "não consegui deixar o vídeo com menos de $mb MB. Escolha um tamanho maior."
    } finally { Get-ChildItem -Path "$log*" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue }
}

# ---------- PDF: páginas viram imagens ----------
function Save-PdfImages([string]$src, [string]$outDir, [string]$fmt, [int]$dpi) {
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('harry-pdfimg-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    $base = [IO.Path]::GetFileNameWithoutExtension($src)
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
    $feitos = New-Object System.Collections.Generic.List[string]
    try {
        $n = Save-PdfThumbs $src $tmp 0 { param($i, $n, $png) if ($i -gt 0) { Status "Transformando em imagem: página $i de $n..." -1 } } -Dpi $dpi
        $dig = ([string]$n).Length
        Add-Type -AssemblyName PresentationCore, WindowsBase
        for ($i = 1; $i -le $n; $i++) {
            $png = Join-Path $tmp ("p{0:D4}.png" -f $i)
            $nome = "$base - página {0}" -f ([string]$i).PadLeft([Math]::Max(2, $dig), '0')
            if ($fmt -eq 'png') {
                $dest = Join-Path $outDir "$nome.png"
                Move-Item -LiteralPath $png -Destination $dest -Force
            } else {
                $dest = Join-Path $outDir "$nome.jpg"
                $rd = [IO.File]::OpenRead($png)
                try { $fr = [System.Windows.Media.Imaging.BitmapFrame]::Create($rd, [System.Windows.Media.Imaging.BitmapCreateOptions]::None, [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad) } finally { $rd.Dispose() }
                $rgb = New-Object System.Windows.Media.Imaging.FormatConvertedBitmap($fr, [System.Windows.Media.PixelFormats]::Bgr24, $null, 0)
                $enc = New-Object System.Windows.Media.Imaging.JpegBitmapEncoder
                $enc.QualityLevel = 90
                $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rgb))
                $fs = [IO.File]::Create($dest); try { $enc.Save($fs) } finally { $fs.Dispose() }
            }
            $feitos.Add($dest)
        }
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    return $feitos.ToArray()
}

# ---------- PDF: números de página e marca d'água ----------
function Get-PdfPageSizes([string]$src) {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
    $null = [Windows.Data.Pdf.PdfDocument, Windows.Data.Pdf, ContentType = WindowsRuntime]
    $opM = @([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
    $aw = { param($op, [type]$t) $task = $opM.MakeGenericMethod($t).Invoke($null, @($op)); $ok = $false; try { $ok = $task.Wait(60000) } catch { throw ('leitor de PDF do Windows: ' + $task.Exception.GetBaseException().Message) }; if (-not $ok) { throw 'demorou demais' }; $task.Result }
    $file = & $aw ([Windows.Storage.StorageFile]::GetFileFromPathAsync($src)) ([Windows.Storage.StorageFile])
    $doc = & $aw ([Windows.Data.Pdf.PdfDocument]::LoadFromFileAsync($file)) ([Windows.Data.Pdf.PdfDocument])
    $out = @()
    for ($i = 0; $i -lt [int]$doc.PageCount; $i++) {
        $pg = $doc.GetPage([uint32]$i)
        # O tamanho vem em 1/96 de polegada; o PDF usa pontos (1/72)
        $out += , @(([double]$pg.Size.Width * 0.75), ([double]$pg.Size.Height * 0.75))
        $pg.Dispose()
    }
    return , $out
}
function Get-PdfStr([string]$t) {
    $b = [Text.Encoding]::GetEncoding(1252).GetBytes($t)
    $sb = New-Object Text.StringBuilder
    foreach ($x in $b) {
        if ($x -eq 0x28 -or $x -eq 0x29 -or $x -eq 0x5C) { [void]$sb.Append('\' + [char]$x) }
        elseif ($x -lt 32 -or $x -gt 126) { [void]$sb.Append('\' + [Convert]::ToString($x, 8).PadLeft(3, '0')) }
        else { [void]$sb.Append([char]$x) }
    }
    return '(' + $sb.ToString() + ')'
}
function Get-TextWidth([string]$t, [double]$size) {
    Add-Type -AssemblyName PresentationCore, WindowsBase
    $ft = New-Object System.Windows.Media.FormattedText($t, [Globalization.CultureInfo]::InvariantCulture, [System.Windows.FlowDirection]::LeftToRight, (New-Object System.Windows.Media.Typeface 'Arial'), 100, [System.Windows.Media.Brushes]::Black)
    return $ft.WidthIncludingTrailingWhitespace / 100 * $size
}
function New-StampPdf($sizes, [string]$out, $Opt) {
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $f = { param([double]$v) $v.ToString('0.##', $inv) }
    $n = $sizes.Count
    $fs = [IO.File]::Create($out)
    try {
        $offs = @{}
        $w = { param([string]$t) $b = [Text.Encoding]::GetEncoding(1252).GetBytes($t); $fs.Write($b, 0, $b.Length) }
        & $w "%PDF-1.4`n"
        $kids = @(0..($n - 1) | ForEach-Object { "$(5 + 2 * $_) 0 R" }) -join ' '
        $offs[1] = $fs.Position; & $w "1 0 obj`n<< /Type /Catalog /Pages 2 0 R >>`nendobj`n"
        $offs[2] = $fs.Position; & $w "2 0 obj`n<< /Type /Pages /Kids [$kids] /Count $n >>`nendobj`n"
        $offs[3] = $fs.Position; & $w "3 0 obj`n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>`nendobj`n"
        $offs[4] = $fs.Position; & $w "4 0 obj`n<< /Type /ExtGState /ca 0.18 /CA 0.18 >>`nendobj`n"
        $first = [Math]::Max(1, [int]$Opt.Start)
        for ($i = 0; $i -lt $n; $i++) {
            $pw = [double]$sizes[$i][0]; $ph = [double]$sizes[$i][1]
            $cs = New-Object Text.StringBuilder
            if ($Opt.Mark) {
                $txt = "$($Opt.Mark)"
                $diag = [Math]::Sqrt($pw * $pw + $ph * $ph)
                $sz = [Math]::Min(120, 0.75 * $diag / [Math]::Max(1, (Get-TextWidth $txt 1)))
                $tw = Get-TextWidth $txt $sz
                $ang = [Math]::Atan2($ph, $pw)
                $c = [Math]::Cos($ang); $s = [Math]::Sin($ang)
                $x = $pw / 2 - ($tw / 2) * $c + ($sz * 0.35) * $s
                $y = $ph / 2 - ($tw / 2) * $s - ($sz * 0.35) * $c
                [void]$cs.Append("q /GS1 gs 0.45 g BT /F1 $(& $f $sz) Tf $(& $f $c) $(& $f $s) $(& $f (-$s)) $(& $f $c) $(& $f $x) $(& $f $y) Tm $(Get-PdfStr $txt) Tj ET Q`n")
            }
            $num = $i + 1
            if ($Opt.Numbers -and $num -ge $first) {
                $lab = switch ($Opt.Format) { 'de' { "Página $num de $n" } 'barra' { "$num/$n" } default { "$num" } }
                $tsz = 10
                $tw = Get-TextWidth $lab $tsz
                $mg = 28
                $x = switch ($Opt.Pos) { 'right' { $pw - $mg - $tw } 'topright' { $pw - $mg - $tw } default { ($pw - $tw) / 2 } }
                $y = if ($Opt.Pos -eq 'topright') { $ph - $mg - $tsz } else { $mg - 6 }
                [void]$cs.Append("q 0.25 g BT /F1 $tsz Tf $(& $f $x) $(& $f $y) Td $(Get-PdfStr $lab) Tj ET Q`n")
            }
            $pg = 5 + 2 * $i; $ct = $pg + 1
            $bytes = [Text.Encoding]::GetEncoding(1252).GetBytes($cs.ToString())
            $offs[$pg] = $fs.Position
            & $w "$pg 0 obj`n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $(& $f $pw) $(& $f $ph)] /Resources << /Font << /F1 3 0 R >> /ExtGState << /GS1 4 0 R >> >> /Contents $ct 0 R >>`nendobj`n"
            $offs[$ct] = $fs.Position
            & $w "$ct 0 obj`n<< /Length $($bytes.Length) >>`nstream`n"
            $fs.Write($bytes, 0, $bytes.Length)
            & $w "`nendstream`nendobj`n"
        }
        $total = 5 + 2 * $n
        $xref = $fs.Position
        $sb = New-Object Text.StringBuilder
        [void]$sb.Append("xref`n0 $total`n0000000000 65535 f `n")
        for ($k = 1; $k -lt $total; $k++) { [void]$sb.Append(("{0:D10} 00000 n `n" -f [long]$offs[$k])) }
        [void]$sb.Append("trailer`n<< /Size $total /Root 1 0 R >>`nstartxref`n$xref`n%%EOF`n")
        & $w $sb.ToString()
    } finally { $fs.Dispose() }
}

# ---------- Word em PDF (usa o Microsoft Word ou o LibreOffice instalado) ----------
function Get-LibreOffice {
    $cands = @((Join-Path $env:ProgramFiles 'LibreOffice\program\soffice.exe'))
    if (${env:ProgramFiles(x86)}) { $cands += (Join-Path ${env:ProgramFiles(x86)} 'LibreOffice\program\soffice.exe') }
    $cands += (Join-Path $env:LOCALAPPDATA 'Programs\LibreOffice\program\soffice.exe')
    foreach ($k in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths\soffice.exe', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\App Paths\soffice.exe')) {
        try { $v = (Get-ItemProperty -LiteralPath $k -ErrorAction Stop).'(default)'; if ($v) { $cands += $v.Trim('"') } } catch {}
    }
    foreach ($c in $cands) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
    return $null
}
function Get-WordEngine {
    if (Test-Path -LiteralPath 'Registry::HKEY_CLASSES_ROOT\Word.Application\CLSID') { return @{ Kind = 'word'; Name = 'Microsoft Word' } }
    $lo = Get-LibreOffice
    if ($lo) { return @{ Kind = 'libre'; Name = 'LibreOffice'; Path = $lo } }
    return $null
}
function Convert-DocWord([string]$in, [string]$out) {
    $w = New-Object -ComObject Word.Application
    try {
        $w.Visible = $false
        $w.DisplayAlerts = 0
        try { $w.AutomationSecurity = 3 } catch {}
        # Senha falsa: um documento protegido dá erro em vez de abrir uma janela pedindo a senha
        $d = $w.Documents.Open($in, $false, $true, $false, 'harry-sem-senha')
        try { $d.ExportAsFixedFormat($out, 17) } finally { $d.Close(0) }
    } finally {
        try { if ($w.Documents.Count -eq 0) { $w.Quit(0) } } catch {}
        try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($w) } catch {}
    }
    if (-not (Test-Path -LiteralPath $out)) { throw 'o Word não criou o PDF' }
}
function Convert-DocLibre([string]$lo, [string]$in, [string]$out) {
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('harry-lo-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    $perfil = Join-Path ([IO.Path]::GetTempPath()) 'harry-lo-perfil'
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
        # Perfil separado: funciona mesmo se o LibreOffice já estiver aberto
        $uri = ([Uri]$perfil).AbsoluteUri
        $a = @("-env:UserInstallation=$uri", '--headless', '--norestore', '--nolockcheck', '--convert-to', 'pdf', '--outdir', $tmp, $in)
        $psi = New-Object System.Diagnostics.ProcessStartInfo $lo
        $psi.Arguments = (@($a | ForEach-Object { Quote-Arg $_ }) -join ' ')
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $errTask = $p.StandardError.ReadToEndAsync()
        $o = $p.StandardOutput.ReadToEnd()
        if (-not $p.WaitForExit(240000)) { try { $p.Kill() } catch {}; throw 'o LibreOffice demorou demais' }
        $pdf = @(Get-ChildItem -LiteralPath $tmp -Filter '*.pdf' -ErrorAction SilentlyContinue)[0]
        if (-not $pdf) { throw "o LibreOffice não conseguiu converter ($((("$o $($errTask.Result)") -replace '\s+', ' ').Trim()))" }
        Move-Item -LiteralPath $pdf.FullName -Destination $out -Force
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}
function Convert-DocToPdf([string]$in, [string]$out, $eng) {
    if (-not $eng) { $eng = Get-WordEngine }
    if (-not $eng) { throw 'para converter documentos é preciso ter o Microsoft Word ou o LibreOffice (gratuito) instalado' }
    if ($eng.Kind -eq 'word') {
        try { Convert-DocWord $in $out; return 'Microsoft Word' }
        catch {
            $lo = Get-LibreOffice
            if (-not $lo) { $m = "$($_.Exception.Message)"; if ($m -match 'senha|password') { throw 'esse documento tem senha. Abra no Word, tire a senha e tente de novo.' }; throw "o Word não conseguiu converter ($m)" }
            Convert-DocLibre $lo $in $out; return 'LibreOffice'
        }
    }
    Convert-DocLibre $eng.Path $in $out
    return 'LibreOffice'
}

# ---------- Livros grátis (Project Gutenberg e Internet Archive / Open Library) ----------
function Get-NiceAuthor([string]$n) {
    # "Assis, Machado de" -> "Machado de Assis"
    if ($n -match '^([^,]+),\s*([^,]+)$') { return "$($matches[2]) $($matches[1])".Trim() }
    return $n.Trim()
}
function Find-Books([string]$q, [bool]$pt) {
    $res = New-Object System.Collections.Generic.List[object]
    $errs = @()
    $h = @{ 'User-Agent' = 'HarryDownloads (livros de dominio publico)' }
    try {
        if ($env:HARRY_NO_GUTENDEX) { throw 'teste do plano B' }
        $u = 'https://gutendex.com/books/?search=' + [Uri]::EscapeDataString($q)
        if ($pt) { $u += '&languages=pt' }
        $j = Invoke-RestMethod -UseBasicParsing -Uri $u -Headers $h -TimeoutSec 25
        foreach ($b in @($j.results)) {
            if ($b.copyright -eq $true) { continue }
            $fm = @{}
            foreach ($p in $b.formats.PSObject.Properties) { $fm[$p.Name] = "$($p.Value)" }
            $txt = @($fm.Keys | Where-Object { $_ -like 'text/plain*' } | ForEach-Object { $fm[$_] } | Where-Object { $_ -notlike '*.zip' })[0]
            $aut = (@($b.authors | ForEach-Object { Get-NiceAuthor "$($_.name)" }) -join ', ')
            $res.Add(@{ Src = 'Project Gutenberg'; Id = "$($b.id)"; Title = "$($b.title)"; Author = $aut; Year = ''
                        Lang = (@($b.languages) -join ', '); Cover = $fm['image/jpeg']; Epub = $fm['application/epub+zip']; Txt = $txt; Pdf = ''
                        Page = "https://www.gutenberg.org/ebooks/$($b.id)" })
        }
    } catch {
        # Plano B: a busca do próprio Project Gutenberg (formato OPDS)
        try {
            $x = [xml](Invoke-WebRequest -UseBasicParsing -Uri ('https://www.gutenberg.org/ebooks/search.opds/?query=' + [Uri]::EscapeDataString($q)) -Headers @{ 'User-Agent' = $UA } -TimeoutSec 30).Content
            foreach ($e in @($x.feed.entry)) {
                $href = @($e.link | ForEach-Object { "$($_.href)" } | Where-Object { $_ -match '/ebooks/(\d+)' })[0]
                if (-not $href -or $href -notmatch '/ebooks/(\d+)') { continue }
                $id = $matches[1]
                $tit = if ($e.title -is [string]) { $e.title } else { "$($e.title.'#text')" }
                $aut = if ($e.content) { if ($e.content -is [string]) { $e.content } else { "$($e.content.'#text')" } } elseif ($e.author) { "$($e.author.name)" } else { '' }
                $res.Add(@{ Src = 'Project Gutenberg'; Id = $id; Title = $tit.Trim(); Author = $aut.Trim(); Year = ''; Lang = ''
                            Cover = "https://www.gutenberg.org/cache/epub/$id/pg$id.cover.medium.jpg"
                            Epub = "https://www.gutenberg.org/ebooks/$id.epub3.images"; Txt = "https://www.gutenberg.org/ebooks/$id.txt.utf-8"; Pdf = ''
                            Page = "https://www.gutenberg.org/ebooks/$id" })
            }
        } catch { $errs += "Project Gutenberg: $($_.Exception.Message)" }
    }
    try {
        $qq = "$q ebook_access:public"
        if ($pt) { $qq += ' language:por' }
        $u = 'https://openlibrary.org/search.json?q=' + [Uri]::EscapeDataString($qq) + '&fields=key,title,author_name,first_publish_year,language,ia,cover_i,ebook_access&limit=40'
        $j = Invoke-RestMethod -UseBasicParsing -Uri $u -Headers $h -TimeoutSec 40
        foreach ($d in @($j.docs)) {
            if ("$($d.ebook_access)" -ne 'public' -or -not $d.ia) { continue }
            $res.Add(@{ Src = 'Internet Archive'; Id = "$(@($d.ia)[0])"; Ia = @(@($d.ia) | Select-Object -First 3); Title = "$($d.title)"
                        Author = (@($d.author_name | Select-Object -First 2) -join ', '); Year = "$($d.first_publish_year)"
                        Lang = (@($d.language | Select-Object -First 3) -join ', ')
                        Cover = $(if ($d.cover_i) { "https://covers.openlibrary.org/b/id/$($d.cover_i)-M.jpg" } else { '' })
                        Epub = ''; Txt = ''; Pdf = ''; Page = "https://openlibrary.org$($d.key)" })
        }
    } catch { $errs += "Internet Archive: $($_.Exception.Message)" }
    return @{ Items = $res.ToArray(); Errs = $errs }
}
# Arquivos de um livro do Internet Archive (só os liberados, nunca os de empréstimo)
function Get-IaBookFiles([string[]]$ids) {
    foreach ($id in $ids) {
        try {
            $m = Invoke-RestMethod -UseBasicParsing -Uri "https://archive.org/metadata/$([Uri]::EscapeDataString($id))" -Headers @{ 'User-Agent' = 'HarryDownloads' } -TimeoutSec 40
            if ("$($m.metadata.'access-restricted-item')" -eq 'true' -or $m.is_dark) { continue }
            $files = @($m.files)
            $pick = {
                param([string[]]$formats, [string]$ext)
                $f = @($files | Where-Object { "$($_.format)" -in $formats -and "$($_.private)" -ne 'true' })[0]
                if (-not $f) { $f = @($files | Where-Object { "$($_.name)" -like "*$ext" -and "$($_.private)" -ne 'true' })[0] }
                if ($f) { return "https://archive.org/download/$id/" + ((("$($f.name)") -split '/' | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/') }
                return ''
            }
            $pdf = & $pick @('Text PDF', 'Additional Text PDF', 'Image Container PDF') '.pdf'
            $epub = & $pick @('EPUB') '.epub'
            $txt = & $pick @('DjVuTXT') '_djvu.txt'
            if ($pdf -or $epub -or $txt) { return @{ Id = $id; Pdf = $pdf; Epub = $epub; Txt = $txt } }
        } catch {}
    }
    return $null
}
function Save-Book([string]$url, [string]$dest) {
    $tmp = "$dest.part"
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp -Headers @{ 'User-Agent' = $UA } -TimeoutSec 600
    if ((Get-Item -LiteralPath $tmp).Length -lt 200) { Remove-Item -LiteralPath $tmp -Force; throw 'o arquivo veio vazio' }
    Move-Item -LiteralPath $tmp -Destination $dest -Force
}

# Faz a tarefa de PDF pedida e devolve os arquivos criados
function Invoke-PdfOp([string]$Op, [string[]]$Files, [string]$Out, $Opt) {
    switch ($Op) {
        'merge' {
            $tmps = @()
            try {
                $lista = @(foreach ($f in $Files) {
                    if ([IO.Path]::GetExtension($f).ToLower() -eq '.pdf') { $f } else {
                        # Imagem (JPG, PNG...) no meio: vira uma página antes de juntar
                        $t = Join-Path ([IO.Path]::GetTempPath()) ("harry-img-" + [guid]::NewGuid().ToString('N').Substring(0, 8) + '.pdf')
                        New-ImagesPdf @($f) $t
                        $tmps += $t
                        $t
                    }
                })
                Status 'Juntando os arquivos...' -1
                Invoke-Qpdf (@('--empty', '--pages') + $lista + @('--', $Out)) | Out-Null
            } finally { foreach ($t in $tmps) { Remove-Item -LiteralPath $t -Force -ErrorAction SilentlyContinue } }
            return @($Out)
        }
        'split' {
            New-Item -ItemType Directory -Force -Path $Out | Out-Null
            $base = [IO.Path]::GetFileNameWithoutExtension($Files[0])
            Status 'Separando as páginas...' -1
            if ($Opt.Mode -eq 'range') {
                $r = ($Opt.Range -replace '\s', '')
                Invoke-Qpdf @($Files[0], '--pages', '.', $r, '--', (Join-Path $Out "$base (páginas $($r -replace ',', ' e ')).pdf")) | Out-Null
            } else {
                $k = if ($Opt.Mode -eq 'each') { 1 } else { [Math]::Max(1, [int]$Opt.Every) }
                Invoke-Qpdf @("--split-pages=$k", $Files[0], (Join-Path $Out "$base - página %d.pdf")) | Out-Null
            }
            return @(Get-ChildItem -LiteralPath $Out -Filter '*.pdf' | Sort-Object Name | ForEach-Object { $_.FullName })
        }
        'pages' {
            Status 'Salvando o PDF editado...' -1
            $tmp = Join-Path ([IO.Path]::GetTempPath()) ("harry-pdf-" + [guid]::NewGuid().ToString('N').Substring(0, 8) + '.pdf')
            Invoke-Qpdf @($Files[0], '--pages', '.', $Opt.Order, '--', $tmp) | Out-Null
            $rot = @($Opt.Rot | Where-Object { $_ })
            if ($rot.Count -gt 0) {
                Invoke-Qpdf (@($tmp) + @($rot | ForEach-Object { "--rotate=+$_" }) + @($Out)) | Out-Null
                Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
            } else { Move-Item -LiteralPath $tmp -Destination $Out -Force }
            return @($Out)
        }
        'lock' {
            Status 'Colocando a senha...' -1
            Invoke-Qpdf @('--encrypt', $Opt.Pw, $Opt.Pw, '256', '--', $Files[0], $Out) | Out-Null
            return @($Out)
        }
        'unlock' {
            Status 'Tirando a senha...' -1
            try { Invoke-Qpdf @("--password=$($Opt.Pw)", '--decrypt', $Files[0], $Out) | Out-Null }
            catch { if ("$_" -match 'senha') { throw 'a senha não confere. Confira maiúsculas e minúsculas.' } else { throw } }
            return @($Out)
        }
        'images' {
            New-ImagesPdf $Files $Out
            return @($Out)
        }
        'toimages' {
            return @(Save-PdfImages $Files[0] $Out $Opt.Fmt ([int]$Opt.Dpi))
        }
        'stamp' {
            Status 'Preparando o PDF...' -1
            $id = [guid]::NewGuid().ToString('N').Substring(0, 8)
            $t1 = Join-Path ([IO.Path]::GetTempPath()) "harry-st1-$id.pdf"
            $t2 = Join-Path ([IO.Path]::GetTempPath()) "harry-st2-$id.pdf"
            try {
                # Páginas giradas ficam "em pé" de verdade antes, para o número sair no lugar certo
                Invoke-Qpdf @($Files[0], '--flatten-rotation', $t1) | Out-Null
                Status 'Colocando números e marca d''água...' -1
                $sizes = Get-PdfPageSizes $t1
                New-StampPdf $sizes $t2 $Opt
                Invoke-Qpdf @($t1, '--overlay', $t2, '--', $Out) | Out-Null
            } finally { Remove-Item -LiteralPath $t1, $t2 -Force -ErrorAction SilentlyContinue }
            return @($Out)
        }
        'word' {
            $feitos = @()
            $eng = Get-WordEngine
            $k = 0
            foreach ($f in $Files) {
                $k++
                Status "Convertendo em PDF ($k de $($Files.Count)): $([IO.Path]::GetFileName($f))..." -1
                $dir = [IO.Path]::GetDirectoryName($f)
                $base = [IO.Path]::GetFileNameWithoutExtension($f)
                $dest = Join-Path $dir "$base.pdf"
                $j = 2
                while (Test-Path -LiteralPath $dest) { $dest = Join-Path $dir "$base ($j).pdf"; $j++ }
                [void](Convert-DocToPdf $f $dest $eng)
                $feitos += $dest
            }
            return $feitos
        }
        'imageseach' {
            $feitos = @()
            foreach ($f in $Files) {
                $dir = [IO.Path]::GetDirectoryName($f)
                $base = [IO.Path]::GetFileNameWithoutExtension($f)
                $dest = Join-Path $dir "$base.pdf"
                $k = 2
                while (Test-Path -LiteralPath $dest) { $dest = Join-Path $dir "$base ($k).pdf"; $k++ }
                New-ImagesPdf @($f) $dest
                $feitos += $dest
            }
            return $feitos
        }
    }
    throw "tarefa de PDF desconhecida: $Op"
}
'@

