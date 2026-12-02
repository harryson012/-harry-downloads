# ======================================================================
#  Instalação (atalhos na Área de Trabalho e no Menu Iniciar)
# ======================================================================
$LauncherCode = @'
using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Threading;
using System.Windows.Forms;

static class HarryLauncher {
    [STAThread]
    static void Main(string[] args) {
        Process proc = null;
        EventWaitHandle aberto = null;
        bool tray = false;
        foreach (string a in args) { if (string.Equals(a, "-Tray", StringComparison.OrdinalIgnoreCase)) tray = true; }
        try {
            if (!tray) { try { aberto = new EventWaitHandle(false, EventResetMode.ManualReset, "HarryDownloads.Aberto"); aberto.Reset(); } catch { aberto = null; } }
            string dir = AppDomain.CurrentDomain.BaseDirectory;
            string script = Path.Combine(dir, "HarryDownloads.ps1");
            string ps = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe");
            string extra = ""; foreach (string a in args) { extra += " " + ((a.Length == 0 || a.IndexOfAny(new char[] { ' ', '"', '\t' }) >= 0) ? "\"" + a.Replace("\"", "\\\"") + "\"" : a); }
            ProcessStartInfo psi = new ProcessStartInfo(ps, "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File \"" + script + "\"" + extra);
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.WorkingDirectory = dir;
            proc = Process.Start(psi);
        } catch (Exception ex) {
            MessageBox.Show("Nao foi possivel abrir o Harry Downloads:\n" + ex.Message, "Harry Downloads");
            return;
        }
        if (tray || aberto == null || proc == null) return;
        try { Splash(proc, aberto); } catch { }
    }

    static void Splash(Process proc, EventWaitHandle aberto) {
        Application.EnableVisualStyles();
        Color fundo = Color.FromArgb(0x1B, 0x17, 0x30), roxo = Color.FromArgb(0x6C, 0x4D, 0xF6);
        Form f = new Form();
        f.FormBorderStyle = FormBorderStyle.None;
        f.StartPosition = FormStartPosition.CenterScreen;
        f.ClientSize = new Size(380, 128);
        f.BackColor = fundo;
        f.Text = "Harry Downloads";
        f.ShowInTaskbar = true;
        try { f.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }
        GraphicsPath gp = new GraphicsPath();
        int r = 18, w = 380, h = 128;
        gp.AddArc(0, 0, r, r, 180, 90); gp.AddArc(w - r, 0, r, r, 270, 90); gp.AddArc(w - r, h - r, r, r, 0, 90); gp.AddArc(0, h - r, r, r, 90, 90); gp.CloseFigure();
        f.Region = new Region(gp);
        Label logo = new Label();
        logo.Text = "↓"; logo.TextAlign = ContentAlignment.MiddleCenter;
        logo.Font = new Font("Segoe UI", 22, FontStyle.Bold); logo.ForeColor = Color.White; logo.BackColor = roxo;
        logo.SetBounds(28, 34, 54, 54);
        Label t1 = new Label();
        t1.Text = "Harry Downloads"; t1.Font = new Font("Segoe UI", 16, FontStyle.Bold); t1.ForeColor = Color.White; t1.BackColor = fundo;
        t1.SetBounds(98, 30, 270, 34);
        Label t2 = new Label();
        t2.Text = "Abrindo..."; t2.Font = new Font("Segoe UI", 10); t2.ForeColor = Color.FromArgb(0xA9, 0xA4, 0xC0); t2.BackColor = fundo;
        t2.SetBounds(100, 66, 260, 24);
        Panel trilho = new Panel(); trilho.BackColor = Color.FromArgb(0x2E, 0x27, 0x50); trilho.SetBounds(0, 124, 380, 4);
        Panel barra = new Panel(); barra.BackColor = roxo; barra.SetBounds(-90, 0, 90, 4);
        trilho.Controls.Add(barra);
        f.Controls.Add(logo); f.Controls.Add(t1); f.Controls.Add(t2); f.Controls.Add(trilho);
        Stopwatch sw = Stopwatch.StartNew();
        System.Windows.Forms.Timer tm = new System.Windows.Forms.Timer();
        tm.Interval = 30;
        tm.Tick += delegate {
            barra.Left = (int)((sw.ElapsedMilliseconds / 3) % 470) - 90;
            if (sw.ElapsedMilliseconds > 8000) t2.Text = "Abrindo... (a primeira vez depois de atualizar demora um pouco mais)";
            bool fim;
            try { fim = aberto.WaitOne(0) || proc.HasExited; } catch { fim = true; }
            if (fim || sw.ElapsedMilliseconds > 90000) { tm.Stop(); f.Close(); }
        };
        f.Shown += delegate { tm.Start(); };
        Application.Run(f);
    }
}
'@

