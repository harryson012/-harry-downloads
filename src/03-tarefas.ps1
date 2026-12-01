# ======================================================================
#  Tarefas em segundo plano
# ======================================================================
$JobTools = @'
if ($Quiet) { function Status { } }
try {
    Ensure-Tools -Update -Deno:([bool]$Deno)
    Send @{ T = 'tools'; Ok = $true; Quiet = [bool]$Quiet; Deno = [bool]$Deno }
} catch {
    Send @{ T = 'tools'; Ok = $false; Quiet = [bool]$Quiet; Msg = $_.Exception.Message }
}
'@

$JobMedia = @'
function Done($h) {
    $h.T = 'done'; $h.Q = $true
    $files = @()
    if ($sync.PrintFile -and (Test-Path -LiteralPath $sync.PrintFile)) {
        $files = @([IO.File]::ReadAllLines($sync.PrintFile, [Text.Encoding]::UTF8) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique)
        Remove-Item -LiteralPath $sync.PrintFile -Force -ErrorAction SilentlyContinue
    }
    $h.Files = $files
    $h.SpTitle = $sync.SpTitle
    $h.ToolsUpd = [bool]$sync.ToolsUpdated
    $sync.PrintFile = $null
    Send $h
}
try {
    $sync.Prefix = ''
    $sync.Note = ''
    $sync.SpTitle = $null
    $sync.PrintFile = Join-Path $env:TEMP ('harry_arquivos_{0}.txt' -f [guid]::NewGuid().ToString('N'))
    Ensure-Tools
    $site = Get-Site $Url
    $social = $site -in @('Instagram', 'Twitter', 'TikTok', 'Facebook')
    $ok = $false
    if ($site -eq 'Spotify') {
        $spOut = if ($Organized) { $Out } else { Join-Path $Out 'Spotify' }
        $ok = Invoke-Spotify -Url $Url -Out $spOut -Bitrate $Bitrate
    } else {
        if ($Mode -eq 'mp3' -and -not $sync.HasFF) { throw 'O FFmpeg não está disponível, então não dá para gerar MP3. Escolha M4A, ou feche e abra o programa de novo (com internet) para ele baixar o FFmpeg.' }
        if (($ClipStart -or $ClipEnd) -and -not $sync.HasFF) { throw 'Para baixar só um trecho é preciso do FFmpeg. Feche e abra o programa de novo (com internet) para ele baixar o FFmpeg.' }
        $F = ''
        if ($Quality -and -not $social) { $F = "[height<=$Quality]" }
        if ($Mode -eq 'video') {
            if ($sync.HasFF) { $fa = @('-f', "bv*$F+ba/b$F/bv*+ba/b", '-S', 'ext:mp4:m4a', '--merge-output-format', 'mp4') }
            else { $fa = @('-f', "b$F/b") }
            if ($Subs) {
                $fa += @('--write-subs', '--sub-langs', 'pt.*')
                if ($sync.HasFF) { $fa += @('--convert-subs', 'srt') }
            }
        } elseif ($Mode -eq 'mp3') {
            $fa = @('-f', 'ba/b', '-x', '--audio-format', 'mp3', '--audio-quality', "$($Bitrate)K") + (Get-CoverArgs) + (Get-MusicMetaArgs)
        } else {
            if ($sync.HasFF) { $fa = @('-f', 'ba[ext=m4a]/ba/b', '-x', '--audio-format', 'm4a') + (Get-CoverArgs) + (Get-MusicMetaArgs) }
            else { $fa = @('-f', 'ba[ext=m4a]/ba') }
        }
        if ($social) {
            $pl = @('--yes-playlist')
            $tpl = if ($Organized) { Join-Path $Out '%(uploader_id,uploader,channel)s - %(id)s%(playlist_index& - {}|)s.%(ext)s' } else { Join-Path $Out "$site\%(uploader_id,uploader,channel)s - %(id)s%(playlist_index& - {}|)s.%(ext)s" }
        } elseif ($Playlist -or $Items -or ($site -eq 'SoundCloud' -and $Url -match '/sets/')) {
            $pl = @('--yes-playlist')
            $tpl = Join-Path $Out '%(playlist_title)s\%(playlist_index)03d - %(title)s.%(ext)s'
        } else {
            $pl = @('--no-playlist')
            $tpl = Join-Path $Out '%(title)s.%(ext)s'
        }
        if ($Items) { $pl += @('--playlist-items', $Items) }
        if ($Archive) {
            # Vídeo novo de um canal seguido: registra o vídeo para não baixar de novo
            $pl = @('--no-playlist', '--download-archive', $Archive)
            $tpl = Join-Path $Out '%(title)s.%(ext)s'
        }
        if ($ClipStart -or $ClipEnd) {
            $cs = if ($ClipStart) { $ClipStart } else { '0' }
            $ce = if ($ClipEnd) { $ClipEnd } else { 'inf' }
            $fa += @('--download-sections', "*$cs-$ce", '--force-keyframes-at-cuts')
            $tpl = $tpl.Replace('.%(ext)s', (' (trecho ' + ($cs -replace ':', '.') + '-' + ($ce -replace ':', '.') + ').%(ext)s'))
        }
        Status 'Conectando...' -1
        $base = $pl + $fa + @('-o', $tpl)
        $code = Run-YtDlp ($base + @($Url))
        if ($code -ne 0 -and -not $sync.Cancel -and -not $social) {
            # O site pode ter mudado: atualiza o motor de download e tenta mais uma vez
            Log 'Não deu certo. Atualizando o motor de download e tentando de novo...'
            Status 'Atualizando o motor de download...' -1
            $before = (Get-Item -LiteralPath (Join-Path $Tools 'yt-dlp.exe')).LastWriteTimeUtc
            $pf = $sync.PrintFile; $sync.PrintFile = $null
            $mx = $null
            try { $mx = New-Object System.Threading.Mutex($false, 'HarryDownloads.YtDlpUpdate'); [void]$mx.WaitOne(300000) } catch {}
            try {
                if ((Get-Item -LiteralPath (Join-Path $Tools 'yt-dlp.exe')).LastWriteTimeUtc -eq $before) { Run-YtDlp @('-U') | Out-Null }
            } catch {}
            try { if ($mx) { $mx.ReleaseMutex(); $mx.Dispose() } } catch {}
            $sync.PrintFile = $pf
            if ((Get-Item -LiteralPath (Join-Path $Tools 'yt-dlp.exe')).LastWriteTimeUtc -ne $before) {
                $sync.ToolsUpdated = $true
                Status 'Tentando de novo...' -1
                $code = Run-YtDlp ($base + @($Url))
            } else { Log 'O motor de download já estava atualizado.' }
        }
        if ($code -ne 0 -and -not $sync.Cancel -and $social) {
            Log "O $site pode estar pedindo login. Tentando com o login dos seus navegadores..."
            foreach ($c in (Get-CookieSources)) {
                if ($sync.Cancel) { break }
                Status "Tentando com o login do $($c.Name)..." -1
                $code = Run-YtDlp ($c.Args + $base + @($Url))
                if ($code -eq 0) { break }
            }
        }
        $ok = ($code -eq 0)
    }
    if ($sync.Cancel) {
        Done @{ Ok = $false; Cancel = $true; Msg = 'Download cancelado.' }
    } elseif ($ok) {
        Done @{ Ok = $true; Msg = 'Download concluído!'; Note = $sync.Note; Folder = $Out }
    } elseif ($social) {
        Done @{ Ok = $false; Msg = "O $site não liberou o download.`n`nEntre na sua conta pelo navegador (de preferência o Firefox), feche o navegador e tente de novo. Posts de contas privadas só funcionam se você segue o perfil." }
    } else {
        Done @{ Ok = $false; Msg = "Não foi possível baixar.`n`nConfira se o link está certo e se o conteúdo é público. Se continuar, feche e abra o programa de novo: ele atualiza as ferramentas sozinho ao abrir." }
    }
} catch {
    Done @{ Ok = $false; Msg = $_.Exception.Message }
}
'@

