# ---------- Estado ----------
$sync = [hashtable]::Synchronized(@{
    Queue  = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    Cancel = $false; Proc = $null; HasFF = $false; Prefix = ''; Note = ''; PrintFile = $null; SpTitle = $null
})
. ([scriptblock]::Create($Common))
$ErrorActionPreference = 'Continue'

$script:busy = $false
$script:site = ''
$script:det = $null
$script:selectedId = $null
$script:jobs = New-Object System.Collections.ArrayList
$script:pasted = $null
$script:pastedMarker = $null
$rxSpTrack = '(?:open\.spotify\.com/(?:intl-[\w-]+/)?track/|spotify:track:)([A-Za-z0-9]{22})'

function Get-DefaultOut {
    $dl = $null
    try { $dl = (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path } catch {}
    if (-not $dl) { $dl = Join-Path $env:USERPROFILE 'Downloads' }
    return (Join-Path $dl 'Harry Downloads')
}
$script:Out = Get-DefaultOut
# Chaves de API já configuradas (fixas no programa)
$script:Os = @{ ApiKey = 'MyLHkXVWHCq9VXVhYF8XUADYnCXGbiqY'; User = ''; Pass = '' }
$script:Tmdb = '1485bfd80bb152ed6521227ffee9d682'
$script:Cfg = @{ Theme = 'auto'; Notify = $true; ClipWatch = $true; GhRepo = 'harryson012/-harry-downloads'; AutoUpd = $true
                 ToolsUpd = ''; DenoUpd = ''; LastSeen = ''
                 Parallel = 2; Organize = $true; DupCheck = $true; Accent = 'roxo'; TrayClose = $true; Autostart = $false; TrayTip = $false; CanvaTip = $false; Owner = $false; Wizard = $false; CtxMenu = $true; SchedAt = '' }
$script:hadConfig = Test-Path -LiteralPath $ConfigPath
try {
    if (Test-Path -LiteralPath $ConfigPath) {
        $cfgFile = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
        if ($cfgFile.Out) {
            # Pasta de um backup vindo de outro computador: só usa se o disco existir
            $root = try { [IO.Path]::GetPathRoot("$($cfgFile.Out)") } catch { '' }
            if ($root -and (Test-Path -LiteralPath $root)) { $script:Out = "$($cfgFile.Out)" }
        }
        if ($cfgFile.Theme) { $script:Cfg.Theme = "$($cfgFile.Theme)" }
        if ($null -ne $cfgFile.Notify) { $script:Cfg.Notify = [bool]$cfgFile.Notify }
        if ($null -ne $cfgFile.ClipWatch) { $script:Cfg.ClipWatch = [bool]$cfgFile.ClipWatch }
        if ($null -ne $cfgFile.AutoUpd) { $script:Cfg.AutoUpd = [bool]$cfgFile.AutoUpd }
        foreach ($k in @('ToolsUpd', 'DenoUpd', 'LastSeen', 'Accent', 'SchedAt')) { if ($cfgFile.$k) { $script:Cfg[$k] = "$($cfgFile.$k)" } }
        foreach ($k in @('Organize', 'DupCheck', 'TrayClose', 'Autostart', 'TrayTip', 'CanvaTip', 'Owner', 'Wizard', 'CtxMenu')) { if ($null -ne $cfgFile.$k) { $script:Cfg[$k] = [bool]$cfgFile.$k } }
        if ($cfgFile.Parallel) { $script:Cfg.Parallel = [Math]::Min(3, [Math]::Max(1, [int]$cfgFile.Parallel)) }
        if ($cfgFile.OsUser) { $script:Os.User = "$($cfgFile.OsUser)" }
        if ($cfgFile.OsPass) {
            try {
                $sec = ConvertTo-SecureString "$($cfgFile.OsPass)"
                $script:Os.Pass = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
            } catch {}
        }
    }
} catch {}

# ---------- Atualizações ----------
$CurVersion = [version]$AppVersion
function Get-ScriptVersion([string]$text) {
    $m = [regex]::Match($text, '\$AppVersion\s*=\s*''([\d\.]+)''')
    if ($m.Success) { try { return [version]$m.Groups[1].Value } catch {} }
    return $null
}
function Read-UpdatePackage([string]$path) {
    $pkg = @{ Path = $path; Script = $null; Icon = $null; Version = $null }
    if ($path -like '*.zip') {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [IO.Compression.ZipFile]::OpenRead($path)
        try {
            foreach ($en in $zip.Entries) {
                if ($en.Name -in @('HarryDownloads.ps1', 'HarryDownloads.ico', 'HarryDownloads-icone.ico')) {
                    $ms = New-Object IO.MemoryStream
                    $st = $en.Open(); $st.CopyTo($ms); $st.Dispose()
                    if ($en.Name -like '*.ps1') { $pkg.Script = $ms.ToArray() } else { $pkg.Icon = $ms.ToArray() }
                }
            }
        } finally { $zip.Dispose() }
    } else {
        $pkg.Script = [IO.File]::ReadAllBytes($path)
    }
    if ($pkg.Script) { $pkg.Version = Get-ScriptVersion ([Text.Encoding]::UTF8.GetString($pkg.Script)) }
    return $pkg
}
function Extract-Tutorials([string]$zipPath) {
    $n = 0
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [IO.Compression.ZipFile]::OpenRead($zipPath)
        try {
            $dt = Join-Path $AppDir 'tutoriais'
            foreach ($en in $zip.Entries) {
                if ($en.FullName -like 'HarryTypes-*.dll' -and $en.FullName -notlike '*/*') {
                    try {
                        $cd = Join-Path $AppDir 'cache'
                        New-Item -ItemType Directory -Force -Path $cd | Out-Null
                        $dd = Join-Path $cd $en.Name
                        if (-not (Test-Path -LiteralPath $dd)) { $st = $en.Open(); $fs = [IO.File]::Create($dd); try { $st.CopyTo($fs) } finally { $fs.Dispose(); $st.Dispose() } }
                    } catch {}
                    continue
                }
                if ($en.FullName -eq 'Harry Downloads.exe') {
                    try {
                        $st = $en.Open(); $fs = [IO.File]::Create((Join-Path $AppDir 'Harry Downloads.exe'))
                        try { $st.CopyTo($fs) } finally { $fs.Dispose(); $st.Dispose() }
                    } catch {}
                    continue
                }
                if (($en.FullName -like 'tutoriais/*.mp4' -or $en.FullName -like 'tutoriais/*.json') -and $en.Name) {
                    New-Item -ItemType Directory -Force -Path $dt | Out-Null
                    $dest = Join-Path $dt $en.Name
                    $st = $en.Open()
                    $fs = [IO.File]::Create($dest)
                    try { $st.CopyTo($fs) } finally { $fs.Dispose(); $st.Dispose() }
                    $n++
                }
            }
        } finally { $zip.Dispose() }
    } catch {}
    return $n
}
function Find-Update {
    $best = $null
    $dirs = @((Split-Path (Get-DefaultOut) -Parent), [Environment]::GetFolderPath('Desktop')) | Select-Object -Unique
    foreach ($d in $dirs) {
        $files = @(Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue |
                   Where-Object { $_.Name -match '^HarryDownloads.*\.(zip|ps1)$' -and $_.LastWriteTime -gt (Get-Date).AddDays(-90) })
        foreach ($f in $files) {
            try {
                $pk = Read-UpdatePackage $f.FullName
                if ($pk.Version -and $pk.Version -gt $CurVersion -and (-not $best -or $pk.Version -gt $best.Version)) { $best = $pk }
            } catch {}
        }
    }
    return $best
}
function Apply-Update($pkg) {
    if (-not $pkg -or -not $pkg.Script) { return }
    if (Is-Downloading) {
        [void](Show-Msg 'Espere o download atual terminar (ou cancele) antes de atualizar.' 'Warning')
        return
    }
    New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
    $dest = Join-Path $AppDir 'HarryDownloads.ps1'
    [IO.File]::WriteAllBytes($dest, $pkg.Script)
    if ($pkg.Icon) {
        # Se o ícone estiver em uso, mantém o atual (é o mesmo desenho)
        try { [IO.File]::WriteAllBytes((Join-Path $AppDir 'HarryDownloads.ico'), $pkg.Icon) } catch {}
    }
    if ($pkg.Path -like '*.zip') { try { $ui.Player.Close() } catch {}; [void](Extract-Tutorials $pkg.Path) }
    try { Unblock-File -LiteralPath $dest } catch {}
    # Reaplica atalhos/ícone e abre a versão nova, sem janela
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$dest`" -Install"
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    [void][System.Diagnostics.Process]::Start($psi)
    Quit-App
}
function Offer-Update([switch]$Manual) {
    $pkg = Find-Update
    if (-not $pkg) { return $false }
    if ($pkg) {
        $nome = [IO.Path]::GetFileName($pkg.Path)
        if ((Show-Msg "Encontrei uma versão nova do Harry Downloads ($($pkg.Version)) no arquivo:`n$nome`n`nVocê está usando a versão $AppVersion. Atualizar agora? O programa vai fechar e abrir de novo sozinho." 'Question' 'YesNo') -eq 'Yes') {
            try { Apply-Update $pkg } catch { [void](Show-Msg "Não consegui instalar a atualização: $($_.Exception.Message)" 'Warning') }
        }
    }
    return $true
}