# Cria "Harry Downloads.exe": abre o programa sem janela do PowerShell e com o ícone embutido
function Build-Launcher([switch]$Local) {
    $exe = Join-Path $AppDir 'Harry Downloads.exe'
    # Lançador pronto que vem no pacote (compilado no GitHub): só copia
    $pre = Join-Path $PSScriptRoot 'Harry Downloads.exe'
    if ($Local) { try { Remove-Item -LiteralPath $exe -Force -ErrorAction Stop } catch { $exe = Join-Path $AppDir 'Harry Downloads (local).exe' } }
    if (-not $Local -and (Test-Path -LiteralPath $pre)) {
        if ($PSScriptRoot -ne $AppDir) { try { Copy-Item -LiteralPath $pre -Destination $exe -Force } catch {} }
        if (Test-Path -LiteralPath $exe) { return $exe }
    }
    $ico = Join-Path $AppDir 'HarryDownloads.ico'
    $msgs = @()
    try {
        $cp = New-Object System.CodeDom.Compiler.CompilerParameters
        $cp.GenerateExecutable = $true
        $cp.GenerateInMemory = $false
        $cp.OutputAssembly = $exe
        [void]$cp.ReferencedAssemblies.Add('System.dll')
        [void]$cp.ReferencedAssemblies.Add('System.Windows.Forms.dll')
        [void]$cp.ReferencedAssemblies.Add('System.Drawing.dll')
        $opts = '/target:winexe /optimize+'
        if (Test-Path -LiteralPath $ico) { $opts += " /win32icon:`"$ico`"" }
        $cp.CompilerOptions = $opts
        $prov = New-Object Microsoft.CSharp.CSharpCodeProvider
        $res = $prov.CompileAssemblyFromSource($cp, $LauncherCode)
        if ($res.Errors.HasErrors) {
            foreach ($er in $res.Errors) { $msgs += "CodeDom: $($er.ErrorText)"; Write-Host "  Aviso: $($er.ErrorText)" }
        }
    } catch { $msgs += "CodeDom: $($_.Exception.Message)"; Write-Host "  Aviso: nao consegui criar o executavel ($($_.Exception.Message))." }
    if (-not (Test-Path -LiteralPath $exe)) {
        # Plano B: o compilador do .NET Framework que vem no Windows
        try {
            $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
            if (-not (Test-Path -LiteralPath $csc)) { $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
            $src = Join-Path $env:TEMP 'HarryLauncher.cs'
            [IO.File]::WriteAllText($src, $LauncherCode)
            $a = @('/nologo', '/target:winexe', '/optimize+', "/out:$exe", '/r:System.Windows.Forms.dll', '/r:System.Drawing.dll')
            if (Test-Path -LiteralPath $ico) { $a += "/win32icon:$ico" }
            $out = & $csc @a $src 2>&1
            if ($LASTEXITCODE -ne 0) { $msgs += "csc: $($out -join ' ')" }
        } catch { $msgs += "csc: $($_.Exception.Message)" }
    }
    try {
        New-Item -ItemType Directory -Force -Path (Join-Path $AppDir 'logs') | Out-Null
        $st = if (Test-Path -LiteralPath $exe) { 'criado' } else { 'NAO criado' }
        [IO.File]::WriteAllLines((Join-Path $AppDir 'logs\instalacao.txt'), [string[]](@("$(Get-Date) Harry Downloads.exe $st") + $msgs))
    } catch {}
    if (Test-Path -LiteralPath $exe) { return $exe }
    return $null
}

function New-AppShortcut([string]$LinkPath, [string]$ScriptPath, [string]$Exe) {
    Remove-Item -LiteralPath $LinkPath -Force -ErrorAction SilentlyContinue
    $ws = New-Object -ComObject WScript.Shell
    $s = $ws.CreateShortcut($LinkPath)
    $ico = Join-Path $AppDir 'HarryDownloads.ico'
    if ($Exe) {
        $s.TargetPath = $Exe
        $s.Arguments = ''
        $s.IconLocation = "$Exe,0"
    } else {
        # Plano B: conhost em modo "headless" também não mostra janela
        $s.TargetPath = Join-Path $env:SystemRoot 'System32\conhost.exe'
        $s.Arguments = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptPath`""
        if (Test-Path -LiteralPath $ico) { $s.IconLocation = "$ico,0" }
    }
    $s.WorkingDirectory = $AppDir
    $s.Description = $AppName
    $s.Save()
}

if ($Install) {
    # Fecha o Harry Downloads que estiver aberto (outra janela do programa)
    try {
        Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction Stop |
            Where-Object { $_.CommandLine -like '*HarryDownloads.ps1*' -and $_.CommandLine -notlike '*-Install*' -and $_.ProcessId -ne $PID } |
            ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    } catch {}
    New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
    $dest = Join-Path $AppDir 'HarryDownloads.ps1'
    if ($PSCommandPath -ne $dest) { Copy-Item -LiteralPath $PSCommandPath -Destination $dest -Force }
    if ((Test-Path -LiteralPath $IconPath) -and ($IconPath -ne (Join-Path $AppDir 'HarryDownloads.ico'))) {
        try { Copy-Item -LiteralPath $IconPath -Destination (Join-Path $AppDir 'HarryDownloads.ico') -Force } catch {}
    }
    $srcTut = Join-Path $PSScriptRoot 'tutoriais'
    if ((Test-Path -LiteralPath $srcTut) -and ($PSScriptRoot -ne $AppDir)) {
        $dt = Join-Path $AppDir 'tutoriais'
        New-Item -ItemType Directory -Force -Path $dt | Out-Null
        Copy-Item -Path (Join-Path $srcTut '*.mp4') -Destination $dt -Force
        Copy-Item -Path (Join-Path $srcTut '*.json') -Destination $dt -Force -ErrorAction SilentlyContinue
    }
    # Partes internas já prontas (vêm no pacote): a primeira abertura fica tão rápida quanto as outras
    if ($PSScriptRoot -ne $AppDir) {
        foreach ($dl in @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter 'HarryTypes-*.dll' -ErrorAction SilentlyContinue)) {
            try { New-Item -ItemType Directory -Force -Path (Join-Path $AppDir 'cache') | Out-Null; Copy-Item -LiteralPath $dl.FullName -Destination (Join-Path $AppDir 'cache') -Force } catch {}
        }
    }
    $exe = Build-Launcher
    try { Get-ChildItem -LiteralPath $AppDir -File | Unblock-File } catch {}
    New-AppShortcut (Join-Path ([Environment]::GetFolderPath('Desktop')) "$AppName.lnk") $dest $exe
    New-AppShortcut (Join-Path ([Environment]::GetFolderPath('Programs')) "$AppName.lnk") $dest $exe
    # Atualiza o cache de ícones do Windows
    try { Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\ie4uinit.exe') -ArgumentList '-show' -WindowStyle Hidden -Wait } catch {}
    Write-Host ''
    Write-Host "  $AppName instalado com sucesso!"
    Write-Host '  Atalhos criados na Area de Trabalho e no Menu Iniciar.'
    Write-Host ''
    # Abre o programa. Se o Windows ou o antivírus bloquear o lançador (Acesso negado),
    # tenta de novo, depois cria um lançador local e, por último, abre sem lançador.
    $aberto = $false
    if ($exe) {
        for ($t = 0; $t -lt 3 -and -not $aberto; $t++) {
            try { Start-Process -FilePath $exe -ErrorAction Stop; $aberto = $true } catch { Start-Sleep -Milliseconds 1500 }
        }
        if (-not $aberto) {
            $exe2 = Build-Launcher -Local
            if ($exe2) {
                try { Start-Process -FilePath $exe2 -ErrorAction Stop; $aberto = $true; $exe = $exe2 } catch {}
            }
            if (-not $aberto) { $exe = $null }
            New-AppShortcut (Join-Path ([Environment]::GetFolderPath('Desktop')) "$AppName.lnk") $dest $exe
            New-AppShortcut (Join-Path ([Environment]::GetFolderPath('Programs')) "$AppName.lnk") $dest $exe
            try { [IO.File]::AppendAllText((Join-Path $AppDir 'logs\instalacao.txt'), "$(Get-Date) O lançador foi bloqueado ao abrir; usando: $(if ($exe) { $exe } else { 'conhost' })`r`n") } catch {}
        }
    }
    if (-not $aberto) {
        try { Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\conhost.exe') -ArgumentList "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$dest`"" -ErrorAction Stop }
        catch { Start-Process -FilePath 'powershell.exe' -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File `"$dest`"" -WindowStyle Hidden }
    }
    return
}