$JobChannels = @'
# Lista os vídeos mais recentes de canais/playlists e separa os que ainda não foram baixados
function Get-ArchKey($e, $j) {
    $k = "$($e.ie_key)"
    if (-not $k) { $k = "$($j.extractor_key)" }
    return ($k.ToLowerInvariant() + ' ' + "$($e.id)")
}
function Get-EntryUrl($e) {
    $u = "$($e.url)"
    if ($u -notmatch '^https?://') { $u = "$($e.webpage_url)" }
    if ($u -notmatch '^https?://' -and "$($e.ie_key)" -eq 'Youtube' -and $e.id) { $u = "https://www.youtube.com/watch?v=$($e.id)" }
    return $u
}
try {
    Ensure-Tools
    $res = @()
    foreach ($ch in @($List)) {
        if ($sync.Cancel) { break }
        $r = @{ Url = $ch.Url; Ok = $false; New = @(); Name = ''; Count = 0; Msg = '' }
        try {
            $n = if ($Op -eq 'add') { '30' } else { '15' }
            $j = Get-YtJson @('--playlist-end', $n, $ch.Url)
            $ents = @(@($j.entries) | Where-Object { $_ -and $_.id })
            if ("$($j._type)" -ne 'playlist' -or $ents.Count -eq 0) { throw 'Esse link não é de um canal ou de uma playlist (ou não tem vídeos públicos).' }
            $r.Name = if ($j.channel) { "$($j.channel)" } elseif ($j.uploader) { "$($j.uploader)" } elseif ($j.title) { "$($j.title)" } else { 'Canal' }
            $r.Name = ($r.Name -replace '\s+-\s+(Videos|Vídeos|Shorts|Lives?)$', '').Trim()
            $have = @{}
            if (Test-Path -LiteralPath $ch.Archive) { foreach ($l in [IO.File]::ReadAllLines($ch.Archive)) { if ($l.Trim()) { $have[$l.Trim().ToLowerInvariant()] = $true } } }
            if ($Op -eq 'add') {
                # Ao seguir, marca os vídeos que já existem: só os próximos serão baixados
                $lines = @($ents | ForEach-Object { Get-ArchKey $_ $j })
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $ch.Archive) | Out-Null
                [IO.File]::AppendAllLines($ch.Archive, [string[]]$lines)
                $r.Count = $ents.Count
            } else {
                $new = @()
                foreach ($e in $ents) {
                    if ($have.ContainsKey((Get-ArchKey $e $j))) { continue }
                    $u = Get-EntryUrl $e
                    if ($u) { $new += @{ Url = $u; Title = $(if ($e.title) { "$($e.title)" } else { $u }) } }
                }
                [array]::Reverse($new)
                $r.New = $new
            }
            $r.Ok = $true
        } catch { $r.Msg = $_.Exception.Message }
        $res += $r
    }
    Send @{ T = 'chan'; Op = $Op; Results = $res }
} catch {
    Send @{ T = 'chan'; Op = $Op; Results = @(); Error = $_.Exception.Message }
}
'@

$JobTransfer = @'
# Envia um arquivo (ou várias coisas compactadas num .zip) e devolve o link
function Send-Multipart([string]$url, $fields, [string]$fileField, [string]$path, [string]$label) {
    $boundary = '----HarryDownloads' + [guid]::NewGuid().ToString('N')
    $enc = New-Object System.Text.UTF8Encoding($false)
    $sb = New-Object System.Text.StringBuilder
    foreach ($k in $fields.Keys) { [void]$sb.Append("--$boundary`r`nContent-Disposition: form-data; name=`"$k`"`r`n`r`n$($fields[$k])`r`n") }
    $name = ([IO.Path]::GetFileName($path)) -replace '["\r\n]', ''
    [void]$sb.Append("--$boundary`r`nContent-Disposition: form-data; name=`"$fileField`"; filename=`"$name`"`r`nContent-Type: application/octet-stream`r`n`r`n")
    $head = $enc.GetBytes($sb.ToString())
    $tail = $enc.GetBytes("`r`n--$boundary--`r`n")
    $len = (Get-Item -LiteralPath $path).Length
    [Net.ServicePointManager]::Expect100Continue = $false
    $req = [Net.HttpWebRequest]::Create($url)
    $req.Method = 'POST'
    $req.ContentType = "multipart/form-data; boundary=$boundary"
    $req.ContentLength = $head.Length + $len + $tail.Length
    $req.AllowWriteStreamBuffering = $false
    $req.SendChunked = $false
    $req.Timeout = [int]::MaxValue
    $req.ReadWriteTimeout = 15 * 60 * 1000
    $req.UserAgent = 'HarryDownloads'
    $sync.XReq = $req
    $rs = $req.GetRequestStream()
    $fs = [IO.File]::OpenRead($path)
    try {
        $rs.Write($head, 0, $head.Length)
        $buf = New-Object byte[] (1MB)
        $sent = [long]0
        $t0 = [Diagnostics.Stopwatch]::StartNew()
        $last = -1
        while (($n = $fs.Read($buf, 0, $buf.Length)) -gt 0) {
            if ($sync.Cancel) { $req.Abort(); throw 'Envio cancelado.' }
            $rs.Write($buf, 0, $n)
            $sent += $n
            $ms = $t0.ElapsedMilliseconds
            if ($ms - $last -ge 400 -or $sent -eq $len) {
                $last = $ms
                $pct = [Math]::Round(100.0 * $sent / [Math]::Max(1, $len), 1)
                $vel = if ($ms -gt 0) { $sent / ($ms / 1000.0) } else { 0 }
                $resta = if ($vel -gt 0) { ($len - $sent) / $vel } else { -1 }
                Send @{ T = 'xprog'; V = $pct; Sent = $sent; Total = $len; Speed = $vel; Eta = $resta; S = $label }
            }
        }
        $rs.Write($tail, 0, $tail.Length)
    } finally { $fs.Dispose(); try { $rs.Dispose() } catch {} }
    Send @{ T = 'xprog'; V = 100; Sent = $len; Total = $len; Speed = 0; Eta = 0; S = 'Finalizando... (o serviço está processando o arquivo)' }
    try { $resp = $req.GetResponse() }
    catch [Net.WebException] {
        $corpo = ''
        try { if ($_.Exception.Response) { $corpo = (New-Object IO.StreamReader($_.Exception.Response.GetResponseStream())).ReadToEnd() } } catch {}
        $corpo = ($corpo -replace '<[^>]+>', ' ' -replace '\s+', ' ').Trim()
        if ($corpo.Length -gt 200) { $corpo = $corpo.Substring(0, 200) }
        throw "O serviço de envio deu erro ($($_.Exception.Message)) $corpo"
    }
    try {
        $sr = New-Object IO.StreamReader($resp.GetResponseStream(), [Text.Encoding]::UTF8)
        return $sr.ReadToEnd()
    } finally { $resp.Close() }
}
$DenoUpload = @"
const [url, path, fieldsJson, fileField, sizeArg] = Deno.args;
const fields = JSON.parse(fieldsJson);
const boundary = '----HarryDownloads' + crypto.randomUUID().replace(/-/g, '');
const enc = new TextEncoder();
let head = '';
for (const [k, v] of Object.entries(fields)) head += '--' + boundary + '\r\nContent-Disposition: form-data; name="' + k + '"\r\n\r\n' + v + '\r\n';
const name = path.split(/[\\/]/).pop().replace(/["\r\n]/g, '');
head += '--' + boundary + '\r\nContent-Disposition: form-data; name="' + fileField + '"; filename="' + name + '"\r\nContent-Type: application/octet-stream\r\n\r\n';
const headB = enc.encode(head), tailB = enc.encode('\r\n--' + boundary + '--\r\n');
const size = Number(sizeArg);
const file = await Deno.open(path, { read: true });
const reader = file.readable.getReader();
let sent = 0, last = 0;
const body = new ReadableStream({
  start(c) { c.enqueue(headB); },
  async pull(c) {
    const { done, value } = await reader.read();
    if (done) { c.enqueue(tailB); c.close(); return; }
    sent += value.length;
    const now = Date.now();
    if (now - last > 400 || sent === size) { last = now; console.log('P ' + sent + ' ' + size); }
    c.enqueue(value);
  }
});
const r = await fetch(url, { method: 'POST', headers: { 'content-type': 'multipart/form-data; boundary=' + boundary, 'user-agent': 'HarryDownloads' }, body, duplex: 'half' });
const t = new Uint8Array(await r.arrayBuffer());
let b = ''; for (const x of t) b += String.fromCharCode(x);
console.log('S ' + r.status);
console.log('R ' + btoa(b));
"@
function Send-MultipartDeno([string]$url, $fields, [string]$fileField, [string]$path, [string]$label) {
    $deno = Join-Path $Tools 'deno.exe'
    if (-not (Test-Path -LiteralPath $deno)) { throw 'O Deno não está instalado (feche e abra o programa para ele baixar as ferramentas).' }
    $js = Join-Path $env:TEMP 'harry-envio.js'
    [IO.File]::WriteAllText($js, $DenoUpload, (New-Object System.Text.UTF8Encoding($false)))
    $h = @{}; foreach ($k in $fields.Keys) { $h[$k] = "$($fields[$k])" }
    $fj = (ConvertTo-Json -InputObject $h -Compress)
    $hostName = ([Uri]$url).Host
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $deno
    $len = (Get-Item -LiteralPath $path).Length
    $psi.Arguments = "run --quiet --no-prompt --allow-net=$hostName --allow-read $(Quote-Arg $js) $(Quote-Arg $url) $(Quote-Arg $path) $(Quote-Arg $fj) $(Quote-Arg $fileField) $len"
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.EnvironmentVariables['DENO_NO_UPDATE_CHECK'] = '1'
    $psi.EnvironmentVariables['NO_COLOR'] = '1'
    # Confia nos mesmos certificados do Windows (redes de empresa/escola instalam o certificado delas ali)
    $psi.EnvironmentVariables['DENO_TLS_CA_STORE'] = 'system,mozilla'
    $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
    $pr = [Diagnostics.Process]::Start($psi)
    $sync.Proc = $pr
    $errTask = $pr.StandardError.ReadToEndAsync()
    $t0 = [Diagnostics.Stopwatch]::StartNew()
    $status = 0; $resp = ''
    while ($null -ne ($line = $pr.StandardOutput.ReadLine())) {
        if ($sync.Cancel) { try { $pr.Kill() } catch {}; throw 'Envio cancelado.' }
        if ($line -match '^P (\d+) (\d+)$') {
            $sent = [double]$Matches[1]; $tot = [double]$Matches[2]
            $ms = $t0.ElapsedMilliseconds
            $vel = if ($ms -gt 0) { $sent / ($ms / 1000.0) } else { 0 }
            $resta = if ($vel -gt 0) { ($tot - $sent) / $vel } else { -1 }
            $pct = [Math]::Round(100.0 * $sent / [Math]::Max(1, $tot), 1)
            if ($pct -ge 100) { Send @{ T = 'xprog'; V = 100; Sent = $tot; Total = $tot; Speed = 0; Eta = 0; S = 'Finalizando... (o serviço está processando o arquivo)' } }
            else { Send @{ T = 'xprog'; V = $pct; Sent = $sent; Total = $tot; Speed = $vel; Eta = $resta; S = $label } }
        } elseif ($line -match '^S (\d+)$') { $status = [int]$Matches[1] }
        elseif ($line -match '^R (.*)$') { try { $resp = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Matches[1])) } catch {} }
    }
    $pr.WaitForExit()
    $sync.Proc = $null
    if ($sync.Cancel) { throw 'Envio cancelado.' }
    if ($status -eq 0) {
        $el = @(($errTask.Result -replace '\x1b\[[0-9;]*m', '') -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        $e = ($el | Where-Object { $_ -match '^(error|Uncaught|TypeError|NotCapable|NotFound|PermissionDenied)' } | Select-Object -First 1)
        if (-not $e) { $e = ($el | Select-Object -First 1) }
        $causa = ($el | Where-Object { $_ -match 'Caused by|client error|dns|certificate|certificado|tls|connection|conex|os error|refused|reset' } | Select-Object -First 2) -join ' '
        if ($causa) { $e = "$e ($causa)" }
        throw "Não foi possível enviar: $e"
    }
    if ($status -ge 400) { throw "O serviço de envio deu erro ($status)." }
    return $resp
}
function Send-Upload([string]$url, $fields, [string]$fileField, [string]$path, [string]$label) {
    if ($env:HARRY_FAIL_HOSTS -and ($env:HARRY_FAIL_HOSTS -split ',') -contains ([Uri]$url).Host) { throw 'bloqueado (teste)' }
    if ($env:HARRY_FORCE_DENO -eq '1') { return (Send-MultipartDeno $url $fields $fileField $path $label) }
    try { return (Send-Multipart $url $fields $fileField $path $label) }
    catch {
        if ($sync.Cancel) { throw }
        $m = "$($_.Exception.Message) $($_.Exception.InnerException.Message)"
        if ($m -match 'SSL|TLS|seguro|secure|trust|confian|anulada|aborted|closed|fechada|conex|connection') {
            Send @{ T = 'xprog'; V = 0; S = 'A conexão segura do Windows falhou; tentando de outro jeito...' }
            $winErr = ($m.Trim() -replace '\s+', ' ')
            try { return (Send-MultipartDeno $url $fields $fileField $path $label) }
            catch { if ($sync.Cancel) { throw }; throw "Windows: $winErr | Deno: $($_.Exception.Message -replace '^Não foi possível enviar: ', '')" }
        }
        throw
    }
}
$tmpZip = $null
try {
    $paths = @($Paths | Where-Object { $_ -and (Test-Path -LiteralPath $_) })
    if ($paths.Count -eq 0) { throw 'Nenhum arquivo encontrado. Eles podem ter sido movidos ou apagados.' }
    $bloqueados = @('.exe', '.scr', '.cpl', '.jar', '.doc', '.docx', '.bat', '.cmd', '.msi', '.ps1', '.vbs', '.js')
    $precisaZip = $paths.Count -gt 1 -or (Test-Path -LiteralPath $paths[0] -PathType Container)
    $arquivo = $paths[0]
    if ($precisaZip) {
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $nomeZip = if ($ZipName) { $ZipName } elseif ($paths.Count -eq 1) { [IO.Path]::GetFileName($paths[0].TrimEnd('\')) } else { 'Arquivos' }
        $nomeZip = ($nomeZip -replace '[\\/:*?"<>|]', '').Trim()
        if (-not $nomeZip) { $nomeZip = 'Arquivos' }
        $dir = Join-Path $env:TEMP ('HarryEnvio_' + [guid]::NewGuid().ToString('N').Substring(0, 8))
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $tmpZip = Join-Path $dir "$nomeZip.zip"
        $todos = @()
        foreach ($pth in $paths) {
            if (Test-Path -LiteralPath $pth -PathType Container) {
                $base = Split-Path -Parent ($pth.TrimEnd('\'))
                foreach ($f in Get-ChildItem -LiteralPath $pth -Recurse -File -Force -ErrorAction SilentlyContinue) { $todos += ,@($f.FullName, $f.FullName.Substring($base.Length).TrimStart('\')) }
            } else { $todos += ,@($pth, [IO.Path]::GetFileName($pth)) }
        }
        $zip = [IO.Compression.ZipFile]::Open($tmpZip, 'Create')
        try {
            $i = 0
            $usados = @{}
            foreach ($t in $todos) {
                if ($sync.Cancel) { throw 'Envio cancelado.' }
                $i++
                $nome = $t[1] -replace '\\', '/'
                $k = $nome.ToLowerInvariant(); $c = 2
                while ($usados.ContainsKey($k)) { $nome = [IO.Path]::GetFileNameWithoutExtension($t[1]) + " ($c)" + [IO.Path]::GetExtension($t[1]); $k = $nome.ToLowerInvariant(); $c++ }
                $usados[$k] = $true
                Send @{ T = 'xprog'; V = -1; S = "Juntando os arquivos num .zip ($i de $($todos.Count))..." }
                [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $t[0], $nome, [IO.Compression.CompressionLevel]::Fastest)
            }
        } finally { $zip.Dispose() }
        $arquivo = $tmpZip
    }
    $tam = (Get-Item -LiteralPath $arquivo).Length
    if ($Service -eq 'tempsh' -and $tam -gt 2GB) { throw 'Para links de 3 dias, o limite é 2 GB. Escolha a opção "Sem prazo fixo", que não tem limite de tamanho.' }
    if ($Service -eq 'tmpfiles' -and $tam -gt 100MB) { throw 'Para links de 1 hora, o limite é 100 MB. Escolha outra opção de prazo.' }
    $label = "Enviando $([IO.Path]::GetFileName($arquivo))..."
    $link = $null; $servico = ''; $aviso = ''
    # Serviços de envio, em ordem. Se um estiver bloqueado (antivírus, rede) ou fora do ar, tenta o próximo.
    $todosServ = @(
        @{ Id = 'gofile'; Nome = 'Gofile'; Max = [double]::MaxValue; Time = '' }
        @{ Id = 'tempsh'; Nome = 'Temp.sh'; Max = 2GB; Time = '72h' }
        @{ Id = 'tmpfiles'; Nome = 'tmpfiles.org'; Max = 100MB; Time = '1h' }
    )
    $ordem = switch ($Service) { 'tempsh' { @('tempsh', 'gofile', 'tmpfiles') } 'tmpfiles' { @('tmpfiles', 'tempsh', 'gofile') } default { @('gofile', 'tempsh', 'tmpfiles') } }
    $falhas = @()
    foreach ($id in $ordem) {
        $sv = $todosServ | Where-Object { $_.Id -eq $id } | Select-Object -First 1
        if ($tam -gt $sv.Max) { continue }
        if ($falhas.Count -gt 0) { Send @{ T = 'xprog'; V = 0; S = "Tentando outro serviço de envio ($($sv.Nome))..." } }
        try {
            switch ($id) {
                'gofile' {
                    $txt = Send-Upload 'https://upload.gofile.io/uploadfile' @{} 'file' $arquivo $label
                    $j = $txt | ConvertFrom-Json
                    if ("$($j.status)" -ne 'ok') { throw "respondeu: $($j.status)" }
                    $link = "$($j.data.downloadPage)"
                    if (-not $link -and $j.data.parentFolderCode) { $link = "https://gofile.io/d/$($j.data.parentFolderCode)" }
                }
                'tempsh' {
                    $txt = "$(Send-Upload 'https://temp.sh/upload' @{} 'file' $arquivo $label)".Trim()
                    if ($txt -match '^https?://\S+$') { $link = $txt } else { throw "respondeu: $($txt.Substring(0, [Math]::Min(80, $txt.Length)))" }
                }
                'tmpfiles' {
                    $j = (Send-Upload 'https://tmpfiles.org/api/v1/upload' @{} 'file' $arquivo $label) | ConvertFrom-Json
                    $link = "$($j.data.url)"
                    if ($link -notmatch '^https?://') { throw 'não devolveu o link' }
                }
            }
            if (-not $link) { throw 'não devolveu o link' }
            $servico = $sv.Nome
            $Time = $sv.Time
            break
        } catch {
            if ($sync.Cancel) { throw }
            $link = $null
            $falhas += "$($sv.Nome): $($_.Exception.Message)"
        }
    }
    if (-not $link) {
        throw ("Nenhum serviço de envio conseguiu receber o arquivo. Isso costuma acontecer quando o antivírus ou a rede bloqueia sites de compartilhamento de arquivos.`n" + ($falhas -join "`n"))
    }
    $pedido = switch ($Service) { 'tempsh' { 'link de 3 dias' } 'tmpfiles' { 'link de 1 hora' } default { 'sem prazo fixo' } }
    if ($falhas.Count -gt 0) { $aviso = "O serviço principal não respondeu; o arquivo foi enviado pelo $servico (link $(if ($Time) { "válido por $($Time -replace 'h', ' horas')" } else { 'sem prazo fixo' }), em vez de $pedido)." }
    Send @{ T = 'xdone'; Ok = $true; Link = $link; Name = [IO.Path]::GetFileName($arquivo); Size = $tam; Service = $servico; Time = $Time; Aviso = $aviso }
} catch {
    $m = $_.Exception.Message
    if ($_.Exception.InnerException) { $m = $_.Exception.InnerException.Message }
    if ($sync.Cancel) { $m = 'Envio cancelado.' }
    elseif ($m -match 'remote name could not be resolved|Unable to connect|nome remoto|conectar') { $m = 'Sem conexão com a internet (ou o serviço de envio está fora do ar). Confira a internet e tente de novo.' }
    Send @{ T = 'xdone'; Ok = $false; Cancel = [bool]$sync.Cancel; Msg = $m }
} finally {
    $sync.XReq = $null
    if ($tmpZip) { try { Remove-Item -LiteralPath (Split-Path -Parent $tmpZip) -Recurse -Force -ErrorAction SilentlyContinue } catch {} }
}
'@

$JobPreview = @'
try {
    $a = @('--no-warnings', '--playlist-items', '1-300')
    if (-not $Playlist) { $a += '--no-playlist' }
    $j = Get-YtJson ($a + @($Url))
    if ($j._type -eq 'playlist') {
        $ents = @(@($j.entries) | Where-Object { $_ } | ForEach-Object { if ($_.title) { "$($_.title)" } else { "$($_.url)" } })
        $thumb = $null
        $fe = @($j.entries | Where-Object { $_ }) | Select-Object -First 1
        if ($fe -and $fe.thumbnails) { $thumb = "$((@($fe.thumbnails) | Select-Object -Last 1).url)" }
        if (-not $thumb -and $j.thumbnails) { $thumb = "$((@($j.thumbnails) | Select-Object -Last 1).url)" }
        $up = if ($j.uploader) { "$($j.uploader)" } elseif ($j.channel) { "$($j.channel)" } else { '' }
        Send @{ T = 'preview'; Pid = $PvId; Url = $Url; Ok = $true; IsList = $true; Title = "$($j.title)"; Uploader = $up; Entries = $ents; Thumb = $thumb; Sizes = @{} }
    } else {
        $fmts = @($j.formats | Where-Object { $_ })
        $fs = { param($f) $z = 0.0; if ($f.filesize) { $z = [double]$f.filesize } elseif ($f.filesize_approx) { $z = [double]$f.filesize_approx }; $z }
        $tbr = { param($f) $t = 0.0; [void][double]::TryParse("$($f.tbr)", [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$t); $t }
        $aud = $fmts | Where-Object { $_.vcodec -eq 'none' -and $_.acodec -and $_.acodec -ne 'none' } | Sort-Object { & $tbr $_ } -Descending | Select-Object -First 1
        $asz = if ($aud) { & $fs $aud } else { 0.0 }
        $sizes = @{ audio = $asz }
        foreach ($h in @(0, 1080, 720, 480, 360)) {
            $v = $fmts | Where-Object { $_.vcodec -and $_.vcodec -ne 'none' -and $_.height -and ($h -eq 0 -or [int]$_.height -le $h) } |
                 Sort-Object @{ Expression = { [int]$_.height }; Descending = $true }, @{ Expression = { & $tbr $_ }; Descending = $true } | Select-Object -First 1
            $sizes["$h"] = if ($v) { (& $fs $v) + $(if ($v.acodec -eq 'none') { $asz } else { 0 }) } else { 0.0 }
        }
        if ($sizes['0'] -le 0) { if ($j.filesize_approx) { $sizes['0'] = [double]$j.filesize_approx } elseif ($j.filesize) { $sizes['0'] = [double]$j.filesize } }
        $dur = ''
        if ($j.duration) { $ts = [TimeSpan]::FromSeconds([double]$j.duration); $dur = if ($ts.TotalHours -ge 1) { $ts.ToString('h\:mm\:ss') } else { $ts.ToString('m\:ss') } }
        $up = if ($j.uploader) { "$($j.uploader)" } elseif ($j.channel) { "$($j.channel)" } else { '' }
        Send @{ T = 'preview'; Pid = $PvId; Url = $Url; Ok = $true; IsList = $false; Title = "$($j.title)"; Uploader = $up; Duration = $dur; Thumb = "$($j.thumbnail)"; Sizes = $sizes }
    }
} catch {
    Send @{ T = 'preview'; Pid = $PvId; Url = $Url; Ok = $false; Msg = $_.Exception.Message }
}
'@

$JobGhCheck = @'
try {
    $r = Invoke-RestMethod -UseBasicParsing -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers @{ 'User-Agent' = 'HarryDownloads'; 'Accept' = 'application/vnd.github+json' }
    $m = [regex]::Match("$($r.tag_name) $($r.name)", '(\d+(\.\d+)+)')
    $asset = @($r.assets) | Where-Object { $_.name -like 'HarryDownloads*.zip' } | Select-Object -First 1
    if (-not $m.Success) { throw 'A versão publicada no GitHub não tem um número de versão (ex.: v1.6).' }
    if (-not $asset) { throw 'A versão publicada no GitHub não tem o arquivo HarryDownloads.zip anexado.' }
    Send @{ T = 'gh'; Ok = $true; Version = $m.Groups[1].Value; Url = "$($asset.browser_download_url)"; Notes = "$($r.body)"; Manual = $Manual }
} catch {
    $msg = $_.Exception.Message
    if ($msg -match '404') { $msg = 'Não encontrei uma versão publicada nesse repositório do GitHub (confira o nome e se o repositório é público).' }
    Send @{ T = 'gh'; Ok = $false; Msg = $msg; Manual = $Manual }
}
'@

$JobGhDownload = @'
try {
    Status "Baixando a versão $Version do GitHub..." -1
    $dest = Join-Path $Dest ("HarryDownloads-v$Version.zip")
    Save-Url $Url $dest
    Status 'Atualização baixada.' 100
    Send @{ T = 'ghdl'; Ok = $true; Path = $dest }
} catch {
    Send @{ T = 'ghdl'; Ok = $false; Msg = $_.Exception.Message }
}
'@

$JobSearch = @'
try {
    if ($CatIndex -eq 8) {
        # Filmes abertos da Blender (canal oficial no YouTube, licença Creative Commons)
        Ensure-Tools
        $q = if ($Query) { "$Query open movie" } else { 'open movie' }
        $j = Get-YtJson @('--playlist-items', '1-40', ("https://www.youtube.com/@BlenderOfficial/search?query=" + [Uri]::EscapeDataString($q)))
        $items = @(foreach ($en in @($j.entries)) {
            if (-not $en.id -or "$($en.url)" -match '/(channel|playlist|@)') { continue }
            $dur = ''
            if ($en.duration) { $ts = [TimeSpan]::FromSeconds([double]$en.duration); $dur = if ($ts.TotalHours -ge 1) { $ts.ToString('h\:mm\:ss') } else { $ts.ToString('m\:ss') } }
            [pscustomobject]@{ Title = "$($en.title)"; Year = ''; Downloads = $dur; Id = "yt:$($en.id)"; Src = 'yt' }
        })
        Send @{ T = 'results'; Items = $items }
        return
    }
    $colls = @('collection:(feature_films)', 'collection:(classic_tv)', 'collection:(animationandcartoons)',
               'collection:(silent_films)', 'collection:(sci-fi_horror)', 'collection:(film_noir)',
               'collection:(prelinger)', 'mediatype:(movies)')
    $words = @(($Query -replace '[":()\[\]{}^~*?\\/!+-]', ' ') -split '\s+' | Where-Object { $_ })
    if ($words.Count -gt 0) { $full = "title:($($words -join ' AND ')) AND mediatype:(movies) AND $($colls[$CatIndex])" }
    elseif ($CatIndex -lt 7) { $full = "mediatype:(movies) AND $($colls[$CatIndex])" }
    else { throw 'Digite o nome do que você procura.' }
    $u = 'https://archive.org/advancedsearch.php?q=' + [Uri]::EscapeDataString($full) +
         '&fl%5B%5D=identifier&fl%5B%5D=title&fl%5B%5D=year&fl%5B%5D=downloads&sort%5B%5D=downloads+desc&rows=60&page=1&output=json'
    $r = (Get-Page $u).Text | ConvertFrom-Json
    $items = @(foreach ($d in $r.response.docs) {
        $dl = 0.0
        [void][double]::TryParse("$($d.downloads)", [ref]$dl)
        [pscustomobject]@{
            Title     = (@($d.title) -join ' ')
            Year      = "$($d.year)"
            Downloads = ('{0:N0} downloads' -f $dl)
            Id        = "$($d.identifier)"
            Src       = 'ia'
        }
    })
    Send @{ T = 'results'; Items = $items }
} catch {
    Send @{ T = 'results'; Items = @(); Error = $_.Exception.Message }
}
'@

$JobDetails = @'
function FileUrl([string]$id, [string]$name) {
    return "https://archive.org/download/$id/" + ((($name -split '/') | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/')
}
try {
    $m = (Get-Page "https://archive.org/metadata/$Id").Text | ConvertFrom-Json
    $md = $m.metadata
    $title = (@($md.title) -join ' ')
    $desc = ((@($md.description) -join ' ') -replace '<[^>]+>', ' ' -replace '&nbsp;', ' ' -replace '&amp;', '&' -replace '\s+', ' ').Trim()
    if ($desc.Length -gt 700) { $desc = $desc.Substring(0, 700) + '...' }
    $files = @($m.files)
    $tor = $files | Where-Object { $_.name -like '*_archive.torrent' } | Select-Object -First 1
    $subs = @($files | Where-Object { $_.name -match '\.(srt|vtt|ass|ssa)$' } | ForEach-Object { @{ Name = "$($_.name)"; Url = (FileUrl $Id $_.name) } })
    $vid = $files | Where-Object { $_.name -match '\.(mp4|m4v|mkv|avi|ogv|mpeg|mpg)$' } |
        Sort-Object @{ Expression = { if ($_.name -match '\.mp4$') { 1 } else { 0 } }; Descending = $true },
                    @{ Expression = { $s = 0.0; [void][double]::TryParse("$($_.size)", [ref]$s); $s }; Descending = $true } |
        Select-Object -First 1
    $year = ''
    $ym = [regex]::Match("$(@($md.year) -join ' ') $(@($md.date) -join ' ')", '\b(1[89]\d{2}|20\d{2})\b')
    if ($ym.Success) { $year = $ym.Value }
    $imdb = ''
    $im = [regex]::Match((@($md.'external-identifier') -join ' ') + ' ' + (@($md.imdb) -join ' '), 'tt(\d{5,})')
    if ($im.Success) { $imdb = $im.Groups[1].Value }
    $info = @()
    if ($md.year) { $info += "Ano: $(@($md.year) -join ' ')" }
    if ($md.runtime) { $info += "Duração: $(@($md.runtime) -join ' ')" }
    if ($md.language) { $info += "Idioma: $(@($md.language) -join ', ')" }
    if ($vid) {
        $sz = 0.0; [void][double]::TryParse("$($vid.size)", [ref]$sz)
        if ($sz -gt 0) { $info += ('Vídeo: {0:N0} MB' -f ($sz / 1MB)) }
    }
    Send @{
        T = 'details'; Id = $Id; Title = $title; Desc = $desc; Info = ($info -join '   •   ')
        Torrent = $(if ($tor) { FileUrl $Id $tor.name } else { $null })
        Video = $(if ($vid) { FileUrl $Id $vid.name } else { $null })
        Subs = $subs; Year = $year; Imdb = $imdb
    }
} catch {
    Send @{ T = 'details'; Id = $Id; Error = $_.Exception.Message }
}
'@

$JobArchive = @'
try {
    $dir = Join-Path $Out 'Filmes'
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $base = Clean $Det.Title
    if (-not $base) { $base = $Det.Id }
    $temSub = @($Det.Subs).Count -gt 0
    # Sem legenda no acervo: busca uma em português no OpenSubtitles
    function Try-PtSub {
        if ($temSub) { return '' }
        if (-not $OS -or -not $OS.ApiKey) { return '' }
        try {
            Status 'Procurando legenda em português no OpenSubtitles...' -1
            $f = Get-OSPortuguese $OS $Det.Title $Det.Year $Det.Imdb (Join-Path $dir $base)
            return "`n`nLegenda em português baixada: $([IO.Path]::GetFileName($f))"
        } catch { return "`n`nLegenda em português: $($_.Exception.Message)" }
    }
    if ($Det.Src -eq 'yt') {
        Ensure-Tools
        $subArgs = @('--write-subs', '--sub-langs', 'pt.*')
        if ($sync.HasFF) { $subArgs += @('--convert-subs', 'srt') }
        $o = Join-Path $dir ($base.Replace('%', '%%') + '.%(ext)s')
        if ($What -eq 'subs') {
            Status 'Procurando legenda em português...' -1
            $before = @(Get-ChildItem -LiteralPath $dir -Filter "$base*.srt" -ErrorAction SilentlyContinue).Count
            $code = Run-YtDlp (@('--skip-download') + $subArgs + @('-o', $o, $Det.Video))
            $after = @(Get-ChildItem -LiteralPath $dir -Filter "$base*.srt" -ErrorAction SilentlyContinue).Count
            if ($after -gt $before) { Send @{ T = 'done'; Ok = $true; Msg = 'Legenda em português baixada.'; Folder = $dir } }
            else { Send @{ T = 'done'; Ok = $false; Msg = 'Este vídeo não tem legenda em português.' } }
        } else {
            Status 'Iniciando o download do filme...' -1
            $fa = if ($sync.HasFF) { @('-f', 'bv*+ba/b', '-S', 'ext:mp4:m4a', '--merge-output-format', 'mp4') } else { @('-f', 'b') }
            $code = Run-YtDlp ($fa + $subArgs + @('--no-playlist', '-o', $o, $Det.Video))
            if ($sync.Cancel) { Send @{ T = 'done'; Ok = $false; Cancel = $true; Msg = 'Download cancelado.' } }
            elseif ($code -eq 0) { Send @{ T = 'done'; Ok = $true; Msg = 'Filme baixado! (com legenda em português, se o vídeo tiver)'; Folder = $dir } }
            else { Send @{ T = 'done'; Ok = $false; Msg = 'Não foi possível baixar o filme.' } }
        }
    } elseif ($What -eq 'torrent') {
        Status 'Baixando o arquivo .torrent...' -1
        $dest = Join-Path $dir "$base.torrent"
        Save-Url $Det.Torrent $dest
        $extra = Try-PtSub
        Send @{ T = 'done'; Ok = $true; Msg = 'Arquivo .torrent salvo.' + $extra; Folder = $dir; OpenFile = $dest }
    } elseif ($What -eq 'subs' -and -not $temSub) {
        if (-not $OS -or -not $OS.ApiKey) { throw "Este título não tem legenda no acervo.`n`nA busca de legendas no OpenSubtitles não está disponível no momento." }
        Status 'Procurando legenda em português no OpenSubtitles...' -1
        $f = Get-OSPortuguese $OS $Det.Title $Det.Year $Det.Imdb (Join-Path $dir $base)
        Send @{ T = 'done'; Ok = $true; Msg = "Legenda em português baixada do OpenSubtitles:`n$([IO.Path]::GetFileName($f))"; Folder = $dir }
    } elseif ($What -eq 'subs') {
        $subs = @($Det.Subs); $n = 0
        foreach ($s in $subs) {
            $n++
            Status "Baixando legenda $n de $($subs.Count)..." -1
            $ext = [IO.Path]::GetExtension($s.Name)
            $nm = if ($subs.Count -eq 1) { "$base$ext" } else { "$base." + (Clean ([IO.Path]::GetFileName($s.Name))) }
            Save-Url $s.Url (Join-Path $dir $nm)
        }
        Send @{ T = 'done'; Ok = $true; Msg = "$n legenda(s) salva(s)."; Folder = $dir }
    } else {
        Ensure-Tools
        Status 'Iniciando o download do vídeo...' -1
        $code = Run-YtDlp @('-o', (Join-Path $dir ($base.Replace('%', '%%') + '.%(ext)s')), $Det.Video)
        if ($sync.Cancel) { Send @{ T = 'done'; Ok = $false; Cancel = $true; Msg = 'Download cancelado.' } }
        elseif ($code -eq 0) { $extra = Try-PtSub; Send @{ T = 'done'; Ok = $true; Msg = 'Vídeo baixado!' + $extra; Folder = $dir } }
        else { Send @{ T = 'done'; Ok = $false; Msg = 'Não foi possível baixar o vídeo. Tente o .torrent.' } }
    }
} catch {
    Send @{ T = 'done'; Ok = $false; Msg = $_.Exception.Message }
}
'@

$JobNarrate = @'
function NS([string]$t) { Send @{ T = 'narrprog'; S = $t } }
try {
    Ensure-Tools
    if (-not $sync.HasFF) { throw 'O FFmpeg é necessário para montar a narração. Feche e abra o programa de novo (com internet) para ele baixar o FFmpeg.' }
    $tts = New-Tts
    if (-not $tts) { Send @{ T = 'narr'; Ok = $false; NoVoice = $true }; return }
    $tmp = Join-Path $env:TEMP 'HarryNarracao'
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    $prontos = 0; $k = 0
    foreach ($f in $Files) {
        $k++
        $video = Join-Path $Dir $f
        $json = [IO.Path]::ChangeExtension($video, '.json')
        $out = [IO.Path]::ChangeExtension($video, '.narrado.mp4')
        if (-not (Test-Path -LiteralPath $video) -or -not (Test-Path -LiteralPath $json)) { continue }
        if ((Test-Path -LiteralPath $out) -and -not $Force -and
            (Get-Item -LiteralPath $out).LastWriteTime -gt (Get-Item -LiteralPath $video).LastWriteTime) { $prontos++; continue }
        NS "Gravando a narração do tutorial $k de $($Files.Count)..."
        $segs = @(([IO.File]::ReadAllText($json, [Text.Encoding]::UTF8) | ConvertFrom-Json).segments)
        $a = @('-y', '-loglevel', 'error', '-i', $video)
        $filt = @(); $labels = ''; $prevEnd = 0.0; $n = 0
        foreach ($sg in $segs) {
            $wav = Join-Path $tmp ('{0}-{1}.wav' -f $k, $n)
            $max = [double]$sg.max
            $dur = 0.0
            foreach ($sp in @(1.0, 1.15, 1.3)) {
                Save-Speech $tts "$($sg.text)" $wav $sp
                $dur = Get-WavSeconds $wav
                if ($dur -le $max + 0.3) { break }
            }
            $start = [Math]::Max([double]$sg.t, $prevEnd + 0.15)
            $prevEnd = $start + $dur
            $ms = [int]($start * 1000)
            $a += @('-i', $wav)
            $n++
            $filt += "[$($n):a]aresample=44100,adelay=delays=$($ms):all=1[a$n]"
            $labels += "[a$n]"
        }
        if ($n -eq 0) { continue }
        $fc = ($filt -join ';') + ";$($labels)amix=inputs=$($n):normalize=0:duration=longest,apad[aout]"
        $part = $out + '.part.mp4'
        $a += @('-filter_complex', $fc, '-map', '0:v', '-map', '[aout]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '160k', '-shortest', $part)
        $code = Run-Ffmpeg $a
        if ($code -eq 0 -and (Test-Path -LiteralPath $part)) {
            Move-Item -LiteralPath $part -Destination $out -Force
            $prontos++
        } else {
            Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
            Log "Não consegui montar a narração de $f."
        }
    }
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    Send @{ T = 'narr'; Ok = ($prontos -gt 0); Voice = $tts.Name; Count = $prontos }
} catch {
    Send @{ T = 'narr'; Ok = $false; Msg = $_.Exception.Message }
}
'@

$JobWatchSearch = @'
try {
    $r = Invoke-Tmdb 'search/multi' ("query=" + [Uri]::EscapeDataString($Query) + "&language=pt-BR&region=BR&include_adult=false")
    $items = @(foreach ($x in @($r.results)) {
        if ($x.media_type -notin @('movie', 'tv')) { continue }
        $dt = "$($x.release_date)$($x.first_air_date)"
        [pscustomobject]@{
            Title = $(if ($x.title) { "$($x.title)" } else { "$($x.name)" })
            Type  = $(if ($x.media_type -eq 'movie') { 'Filme' } else { 'Série' })
            Year  = $(if ($dt.Length -ge 4) { $dt.Substring(0, 4) } else { '' })
            Id    = "$($x.media_type)/$($x.id)"
        }
    })
    Send @{ T = 'wresults'; Items = $items }
} catch {
    $e = $_.Exception.Message
    if ($e -eq 'NOKEY') { $e = 'O serviço de Onde assistir não respondeu agora. Use o botão "Abrir no JustWatch".' }
    Send @{ T = 'wresults'; Items = @(); Error = $e }
}
'@

$JobWatchDetails = @'
try {
    $info = Invoke-Tmdb $Id 'language=pt-BR'
    $wp = Invoke-Tmdb "$Id/watch/providers" ''
    $br = $wp.results.BR
    $linhas = @()
    $tipos = [ordered]@{ flatrate = '📺 Assinatura'; free = '🆓 Grátis'; ads = '🆓 Grátis com anúncios'; rent = '💵 Aluguel'; buy = '🛒 Compra' }
    if ($br) {
        foreach ($k in $tipos.Keys) {
            $nomes = @($br.$k | ForEach-Object { $_.provider_name } | Select-Object -Unique)
            if ($nomes.Count -gt 0) { $linhas += "$($tipos[$k]): $($nomes -join ', ')" }
        }
    }
    $txt = if ($linhas.Count -gt 0) { $linhas -join "`n`n" } else { 'Não está disponível em nenhum serviço no Brasil no momento (segundo a JustWatch).' }
    Send @{ T = 'wdetails'; Id = $Id; Title = $(if ($info.title) { "$($info.title)" } else { "$($info.name)" }); Text = $txt; Overview = "$($info.overview)"; Link = "$($br.link)" }
} catch {
    Send @{ T = 'wdetails'; Id = $Id; Error = $_.Exception.Message }
}
'@

