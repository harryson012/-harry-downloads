<#
    Harry Downloads 1.0
    Baixa vídeos e músicas (YouTube, Instagram, Twitter/X, TikTok, Facebook,
    SoundCloud, Twitch, Vimeo, Spotify) e
    filmes, séries e desenhos em domínio público (Internet Archive).

    Instalar:  powershell -ExecutionPolicy Bypass -File HarryDownloads.ps1 -Install
    Ou simplesmente dê dois cliques em "Instalar Harry Downloads.bat".
#>
param([switch]$Install, [switch]$Diagnose, [switch]$Tray, [switch]$SelfTest, [string]$Acao, [string]$Arquivo, [string]$BuildTypes)
$script:t0 = [Diagnostics.Stopwatch]::StartNew()

$AppName    = 'Harry Downloads'
$AppVersion = '1.15.0'
# O que mudou em cada versão (aparece na tela "Novidades" e nas notas da release)
$Novidades = [ordered]@{
    '1.15.0' = @(
        'Nova aba Livros grátis: busque e baixe livros em domínio público ou liberados, do Project Gutenberg e do Internet Archive.',
        'Baixe em EPUB (celular e leitores), PDF ou texto; os livros vão para a pasta Livros e aparecem no Histórico.'
    )
    '1.14.0' = @(
        'Ferramentas de PDF: nova opção "Word em PDF", que converte documentos .docx, .doc, .rtf, .odt e .txt em PDF.',
        'Usa o Microsoft Word ou o LibreOffice (gratuito) que estiver instalado no computador.',
        'Também no botão direito do mouse em documentos do Word: "Converter em PDF".'
    )
    '1.13.2' = @(
        'Abre mais rápido: as partes internas já vêm prontas, então a primeira abertura depois de instalar ou atualizar não demora mais que as outras.',
        'Ao clicar no ícone aparece na hora uma telinha "Abrindo...", até a janela do programa ficar pronta.'
    )
    '1.13.1' = @(
        'Converter: nova opção "Diminuir vídeo", que comprime o vídeo para caber num tamanho (16 MB, 25 MB do Gmail, 50 MB, 100 MB ou outro).',
        'Também no botão direito do mouse em vídeos: "Diminuir vídeo (WhatsApp, e-mail)".'
    )
    '1.13.0' = @(
        'Nova aba Converter vídeo e áudio: vídeo para MP4, ou só o áudio em MP3, M4A ou WAV.',
        'PDF: numerar páginas, colocar marca d''água e transformar páginas em imagens JPG ou PNG.',
        'Agende a fila de downloads para começar num horário (por exemplo, de madrugada).',
        'Botão direito do mouse no Windows: abra PDFs, imagens, vídeos e músicas direto na ferramenta certa.',
        'Busca rápida: aperte Ctrl+K e digite o que quer fazer.',
        'Visual: fila de downloads em cartões com miniatura, chaves liga/desliga, barras de rolagem finas e barra de status mais limpa.'
    )
    '1.12.1' = @(
        'Ferramentas de PDF: a opção "JPG e PNG em PDF" converte imagens em um PDF só ou em um PDF para cada imagem.',
        'Em "Juntar", dá para misturar PDFs com imagens JPG e PNG: as imagens viram páginas.'
    )
    '1.12.0' = @(
        'Nova aba Ferramentas de PDF: junte vários PDFs em um, separe páginas e transforme fotos em PDF.',
        'Edite as páginas vendo as miniaturas: gire, mude de ordem ou apague.',
        'Coloque ou tire a senha de um PDF. Tudo é feito no seu computador, sem enviar nada para a internet.'
    )
    '1.11.1' = @(
        'Os emojis que restavam viraram ícones nítidos: botões, listas de escolha, boas-vindas e novidades.',
        'A lista de arquivos para enviar mostra ícones de pasta e de arquivo no mesmo estilo.'
    )
    '1.11.0' = @(
        'Visual novo: ícones nítidos no menu e nos formatos, no lugar dos emojis.',
        'O menu mostra a aba aberta com uma barrinha na cor escolhida, e o logo ganhou um selo.',
        'O aviso das ferramentas fica num cartão no pé do menu, e os botões respondem ao clique.'
    )
    '1.10.0' = @(
        'Listas com a linha selecionada no visual do programa, também no modo escuro.',
        'Perfis de um clique na aba Baixar: Música para o carro, Podcast leve, Vídeo para WhatsApp e Melhor qualidade.',
        'A fila de downloads fica salva: se o computador desligar no meio, ela volta na próxima vez que o programa abrir e continua de onde parou.',
        'Quem instala o programa pela primeira vez vê um passo a passo rápido: pasta, aparência e como baixar.'
    )
    '1.9.0' = @(
        'As caixas de escolha (tema, qualidade, prazo do link etc.) agora seguem o visual do programa, também no modo escuro.',
        'Botão Usar no Canva no Histórico: abre o Canva e deixa o arquivo pronto para colocar no seu design.',
        'Enviar arquivos: prévia das fotos e vídeos escolhidos, e prazos que funcionam de verdade (sem prazo, 3 dias ou 1 hora).',
        'Relatar erro no GitHub: um clique abre o relato já preenchido com os detalhes técnicos (sem dados pessoais).',
        'O programa abre mais rápido: as partes internas ficam prontas depois da primeira vez.'
    )
    '1.8.5' = @(
        'No menu, Filmes e séries livres subiu para logo abaixo de Baixar vídeos e músicas, e Enviar arquivos foi para o lugar dele.'
    )
    '1.8.4' = @(
        'Envio de arquivos em redes de empresa ou escola: o programa passa a aceitar os certificados de segurança instalados no Windows.'
    )
    '1.8.3' = @(
        'Envio de arquivos mais resistente: se um serviço de envio estiver bloqueado pelo antivírus ou pela rede, o programa tenta outros (Temp.sh, Litterbox, tmpfiles.org) e avisa por qual enviou.'
    )
    '1.8.2' = @(
        'Corrigido o envio de arquivos com vírgula ou acento no nome, quando a conexão segura do Windows falha.'
    )
    '1.8.1' = @(
        'Corrigido o erro "Não foi possível criar um canal seguro para SSL/TLS" ao enviar arquivos: se a conexão segura do Windows falhar, o programa envia de outro jeito.'
    )
    '1.8.0' = @(
        'Nova aba Enviar arquivos: mande arquivos e pastas grandes para qualquer pessoa. O programa envia para a internet e te dá um link para compartilhar.',
        'O link pode ser copiado, enviado por e-mail ou pelo WhatsApp, e os envios ficam guardados na lista de enviados.'
    )
    '1.7.6' = @(
        'Corrigido o erro "Acesso negado" ao abrir o programa depois de instalar ou atualizar: se o Windows ou o antivírus bloquear o atalho, o programa abre de outro jeito e refaz o atalho.'
    )
    '1.7.5' = @(
        'Sempre que você fecha a janela, aparece um aviso de que o Harry Downloads continua aberto, minimizado ao lado do relógio.'
    )
    '1.7.4' = @(
        'Instalador e atalho do programa agora vêm prontos e identificados (nome, versão e autor), o que reduz alarmes falsos de antivírus.'
    )
    '1.7.3' = @(
        'Novo instalador em um único arquivo (HarryDownloads-Instalador.exe), fácil de repassar para outras pessoas.',
        'A instalação ficou mais resistente: o atalho do programa é criado mesmo quando o primeiro método do Windows falha.'
    )
    '1.7.2' = @(
        'Configurações mais simples: a opção de instalar as atualizações sozinho foi para o quadro Atualizações.'
    )
    '1.7.1' = @(
        'Na escolha da cor do programa, cada opção agora mostra uma bolinha com a própria cor.'
    )
    '1.7.0' = @(
        'Downloads ao mesmo tempo: a fila baixa até 3 itens de uma vez (escolha em Configurações).',
        'Canais seguidos: siga canais e playlists, e o programa baixa sozinho os vídeos novos.',
        'Histórico com busca, filtros e um player para ouvir e assistir sem sair do programa.',
        'Aviso quando você tenta baixar algo que já está na pasta, e pasta organizada em Vídeos e Músicas, por site.',
        'Ícone perto do relógio: ao fechar a janela, o programa continua lá e oferece baixar os links que você copiar.',
        'Opção de abrir junto com o Windows, escolha da cor do programa e backup do histórico e das configurações.'
    )
    '1.6.2' = @(
        'Configurações mais simples: as ferramentas se atualizam sozinhas e as chaves de legendas e de Onde assistir já vêm prontas, então esses campos saíram da tela.',
        'O nome Harry Downloads aparece inteiro no menu da esquerda.'
    )
    '1.6.1' = @(
        'No modo escuro, os ícones e os nomes dos formatos (Vídeo, MP3 e M4A) agora aparecem em branco.'
    )
    '1.6.0' = @(
        'Agora baixa também do TikTok, Facebook, SoundCloud, Twitch e Vimeo.',
        'As músicas (MP3 e M4A) vêm com capa quadrada, artista, título, álbum e número da faixa.',
        'O motor de download se atualiza sozinho toda semana, e quando um download falha o programa se atualiza e tenta de novo.',
        'Esta tela de Novidades: depois de cada atualização você vê o que mudou.'
    )
    '1.5.7' = @(
        'O endereço de atualização no GitHub já vem configurado e não aparece mais para edição.',
        'Histórico foi para cima de Tutoriais no menu.'
    )
}
$AppDir     = Join-Path $env:LOCALAPPDATA 'HarryDownloads'
$Tools      = Join-Path $AppDir 'ferramentas'
$ConfigPath = Join-Path $AppDir 'config.json'
$IconPath   = Join-Path $PSScriptRoot 'HarryDownloads-icone.ico'
if (-not (Test-Path -LiteralPath $IconPath)) { $IconPath = Join-Path $PSScriptRoot 'HarryDownloads.ico' }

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
    $tipos = [ordered]@{ flatrate = 'Assinatura'; free = 'Grátis'; ads = 'Grátis com anúncios'; rent = 'Aluguel'; buy = 'Compra' }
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

# ======================================================================
#  Interface
# ======================================================================
$script:errShown = $false
trap {
    $err = $_
    $msg = "Erro ao abrir o Harry Downloads:`r`n$($err.Exception.Message)`r`n`r`nLinha $($err.InvocationInfo.ScriptLineNumber): $("$($err.InvocationInfo.Line)".Trim())"
    try {
        New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
        [IO.File]::AppendAllText((Join-Path $AppDir 'erro-ao-abrir.txt'), ('[{0:dd/MM/yyyy HH:mm:ss}] versão {1}' -f (Get-Date), $AppVersion) + "`r`n" + $msg + "`r`n" + $err.ScriptStackTrace + "`r`n`r`n", [Text.Encoding]::UTF8)
    } catch {}
    if ($Diagnose) { Write-Host $msg -ForegroundColor Red }
    if (-not $script:errShown -and -not $SelfTest) {
        $script:errShown = $true
        try { Add-Type -AssemblyName PresentationFramework; [void][System.Windows.MessageBox]::Show($msg + "`r`n`r`n(Esse erro foi salvo em erro-ao-abrir.txt na pasta do programa.)", 'Harry Downloads') } catch {}
    }
    continue
}
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing

# Pedido do botão direito do mouse: fica guardado para a janela (esta ou a que já está aberta) atender
$InboxDir = Join-Path $AppDir 'entrada'
if ($Acao -and $Arquivo) {
    try {
        New-Item -ItemType Directory -Force -Path $InboxDir | Out-Null
        $nomeIn = '{0:yyyyMMddHHmmssfff}-{1}.txt' -f (Get-Date), [guid]::NewGuid().ToString('N').Substring(0, 6)
        [IO.File]::WriteAllLines((Join-Path $InboxDir $nomeIn), [string[]]@($Acao, $Arquivo), (New-Object Text.UTF8Encoding $false))
    } catch {}
}
# Só um Harry Downloads aberto por vez: se já houver um, ele aparece e este fecha
$script:instMutex = $null
if (-not $SelfTest -and -not $Diagnose -and -not $BuildTypes) {
    $script:instMutex = New-Object System.Threading.Mutex($false, 'HarryDownloads.Instancia')
    $got = $false
    try { $got = $script:instMutex.WaitOne(0) } catch { $got = $true }
    if (-not $got) {
        if (-not $Tray) { try { $ev = [System.Threading.EventWaitHandle]::OpenExisting('HarryDownloads.Mostrar'); [void]$ev.Set() } catch {} }
        # Pode ser a versão antiga fechando depois de uma atualização: espera um pouco
        try { $got = $script:instMutex.WaitOne(6000) } catch { $got = $true }
        if (-not $got) { exit }
    }
}
$script:showEvent = $null
try { $script:showEvent = New-Object System.Threading.EventWaitHandle($false, [System.Threading.EventResetMode]::AutoReset, 'HarryDownloads.Mostrar') } catch {}
# Tipos usados pela janela. Compilar leva alguns segundos, então o resultado fica
# guardado e só é refeito quando o código muda (abre mais rápido da segunda vez em diante).
$HarryTypesCode = @"
using System.ComponentModel;
public class HarryItem : INotifyPropertyChanged {
    string _title = "", _status = "Aguardando"; double _pct = 0;
    public string Url { get; set; }
    public string Mode { get; set; }
    public string Quality { get; set; }
    public string Bitrate { get; set; }
    public bool Playlist { get; set; }
    public bool Subs { get; set; }
    public string Items { get; set; }
    public string ClipStart { get; set; }
    public string ClipEnd { get; set; }
    public string Kind { get; set; }
    public string State { get; set; }
    public string Archive { get; set; }
    public string Folder { get; set; }
    public string Glyph { get; set; }
    string _thumb;
    public string Thumb { get { return _thumb; } set { _thumb = value; N("Thumb"); } }
    public string Title { get { return _title; } set { _title = value; N("Title"); } }
    public string Status { get { return _status; } set { _status = value; N("Status"); } }
    public double Percent { get { return _pct; } set { _pct = value; N("Percent"); } }
    public event PropertyChangedEventHandler PropertyChanged;
    void N(string p) { var h = PropertyChanged; if (h != null) h(this, new PropertyChangedEventArgs(p)); }
}
public class HarryPage : INotifyPropertyChanged {
    string _thumb; int _rot;
    public int N { get; set; }
    public string Label { get { return "Página " + N; } }
    public string Thumb { get { return _thumb; } set { _thumb = value; F("Thumb"); } }
    public int Rot { get { return _rot; } set { _rot = value; F("Rot"); } }
    public event PropertyChangedEventHandler PropertyChanged;
    void F(string p) { var h = PropertyChanged; if (h != null) h(this, new PropertyChangedEventArgs(p)); }
}
public class HarryPick : INotifyPropertyChanged {
    bool _on = true;
    public int Index { get; set; }
    public string Label { get; set; }
    public bool On { get { return _on; } set { _on = value; var h = PropertyChanged; if (h != null) h(this, new PropertyChangedEventArgs("On")); } }
    public event PropertyChangedEventHandler PropertyChanged;
}
namespace HarryNative {
    using System;
    using System.Runtime.InteropServices;
    public static class Win {
        [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
        [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int val, int size);
        [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint flags);
    }
}
"@
function Get-HarryTypesName {
    $hash = [BitConverter]::ToString((New-Object Security.Cryptography.SHA1Managed).ComputeHash([Text.Encoding]::UTF8.GetBytes($HarryTypesCode.Replace("`r`n", "`n")))).Replace('-', '').Substring(0, 12)
    return "HarryTypes-$hash.dll"
}
if ($BuildTypes) {
    # Usado pelo GitHub ao montar o pacote: deixa as partes internas prontas
    New-Item -ItemType Directory -Force -Path $BuildTypes | Out-Null
    $saida = Join-Path (Resolve-Path $BuildTypes) (Get-HarryTypesName)
    Add-Type -TypeDefinition $HarryTypesCode -OutputAssembly $saida -OutputType Library
    Write-Host "Criado: $saida"
    exit
}
function Import-HarryTypes {
    if ('HarryItem' -as [type]) { return }
    $nome = Get-HarryTypesName
    $dir = Join-Path $AppDir 'cache'
    $dll = Join-Path $dir $nome
    try {
        if (-not (Test-Path -LiteralPath $dll)) {
            # Veio pronto no pacote (ao lado do programa)?
            $pronto = Join-Path $PSScriptRoot $nome
            if (Test-Path -LiteralPath $pronto) {
                New-Item -ItemType Directory -Force -Path $dir | Out-Null
                Get-ChildItem -LiteralPath $dir -Filter 'HarryTypes-*.dll' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
                Copy-Item -LiteralPath $pronto -Destination $dll -Force
            }
        }
        if (Test-Path -LiteralPath $dll) { Add-Type -Path $dll; $script:typesFrom = 'pronto'; return }
        $script:typesFrom = 'compilado'
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        Get-ChildItem -LiteralPath $dir -Filter 'HarryTypes-*.dll' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
        Add-Type -TypeDefinition $HarryTypesCode -OutputAssembly $dll -OutputType Library
        Add-Type -Path $dll
    } catch {
        if (-not ('HarryItem' -as [type])) { Add-Type -TypeDefinition $HarryTypesCode }
    }
}
$script:typesFrom = 'já carregado'
try { Import-HarryTypes } catch {}
$script:tTypes = $script:t0.ElapsedMilliseconds
# Esconde a janela preta do PowerShell e faz a barra de tarefas usar o ícone do
# Harry Downloads (em vez do ícone do PowerShell) enquanto o programa estiver aberto
try {
    if (-not $Diagnose) { [void][HarryNative.Win]::ShowWindow([HarryNative.Win]::GetConsoleWindow(), 0) }
    [void][HarryNative.Win]::SetCurrentProcessExplicitAppUserModelID('HarryDownloads.App')
} catch {}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Harry Downloads" Width="1040" Height="720" MinWidth="900" MinHeight="620"
        WindowStartupLocation="CenterScreen" Background="{DynamicResource BgBrush}" AllowDrop="True"
        FontFamily="Segoe UI" FontSize="14" Foreground="{DynamicResource InkBrush}">
  <Window.Resources>
    <SolidColorBrush x:Key="BgBrush" Color="#F4F5FA"/>
    <SolidColorBrush x:Key="CardBrush" Color="#FFFFFF"/>
    <SolidColorBrush x:Key="InkBrush" Color="#1B1730"/>
    <SolidColorBrush x:Key="SubBrush" Color="#6B6880"/>
    <SolidColorBrush x:Key="LineBrush" Color="#E8E7F0"/>
    <SolidColorBrush x:Key="InBrBrush" Color="#D9D7E6"/>
    <SolidColorBrush x:Key="OptBrBrush" Color="#E3E1EE"/>
    <SolidColorBrush x:Key="SecBgBrush" Color="#ECE9FE"/>
    <SolidColorBrush x:Key="SecFgBrush" Color="#4B33C9"/>
    <SolidColorBrush x:Key="SelBrush" Color="#F3F0FF"/>
    <SolidColorBrush x:Key="TrackBrush" Color="#ECEAF5"/>
    <SolidColorBrush x:Key="AccBrush" Color="#6C4DF6"/>
    <SolidColorBrush x:Key="AccHoverBrush" Color="#B9A9FB"/>
    <SolidColorBrush x:Key="AccTextBrush" Color="#A08BFF"/>
    <Style TargetType="GridViewColumnHeader">
      <Setter Property="Background" Value="{DynamicResource CardBrush}"/>
      <Setter Property="Foreground" Value="{DynamicResource SubBrush}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource LineBrush}"/>
      <Setter Property="HorizontalContentAlignment" Value="Left"/>
      <Setter Property="Padding" Value="6,4"/>
    </Style>
    <Style TargetType="ListView">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
    </Style>
    <Style TargetType="ListBox">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
    </Style>
    <SolidColorBrush x:Key="ScrollBrush" Color="#C9C6D6"/>
    <SolidColorBrush x:Key="ScrollHoverBrush" Color="#A9A5BC"/>
    <!-- Barras de rolagem finas e arredondadas, na cor do tema -->
    <Style x:Key="ScrollThumb" TargetType="Thumb">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Thumb">
            <Border x:Name="t" CornerRadius="4" Background="{DynamicResource ScrollBrush}"/>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="t" Property="Background" Value="{DynamicResource ScrollHoverBrush}"/></Trigger>
              <Trigger Property="IsDragging" Value="True"><Setter TargetName="t" Property="Background" Value="{DynamicResource ScrollHoverBrush}"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="ScrollPage" TargetType="RepeatButton">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Width" Value="10"/>
      <Setter Property="MinWidth" Value="10"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent">
              <Track x:Name="PART_Track" IsDirectionReversed="True" Margin="2,3">
                <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource ScrollPage}" Command="ScrollBar.PageUpCommand"/></Track.DecreaseRepeatButton>
                <Track.Thumb><Thumb Style="{StaticResource ScrollThumb}"/></Track.Thumb>
                <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource ScrollPage}" Command="ScrollBar.PageDownCommand"/></Track.IncreaseRepeatButton>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Horizontal">
          <Setter Property="Width" Value="Auto"/>
          <Setter Property="MinWidth" Value="0"/>
          <Setter Property="Height" Value="10"/>
          <Setter Property="MinHeight" Value="10"/>
          <Setter Property="Template">
            <Setter.Value>
              <ControlTemplate TargetType="ScrollBar">
                <Grid Background="Transparent">
                  <Track x:Name="PART_Track" IsDirectionReversed="False" Margin="3,2">
                    <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource ScrollPage}" Command="ScrollBar.PageLeftCommand"/></Track.DecreaseRepeatButton>
                    <Track.Thumb><Thumb Style="{StaticResource ScrollThumb}"/></Track.Thumb>
                    <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource ScrollPage}" Command="ScrollBar.PageRightCommand"/></Track.IncreaseRepeatButton>
                  </Track>
                </Grid>
              </ControlTemplate>
            </Setter.Value>
          </Setter>
        </Trigger>
      </Style.Triggers>
    </Style>
    <!-- Caixinhas de marcar viram chaves liga/desliga -->
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Background="Transparent">
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
              <Border x:Name="track" Width="36" Height="20" CornerRadius="10" Background="{DynamicResource TrackBrush}" BorderBrush="{DynamicResource InBrBrush}" BorderThickness="1" VerticalAlignment="Center">
                <Ellipse x:Name="knob" Width="14" Height="14" Fill="{DynamicResource SubBrush}" HorizontalAlignment="Left" Margin="2,0,0,0"/>
              </Border>
              <ContentPresenter x:Name="cp" Grid.Column="1" Margin="10,0,0,0" VerticalAlignment="Center" RecognizesAccessKey="True"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="track" Property="BorderBrush" Value="{DynamicResource AccHoverBrush}"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="track" Property="Background" Value="{DynamicResource AccBrush}"/>
                <Setter TargetName="track" Property="BorderBrush" Value="{DynamicResource AccBrush}"/>
                <Setter TargetName="knob" Property="Fill" Value="White"/>
                <Setter TargetName="knob" Property="HorizontalAlignment" Value="Right"/>
                <Setter TargetName="knob" Property="Margin" Value="0,0,2,0"/>
              </Trigger>
              <Trigger Property="Content" Value="{x:Null}"><Setter TargetName="cp" Property="Margin" Value="0"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.5"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="Expander">
      <Setter Property="Foreground" Value="{DynamicResource SubBrush}"/>
    </Style>
    <Style x:Key="SmallInput" TargetType="TextBox">
      <Setter Property="Background" Value="{DynamicResource CardBrush}"/>
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
      <Setter Property="CaretBrush" Value="{DynamicResource InkBrush}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource InBrBrush}"/>
      <Setter Property="Padding" Value="6,4"/>
    </Style>
    <!-- Caixas de escolha no visual do programa (claro e escuro) -->
    <Style TargetType="ComboBox">
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
      <Setter Property="Background" Value="{DynamicResource CardBrush}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource InBrBrush}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Padding" Value="10,7"/>
      <Setter Property="MinHeight" Value="34"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="ScrollViewer.HorizontalScrollBarVisibility" Value="Disabled"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBox">
            <Grid>
              <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border x:Name="bd" Background="{Binding Background, RelativeSource={RelativeSource AncestorType=ComboBox}}" BorderBrush="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=ComboBox}}" BorderThickness="1" CornerRadius="8">
                      <Path HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,12,0" Data="M0,0 L4.5,4.5 L9,0" Stroke="{DynamicResource SubBrush}" StrokeThickness="1.6"/>
                    </Border>
                    <ControlTemplate.Triggers>
                      <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource AccHoverBrush}"/></Trigger>
                      <Trigger Property="IsChecked" Value="True"><Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource AccBrush}"/></Trigger>
                    </ControlTemplate.Triggers>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <Grid IsHitTestVisible="False" Margin="{TemplateBinding Padding}" VerticalAlignment="Center">
                <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
                <TextBlock Text="{Binding SelectedItem.Tag, RelativeSource={RelativeSource TemplatedParent}, TargetNullValue='', FallbackValue=''}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" Foreground="{DynamicResource SecFgBrush}" VerticalAlignment="Center" Margin="0,0,8,0"><TextBlock.Style><Style TargetType="TextBlock"><Style.Triggers><Trigger Property="Text" Value=""><Setter Property="Visibility" Value="Collapsed"/></Trigger></Style.Triggers></Style></TextBlock.Style></TextBlock>
                <ContentPresenter IsHitTestVisible="False" Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" ContentTemplateSelector="{TemplateBinding ItemTemplateSelector}" VerticalAlignment="Center" HorizontalAlignment="Left" Grid.Column="1" TextElement.Foreground="{TemplateBinding Foreground}" ClipToBounds="True" RecognizesAccessKey="False">
                  <ContentPresenter.Resources><Style TargetType="TextBlock"><Setter Property="TextTrimming" Value="CharacterEllipsis"/><Setter Property="Margin" Value="0,0,22,0"/></Style></ContentPresenter.Resources>
                </ContentPresenter>
              </Grid>
              <Popup x:Name="PART_Popup" Placement="Bottom" IsOpen="{TemplateBinding IsDropDownOpen}" AllowsTransparency="True" Focusable="False" PopupAnimation="Slide">
                <Border Background="{DynamicResource CardBrush}" BorderBrush="{DynamicResource InBrBrush}" BorderThickness="1" CornerRadius="8" Margin="0,3,0,0" Padding="4" MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}" MaxHeight="{TemplateBinding MaxDropDownHeight}">
                  <ScrollViewer SnapsToDevicePixels="True"><ItemsPresenter KeyboardNavigation.DirectionalNavigation="Contained"/></ScrollViewer>
                </Border>
              </Popup>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.55"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
      <Setter Property="Padding" Value="10,7"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBoxItem">
            <Border x:Name="bd" Background="Transparent" CornerRadius="6" Padding="{TemplateBinding Padding}">
              <StackPanel Orientation="Horizontal">
                <TextBlock x:Name="ico" Text="{TemplateBinding Tag}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Width="18" Margin="0,0,8,0" VerticalAlignment="Center" Foreground="{DynamicResource SecFgBrush}"/>
                <ContentPresenter VerticalAlignment="Center"/>
              </StackPanel>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="Tag" Value="{x:Null}"><Setter TargetName="ico" Property="Visibility" Value="Collapsed"/></Trigger>
              <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="bd" Property="Background" Value="{DynamicResource SelBrush}"/></Trigger>
              <Trigger Property="IsSelected" Value="True"><Setter Property="FontWeight" Value="SemiBold"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <!-- Linhas das listas: seleção no visual do programa (claro e escuro) -->
    <Style TargetType="ListViewItem">
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
      <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListViewItem">
            <Border x:Name="bd" Background="Transparent" CornerRadius="6" Padding="0,4" SnapsToDevicePixels="True">
              <Grid>
                <GridViewRowPresenter x:Name="gv" Content="{TemplateBinding Content}" Columns="{TemplateBinding GridView.ColumnCollection}" VerticalAlignment="Center"/>
                <ContentPresenter x:Name="cp" Visibility="Collapsed" HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="GridView.ColumnCollection" Value="{x:Null}">
                <Setter TargetName="gv" Property="Visibility" Value="Collapsed"/>
                <Setter TargetName="cp" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="{DynamicResource SelBrush}"/></Trigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="bd" Property="Background" Value="{DynamicResource SecBgBrush}"/>
                <Setter Property="Foreground" Value="{DynamicResource SecFgBrush}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ListBoxItem">
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
      <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
      <Setter Property="Padding" Value="6,4"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListBoxItem">
            <Border x:Name="bd" Background="Transparent" CornerRadius="6" Padding="{TemplateBinding Padding}" SnapsToDevicePixels="True">
              <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="{DynamicResource SelBrush}"/></Trigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="bd" Property="Background" Value="{DynamicResource SecBgBrush}"/>
                <Setter Property="Foreground" Value="{DynamicResource SecFgBrush}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="PrimaryBtn" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Background" Value="{DynamicResource AccBrush}"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="22,10"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="10" Padding="{TemplateBinding Padding}">
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" VerticalAlignment="Center">
                <TextBlock x:Name="ico" Text="{TemplateBinding Tag}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" FontSize="{TemplateBinding FontSize}" Margin="0,0,8,0" VerticalAlignment="Center"/>
                <ContentPresenter VerticalAlignment="Center"/>
              </StackPanel>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="Tag" Value="{x:Null}"><Setter TargetName="ico" Property="Visibility" Value="Collapsed"/></Trigger>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.88"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.72"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="SecondaryBtn" TargetType="Button" BasedOn="{StaticResource PrimaryBtn}">
      <Setter Property="Background" Value="{DynamicResource SecBgBrush}"/>
      <Setter Property="Foreground" Value="{DynamicResource SecFgBrush}"/>
      <Setter Property="Padding" Value="14,8"/>
    </Style>
    <Style x:Key="TabChip" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
      <Setter Property="Margin" Value="0,0,8,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="{DynamicResource CardBrush}" BorderBrush="{DynamicResource OptBrBrush}" BorderThickness="1" CornerRadius="10" Padding="14,9">
              <StackPanel Orientation="Horizontal">
                <TextBlock x:Name="ico" Text="{TemplateBinding Tag}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="16" Margin="0,0,8,0" VerticalAlignment="Center" Foreground="{DynamicResource SecFgBrush}"/>
                <ContentPresenter VerticalAlignment="Center"/>
              </StackPanel>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource AccHoverBrush}"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="{DynamicResource AccBrush}"/>
                <Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource AccBrush}"/>
                <Setter TargetName="ico" Property="Foreground" Value="White"/>
                <Setter Property="Foreground" Value="White"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="NavBtn" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#C9C4E3"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="12,3"/>
      <Setter Property="GroupName" Value="nav"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Grid>
              <Border x:Name="b" Background="Transparent" CornerRadius="10" Padding="14,9">
                <StackPanel Orientation="Horizontal">
                  <TextBlock x:Name="ico" Text="{TemplateBinding Tag}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="16" Width="20" Margin="0,0,12,0" VerticalAlignment="Center" TextAlignment="Center" Foreground="#8E88AD"/>
                  <ContentPresenter VerticalAlignment="Center"/>
                </StackPanel>
              </Border>
              <Border x:Name="bar" Width="4" Height="20" CornerRadius="2" HorizontalAlignment="Left" Margin="-12,0,0,0" Background="{DynamicResource AccBrush}" Visibility="Hidden"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#241F3A"/>
                <Setter TargetName="ico" Property="Foreground" Value="#C9C4E3"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="#2E2750"/>
                <Setter TargetName="bar" Property="Visibility" Value="Visible"/>
                <Setter TargetName="ico" Property="Foreground" Value="{DynamicResource AccTextBrush}"/>
                <Setter Property="Foreground" Value="White"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="CardOption" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
      <Setter Property="GroupName" Value="fmt"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="{DynamicResource CardBrush}" BorderBrush="{DynamicResource OptBrBrush}" BorderThickness="2" CornerRadius="12" Padding="14,12">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource AccHoverBrush}"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource AccBrush}"/>
                <Setter TargetName="b" Property="Background" Value="{DynamicResource SelBrush}"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.35"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Input" TargetType="TextBox">
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="Padding" Value="12,10"/>
      <Setter Property="Foreground" Value="{DynamicResource InkBrush}"/>
      <Setter Property="CaretBrush" Value="{DynamicResource InkBrush}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="b" Background="{DynamicResource CardBrush}" BorderBrush="{DynamicResource InBrBrush}" BorderThickness="1.5" CornerRadius="10">
              <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource AccBrush}"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="{DynamicResource CardBrush}"/>
      <Setter Property="CornerRadius" Value="16"/>
      <Setter Property="Padding" Value="20"/>
      <Setter Property="BorderBrush" Value="{DynamicResource LineBrush}"/>
      <Setter Property="BorderThickness" Value="1"/>
    </Style>
    <Style x:Key="H1" TargetType="TextBlock">
      <Setter Property="FontSize" Value="26"/>
      <Setter Property="FontWeight" Value="Bold"/>
    </Style>
    <Style x:Key="Sub" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{DynamicResource SubBrush}"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
    </Style>
    <Style x:Key="Label" TargetType="TextBlock">
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Margin" Value="0,0,0,6"/>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.ColumnDefinitions>
      <ColumnDefinition Width="244"/>
      <ColumnDefinition/>
    </Grid.ColumnDefinitions>

    <!-- Menu lateral -->
    <Border Background="#1B1730">
      <DockPanel>
        <Grid DockPanel.Dock="Top" Margin="22,24,18,16">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="Auto"/>
            <ColumnDefinition/>
          </Grid.ColumnDefinitions>
          <Border Width="38" Height="38" CornerRadius="11" Background="{DynamicResource AccBrush}" VerticalAlignment="Center">
            <TextBlock Text="&#xE896;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="19" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <StackPanel Grid.Column="1" Margin="11,0,0,0" VerticalAlignment="Center">
            <Viewbox Stretch="Uniform" StretchDirection="DownOnly" HorizontalAlignment="Left">
              <TextBlock FontSize="19" FontWeight="Bold" Foreground="White" TextWrapping="NoWrap"><Run Text="Harry"/><Run Text="&#160;Downloads" Foreground="{DynamicResource AccTextBrush}"/></TextBlock>
            </Viewbox>
            <TextBlock Text="Vídeos, músicas e filmes livres" Foreground="#8E88AD" FontSize="11" Margin="0,1,0,0" TextTrimming="CharacterEllipsis"/>
          </StackPanel>
        </Grid>
        <Button x:Name="PaletteBtn" DockPanel.Dock="Top" Margin="16,0,16,10" Cursor="Hand" Focusable="False" ToolTip="Procure qualquer ferramenta pelo nome (Ctrl+K)">
          <Button.Template>
            <ControlTemplate TargetType="Button">
              <Border x:Name="b" Background="#241F3A" CornerRadius="10" Padding="12,8">
                <Grid>
                  <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                  <TextBlock Text="&#xE721;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="13" Foreground="#8E88AD" VerticalAlignment="Center"/>
                  <TextBlock Grid.Column="1" Text="Buscar ferramenta..." Foreground="#8E88AD" FontSize="13" Margin="10,0,0,0" VerticalAlignment="Center"/>
                  <Border Grid.Column="2" Background="#2E2750" CornerRadius="5" Padding="6,1" VerticalAlignment="Center"><TextBlock Text="Ctrl+K" Foreground="#A9A4C0" FontSize="11"/></Border>
                </Grid>
              </Border>
              <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#2E2750"/></Trigger></ControlTemplate.Triggers>
            </ControlTemplate>
          </Button.Template>
        </Button>
        <Border DockPanel.Dock="Bottom" Margin="16,8,16,18" Padding="12,9" CornerRadius="10" Background="#241F3A">
          <TextBlock x:Name="ToolsStatus" Foreground="#A9A4C0" FontSize="12" TextWrapping="Wrap" Text="● Preparando ferramentas..."/>
        </Border>
        <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
        <StackPanel>
          <RadioButton x:Name="NavDownload" Style="{StaticResource NavBtn}" IsChecked="True" Tag="&#xE896;" Content="Baixar vídeos e músicas"/>
          <RadioButton x:Name="NavMovies" Style="{StaticResource NavBtn}" Tag="&#xE8B2;" Content="Filmes e séries livres"/>
          <RadioButton x:Name="NavBooks" Style="{StaticResource NavBtn}" Tag="&#xE8F1;" Content="Livros grátis"/>
          <RadioButton x:Name="NavChannels" Style="{StaticResource NavBtn}" Tag="&#xE93E;" Content="Canais seguidos"/>
          <RadioButton x:Name="NavSend" Style="{StaticResource NavBtn}" Tag="&#xE898;" Content="Enviar arquivos"/>
          <RadioButton x:Name="NavPdf" Style="{StaticResource NavBtn}" Tag="&#xEA90;" Content="Ferramentas de PDF"/>
          <RadioButton x:Name="NavConv" Style="{StaticResource NavBtn}" Tag="&#xE895;" Content="Converter vídeo e áudio"/>
          <RadioButton x:Name="NavWatch" Style="{StaticResource NavBtn}" Tag="&#xE7F4;" Content="Onde assistir"/>
          <RadioButton x:Name="NavHistory" Style="{StaticResource NavBtn}" Tag="&#xE81C;" Content="Histórico"/>
          <RadioButton x:Name="NavTutorials" Style="{StaticResource NavBtn}" Tag="&#xE768;" Content="Tutoriais"/>
          <RadioButton x:Name="NavSettings" Style="{StaticResource NavBtn}" Tag="&#xE713;" Content="Configurações"/>
          <RadioButton x:Name="NavOwner" Style="{StaticResource NavBtn}" Tag="&#xE9D2;" Content="Painel do dono" Visibility="Collapsed"/>
        </StackPanel>
        </ScrollViewer>
      </DockPanel>
    </Border>

    <Grid Grid.Column="1">
      <Grid.RowDefinitions>
        <RowDefinition/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>

      <!-- ===================== Painel: Baixar ===================== -->
      <ScrollViewer x:Name="PanelDownload" VerticalScrollBarVisibility="Auto" Padding="30,26,30,16">
        <StackPanel>
          <TextBlock Text="Baixar vídeos e músicas" Style="{StaticResource H1}"/>
          <TextBlock Text="Cole um link do YouTube, Instagram, TikTok, Twitter/X, Facebook, SoundCloud, Twitch, Vimeo ou Spotify, ou uma lista de músicas copiada do app do Spotify." Style="{StaticResource Sub}" Margin="0,4,0,18"/>

          <Border Style="{StaticResource Card}">
            <StackPanel>
              <TextBlock Text="Link" Style="{StaticResource Label}"/>
              <Grid>
                <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBox x:Name="UrlBox" Style="{StaticResource Input}"/>
                <Button x:Name="PasteBtn" Grid.Column="1" Style="{StaticResource SecondaryBtn}" Tag="&#xE77F;" Content="Colar" Margin="10,0,0,0"/>
              </Grid>
              <TextBlock x:Name="SiteBadge" Margin="2,8,0,0" Foreground="{DynamicResource AccBrush}" FontWeight="SemiBold" TextWrapping="Wrap"/>
              <Border x:Name="PreviewCard" Visibility="Collapsed" Margin="0,12,0,0" Padding="10" CornerRadius="10" Background="{DynamicResource SelBrush}">
                <Grid>
                  <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
                  <Border CornerRadius="6" ClipToBounds="True" Width="160" Height="90" Background="#22000000" VerticalAlignment="Top">
                    <Image x:Name="PvThumb" Stretch="UniformToFill"/>
                  </Border>
                  <StackPanel Grid.Column="1" Margin="14,0,0,0">
                    <TextBlock x:Name="PvTitle" FontWeight="SemiBold" FontSize="15" TextWrapping="Wrap" MaxHeight="44" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="PvInfo" Foreground="{DynamicResource SubBrush}" FontSize="12" Margin="0,4,0,0" TextWrapping="Wrap"/>
                    <TextBlock x:Name="PvSize" Foreground="{DynamicResource SubBrush}" FontSize="12" Margin="0,2,0,0"/>
                    <StackPanel Orientation="Horizontal" Margin="0,8,0,0">
                      <Button x:Name="PvPickBtn" Style="{StaticResource SecondaryBtn}" Content="Escolher vídeos..." Visibility="Collapsed"/>
                      <TextBlock x:Name="PvPickInfo" VerticalAlignment="Center" Margin="10,0,0,0" Foreground="{DynamicResource AccBrush}" FontWeight="SemiBold"/>
                    </StackPanel>
                  </StackPanel>
                </Grid>
              </Border>

              <TextBlock Text="Formato" Style="{StaticResource Label}" Margin="0,18,0,6"/>
              <WrapPanel Margin="0,0,0,10">
                  <TextBlock Text="Um clique:" Foreground="{DynamicResource SubBrush}" FontSize="12" VerticalAlignment="Center" Margin="0,0,8,0"/>
                  <Button x:Name="ProfCarBtn" Style="{StaticResource SecondaryBtn}" Padding="10,4" FontSize="12" Margin="0,0,6,0" Tag="&#xE804;" Content="Música para o carro" ToolTip="MP3 em qualidade máxima (320 kbps)"/>
                  <Button x:Name="ProfPodBtn" Style="{StaticResource SecondaryBtn}" Padding="10,4" FontSize="12" Margin="0,0,6,0" Tag="&#xE720;" Content="Podcast leve" ToolTip="MP3 pequeno (128 kbps), bom para falas"/>
                  <Button x:Name="ProfWhatsBtn" Style="{StaticResource SecondaryBtn}" Padding="10,4" FontSize="12" Margin="0,0,6,0" Tag="&#xE8BD;" Content="Vídeo para WhatsApp" ToolTip="Vídeo MP4 em 480p, leve para mandar no WhatsApp"/>
                  <Button x:Name="ProfBestBtn" Style="{StaticResource SecondaryBtn}" Padding="10,4" FontSize="12" Tag="&#xE734;" Content="Melhor qualidade" ToolTip="Vídeo na melhor qualidade disponível"/>
              </WrapPanel>
              <UniformGrid Columns="3">
                <RadioButton x:Name="OptVideo" Style="{StaticResource CardOption}" IsChecked="True" Margin="0,0,8,0">
                  <StackPanel>
                    <Border Width="40" Height="40" CornerRadius="10" HorizontalAlignment="Left" Background="{DynamicResource SecBgBrush}">
                      <TextBlock Text="&#xE714;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="20" Foreground="{DynamicResource SecFgBrush}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <TextBlock Text="Vídeo" FontWeight="SemiBold" Margin="0,10,0,0"/>
                    <TextBlock Text="MP4 com som" Foreground="{DynamicResource SubBrush}" FontSize="12"/>
                  </StackPanel>
                </RadioButton>
                <RadioButton x:Name="OptMp3" Style="{StaticResource CardOption}" Margin="4,0,4,0">
                  <StackPanel>
                    <Border Width="40" Height="40" CornerRadius="10" HorizontalAlignment="Left" Background="{DynamicResource SecBgBrush}">
                      <TextBlock Text="&#xEC4F;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="20" Foreground="{DynamicResource SecFgBrush}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <TextBlock Text="Só o áudio (MP3)" FontWeight="SemiBold" Margin="0,10,0,0"/>
                    <TextBlock Text="Toca em qualquer aparelho" Foreground="{DynamicResource SubBrush}" FontSize="12"/>
                  </StackPanel>
                </RadioButton>
                <RadioButton x:Name="OptM4a" Style="{StaticResource CardOption}" Margin="8,0,0,0">
                  <StackPanel>
                    <Border Width="40" Height="40" CornerRadius="10" HorizontalAlignment="Left" Background="{DynamicResource SecBgBrush}">
                      <TextBlock Text="&#xE7F6;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="20" Foreground="{DynamicResource SecFgBrush}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <TextBlock Text="Só o áudio (M4A)" FontWeight="SemiBold" Margin="0,10,0,0"/>
                    <TextBlock Text="Mais rápido, sem conversão" Foreground="{DynamicResource SubBrush}" FontSize="12"/>
                  </StackPanel>
                </RadioButton>
              </UniformGrid>

              <WrapPanel Margin="0,16,0,0">
                <StackPanel x:Name="QualityPanel" Margin="0,0,24,0">
                  <TextBlock Text="Qualidade do vídeo" Style="{StaticResource Label}"/>
                  <ComboBox x:Name="QualityBox" Width="200" SelectedIndex="0" Padding="8,6">
                    <ComboBoxItem Content="Melhor disponível"/>
                    <ComboBoxItem Content="1080p (Full HD)"/>
                    <ComboBoxItem Content="720p (HD)"/>
                    <ComboBoxItem Content="480p"/>
                    <ComboBoxItem Content="360p (arquivo menor)"/>
                  </ComboBox>
                </StackPanel>
                <StackPanel x:Name="BitratePanel" Margin="0,0,24,0" Visibility="Collapsed">
                  <TextBlock Text="Qualidade do MP3" Style="{StaticResource Label}"/>
                  <ComboBox x:Name="BitrateBox" Width="220" SelectedIndex="1" Padding="8,6">
                    <ComboBoxItem Content="320 kbps (máxima)"/>
                    <ComboBoxItem Content="192 kbps (recomendado)"/>
                    <ComboBoxItem Content="128 kbps (arquivo menor)"/>
                  </ComboBox>
                </StackPanel>
                <StackPanel VerticalAlignment="Bottom" Margin="0,0,0,4">
                  <CheckBox x:Name="SubsChk" Content="Baixar legenda em português (quando houver)" Margin="0,0,0,6"/>
                  <CheckBox x:Name="PlaylistChk" Content="Baixar a playlist inteira" Visibility="Collapsed"/>
                </StackPanel>
              </WrapPanel>
              <StackPanel x:Name="ClipPanel" Margin="0,12,0,0">
                <CheckBox x:Name="ClipChk" Content="Baixar só um trecho"/>
                <StackPanel x:Name="ClipFields" Orientation="Horizontal" Margin="24,8,0,0" Visibility="Collapsed">
                  <TextBlock Text="De" VerticalAlignment="Center"/>
                  <TextBox x:Name="ClipStart" Style="{StaticResource SmallInput}" Width="80" Margin="8,0" Text="0:00"/>
                  <TextBlock Text="até" VerticalAlignment="Center"/>
                  <TextBox x:Name="ClipEnd" Style="{StaticResource SmallInput}" Width="80" Margin="8,0"/>
                  <TextBlock Text="(minutos:segundos, ex.: 1:20 até 3:45 — deixe o fim vazio para ir até o final)" Foreground="{DynamicResource SubBrush}" FontSize="12" VerticalAlignment="Center" Margin="6,0,0,0"/>
                </StackPanel>
              </StackPanel>
            </StackPanel>
          </Border>

          <Border Style="{StaticResource Card}" Margin="0,14,0,0" Padding="20,14">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <StackPanel VerticalAlignment="Center">
                <TextBlock FontWeight="SemiBold"><Run Text="&#xE8B7;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Salvar em"/></TextBlock>
                <TextBlock x:Name="FolderText" Foreground="{DynamicResource SubBrush}" TextTrimming="CharacterEllipsis" Margin="0,2,0,0"/>
              </StackPanel>
              <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                <Button x:Name="ChangeFolderBtn" Style="{StaticResource SecondaryBtn}" Content="Alterar"/>
                <Button x:Name="OpenFolderBtn" Style="{StaticResource SecondaryBtn}" Content="Abrir pasta" Margin="8,0,0,0"/>
              </StackPanel>
            </Grid>
          </Border>

          <Button x:Name="DownloadBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE896;" Content="Baixar agora" FontSize="16" Padding="40,14" HorizontalAlignment="Left" Margin="0,18,0,0"/>
          <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
            <CheckBox x:Name="SchedChk" Content="Agendar: começar a fila às" VerticalAlignment="Center"/>
            <TextBox x:Name="SchedTime" Style="{StaticResource SmallInput}" Width="64" Margin="10,0,0,0" Text="02:00" HorizontalContentAlignment="Center" VerticalAlignment="Center"/>
          </StackPanel>
          <TextBlock x:Name="SchedInfo" Style="{StaticResource Sub}" Margin="46,6,0,0" TextWrapping="Wrap"/>

          <Border x:Name="QueueCard" Style="{StaticResource Card}" Margin="0,14,0,0" Padding="14" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}" Margin="6,0,0,8"><Run Text="&#xE8FD;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Fila de downloads"/></TextBlock>
              <ListView x:Name="QueueList" BorderThickness="0" FontSize="13" MaxHeight="340" Background="Transparent" HorizontalContentAlignment="Stretch" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
                <ListView.ItemTemplate>
                  <DataTemplate>
                    <Grid Margin="0,4">
                      <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                      <Border Width="96" Height="54" CornerRadius="8" Background="{DynamicResource SecBgBrush}" ClipToBounds="True">
                        <Grid>
                          <TextBlock Text="{Binding Glyph}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="22" Foreground="{DynamicResource SecFgBrush}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                          <Image Source="{Binding Thumb}" Stretch="UniformToFill"/>
                        </Grid>
                      </Border>
                      <StackPanel Grid.Column="1" Margin="12,0,12,0" VerticalAlignment="Center">
                        <TextBlock Text="{Binding Title}" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
                        <TextBlock FontSize="12" Foreground="{DynamicResource SubBrush}" TextTrimming="CharacterEllipsis" Margin="0,2,0,0"><Run Text="{Binding Kind, Mode=OneWay}"/><Run Text="   •   "/><Run Text="{Binding Status, Mode=OneWay}"/></TextBlock>
                        <ProgressBar Value="{Binding Percent, Mode=OneWay}" Height="5" Margin="0,7,0,0" Minimum="0" Maximum="100" Foreground="{DynamicResource AccBrush}" Background="{DynamicResource TrackBrush}" BorderThickness="0"/>
                      </StackPanel>
                      <Button Grid.Column="2" Style="{StaticResource SecondaryBtn}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" FontSize="12" Content="&#xE711;" Padding="10,9" VerticalAlignment="Center" ToolTip="Tirar da fila (ou cancelar, se estiver baixando)"/>
                    </Grid>
                  </DataTemplate>
                </ListView.ItemTemplate>
              </ListView>
              <StackPanel Orientation="Horizontal" Margin="6,10,0,0">
                <Button x:Name="QRemoveBtn" Style="{StaticResource SecondaryBtn}" Content="Remover selecionado"/>
                <Button x:Name="QClearBtn" Style="{StaticResource SecondaryBtn}" Content="Limpar concluídos" Margin="8,0,0,0"/>
                <Button x:Name="QOpenBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE838;" Content="Abrir pasta" Margin="8,0,0,0"/>
              </StackPanel>
            </StackPanel>
          </Border>

          <Expander Header="Detalhes técnicos" Margin="0,18,0,0" Foreground="{DynamicResource SubBrush}">
            <StackPanel>
            <StackPanel Orientation="Horizontal" Margin="0,8,0,0">
              <Button x:Name="ReportBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE9D9;" Content="Gerar relatório de erro (para enviar ao suporte)"/>
              <Button x:Name="GhReportBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xEBE8;" Content="Relatar erro no GitHub" Margin="8,0,0,0"/>
            </StackPanel>
            <TextBox x:Name="LogBox" Height="170" Margin="0,8,0,0" IsReadOnly="True" FontFamily="Consolas" FontSize="12"
                     TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" Background="{DynamicResource CardBrush}" Foreground="{DynamicResource InkBrush}" BorderBrush="{DynamicResource LineBrush}" Padding="8"/>
            </StackPanel>
          </Expander>
        </StackPanel>
      </ScrollViewer>

      <!-- ===================== Painel: Histórico ===================== -->
      <Grid x:Name="PanelHistory" Visibility="Collapsed" Margin="30,26,30,16">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition/>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <StackPanel>
          <TextBlock Text="Histórico" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,12" Text="Tudo o que você já baixou. Dê dois cliques para abrir o arquivo, ou use Tocar aqui."/>
          <Grid Margin="0,0,0,12">
            <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <Grid>
              <TextBox x:Name="HistSearch" Style="{StaticResource Input}"/>
              <TextBlock x:Name="HistSearchHint" Foreground="{DynamicResource SubBrush}" Margin="14,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"><Run Text="&#xE721;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets"/><Run Text="  Procurar pelo nome..."/></TextBlock>
            </Grid>
            <ComboBox x:Name="HistFilter" Grid.Column="1" Width="190" Margin="10,0,0,0" Padding="8,8" VerticalContentAlignment="Center">
              <ComboBoxItem Content="Tudo" IsSelected="True"/>
              <ComboBoxItem Tag="&#xE714;" Content="Vídeos"/>
              <ComboBoxItem Tag="&#xEC4F;" Content="Músicas"/>
              <ComboBoxItem Tag="&#xE8B2;" Content="Filmes e legendas"/>
              <ComboBoxItem Tag="&#xE8F1;" Content="Livros"/>
            </ComboBox>
          </Grid>
        </StackPanel>
        <Border Grid.Row="1" Style="{StaticResource Card}" Padding="6">
          <ListView x:Name="HistList" BorderThickness="0" FontSize="13">
            <ListView.View>
              <GridView>
                <GridViewColumn Header="Data" Width="125" DisplayMemberBinding="{Binding Data}"/>
                <GridViewColumn Header="Título" Width="420" DisplayMemberBinding="{Binding Titulo}"/>
                <GridViewColumn Header="Tipo" Width="170" DisplayMemberBinding="{Binding Tipo}"/>
              </GridView>
            </ListView.View>
          </ListView>
        </Border>
        <WrapPanel Grid.Row="2" Margin="0,12,0,0">
          <Button x:Name="HPlayBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE768;" Content="Tocar aqui" Margin="0,0,8,0"/>
          <Button x:Name="HOpenBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE8E5;" Content="Abrir arquivo" Margin="0,0,8,0"/>
          <Button x:Name="HCanvaBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE790;" Content="Usar no Canva" Margin="0,0,8,0"/>
          <Button x:Name="HFolderBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE838;" Content="Mostrar na pasta" Margin="0,0,8,0"/>
          <Button x:Name="HAgainBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE896;" Content="Baixar de novo" Margin="0,0,8,0"/>
          <Button x:Name="HRemoveBtn" Style="{StaticResource SecondaryBtn}" Content="Remover do histórico" Margin="0,0,8,0"/>
          <Button x:Name="HClearBtn" Style="{StaticResource SecondaryBtn}" Content="Limpar histórico"/>
        </WrapPanel>
        <Border x:Name="HPlayerCard" Grid.Row="3" Style="{StaticResource Card}" Margin="0,12,0,0" Padding="14,12" Visibility="Collapsed">
          <StackPanel>
            <Border x:Name="HVideoBox" Background="#0F0D1A" CornerRadius="10" Height="230" Margin="0,0,0,10" Visibility="Collapsed">
              <MediaElement x:Name="HPlayer" LoadedBehavior="Manual" UnloadedBehavior="Stop" Stretch="Uniform"/>
            </Border>
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <Button x:Name="HPPauseBtn" Style="{StaticResource PrimaryBtn}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Content="&#xE769;" Padding="14,8" MinWidth="48"/>
              <StackPanel Grid.Column="1" Margin="12,0">
                <TextBlock x:Name="HPTitle" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
                <Slider x:Name="HPSlider" Minimum="0" Maximum="1" IsMoveToPointEnabled="True" Margin="0,4,0,0"/>
              </StackPanel>
              <TextBlock x:Name="HPTime" Grid.Column="2" VerticalAlignment="Center" Foreground="{DynamicResource SubBrush}" FontSize="12" Margin="0,0,12,0" Text="0:00 / 0:00"/>
              <Button x:Name="HPCloseBtn" Grid.Column="3" Style="{StaticResource SecondaryBtn}" Tag="&#xE711;" Content="Fechar"/>
            </Grid>
          </StackPanel>
        </Border>
      </Grid>

      <!-- ===================== Painel do dono ===================== -->
      <Grid x:Name="PanelOwner" Visibility="Collapsed" Margin="30,26,30,16">
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <StackPanel>
          <TextBlock Text="Painel do dono" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,14" TextWrapping="Wrap" Text="Quantas vezes o Harry Downloads foi baixado, com base nos números públicos do GitHub. O programa não envia dados de ninguém: cada computador baixa uma vez a atualização de cada versão, então o maior número de downloads de atualização numa mesma versão é uma boa estimativa de quantos dispositivos usam o programa."/>
        </StackPanel>
        <UniformGrid Grid.Row="1" Columns="3" Margin="0,0,0,14">
          <Border Style="{StaticResource Card}" Margin="0,0,10,0">
            <StackPanel>
              <TextBlock Text="Dispositivos em uso (estimativa)" Foreground="{DynamicResource SubBrush}" FontSize="12"/>
              <TextBlock x:Name="OwnDevices" Text="–" FontSize="30" FontWeight="Bold" Foreground="{DynamicResource AccBrush}"/>
              <TextBlock x:Name="OwnDevicesInfo" Foreground="{DynamicResource SubBrush}" FontSize="11" TextWrapping="Wrap"/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,0,10,0">
            <StackPanel>
              <TextBlock Text="Downloads do instalador (.exe)" Foreground="{DynamicResource SubBrush}" FontSize="12"/>
              <TextBlock x:Name="OwnInstalls" Text="–" FontSize="30" FontWeight="Bold"/>
              <TextBlock Text="Pessoas que receberam o instalador e abriram o link" Foreground="{DynamicResource SubBrush}" FontSize="11" TextWrapping="Wrap"/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}">
            <StackPanel>
              <TextBlock Text="Atualizações baixadas (.zip)" Foreground="{DynamicResource SubBrush}" FontSize="12"/>
              <TextBlock x:Name="OwnUpdates" Text="–" FontSize="30" FontWeight="Bold"/>
              <TextBlock Text="Soma de todas as versões" Foreground="{DynamicResource SubBrush}" FontSize="11" TextWrapping="Wrap"/>
            </StackPanel>
          </Border>
        </UniformGrid>
        <Border Grid.Row="2" Style="{StaticResource Card}" Padding="6">
          <ListView x:Name="OwnList" BorderThickness="0" FontSize="13">
            <ListView.View>
              <GridView>
                <GridViewColumn Header="Versão" Width="80" DisplayMemberBinding="{Binding Versao}"/>
                <GridViewColumn Header="Publicada em" Width="125" DisplayMemberBinding="{Binding Data}"/>
                <GridViewColumn Header="Atualizações" Width="95" DisplayMemberBinding="{Binding Zip}"/>
                <GridViewColumn Header="Instalador" Width="85" DisplayMemberBinding="{Binding Exe}"/>
                <GridViewColumn Header="" Width="170">
                  <GridViewColumn.CellTemplate>
                    <DataTemplate>
                      <Border Height="10" CornerRadius="5" Background="{DynamicResource AccBrush}" HorizontalAlignment="Left" Width="{Binding Barra}"/>
                    </DataTemplate>
                  </GridViewColumn.CellTemplate>
                </GridViewColumn>
              </GridView>
            </ListView.View>
          </ListView>
        </Border>
        <StackPanel Grid.Row="3" Orientation="Horizontal" Margin="0,12,0,0">
          <Button x:Name="OwnRefreshBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE72C;" Content="Atualizar números"/>
          <Button x:Name="OwnHideBtn" Style="{StaticResource SecondaryBtn}" Content="Esconder esta aba" Margin="8,0,0,0"/>
          <TextBlock x:Name="OwnStatus" Style="{StaticResource Sub}" VerticalAlignment="Center" Margin="12,0,0,0"/>
        </StackPanel>
      </Grid>

      <!-- ===================== Painel: Enviar arquivos ===================== -->
      <ScrollViewer x:Name="PanelSend" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
        <StackPanel Margin="30,26,30,24">
          <TextBlock Text="Enviar arquivos" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,18" TextWrapping="Wrap" Text="Mande arquivos grandes para qualquer pessoa: o programa envia para a internet e te dá um link para compartilhar. Quem receber só precisa abrir o link e baixar."/>
          <Border x:Name="SendDrop" Style="{StaticResource Card}" AllowDrop="True">
            <StackPanel>
              <TextBlock Text="&#xE898;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="30" Foreground="{DynamicResource SecFgBrush}" HorizontalAlignment="Center" Margin="0,4,0,6"/>
                <TextBlock Text="Arraste arquivos ou pastas para cá" FontSize="17" FontWeight="SemiBold" HorizontalAlignment="Center" Margin="0,0,0,4"/>
              <TextBlock Text="ou escolha aqui:" Style="{StaticResource Sub}" HorizontalAlignment="Center"/>
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,10,0,12">
                <Button x:Name="SendAddFilesBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE710;" Content="Adicionar arquivos"/>
                <Button x:Name="SendAddFolderBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE838;" Content="Adicionar pasta" Margin="8,0,0,0"/>
              </StackPanel>
              <Grid>
                <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <ListBox x:Name="SendList" Height="120" BorderThickness="1" BorderBrush="{DynamicResource LineBrush}" Background="Transparent" Foreground="{DynamicResource InkBrush}">
                  <ListBox.ItemTemplate><DataTemplate><StackPanel Orientation="Horizontal"><TextBlock Text="{Binding Ico}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" Foreground="{DynamicResource SecFgBrush}" Margin="0,0,8,0" VerticalAlignment="Center"/><TextBlock Text="{Binding Texto}" VerticalAlignment="Center"/></StackPanel></DataTemplate></ListBox.ItemTemplate>
                </ListBox>
                <Border Grid.Column="1" Width="170" Height="120" Margin="10,0,0,0" CornerRadius="8" Background="{DynamicResource SelBrush}" ClipToBounds="True">
                  <Grid>
                    <TextBlock x:Name="SendThumbText" Text="Clique num item&#x0a;para ver a prévia" TextAlignment="Center" HorizontalAlignment="Center" VerticalAlignment="Center" Foreground="{DynamicResource SubBrush}" FontSize="12"/>
                    <Image x:Name="SendThumb" Stretch="Uniform"/>
                  </Grid>
                </Border>
              </Grid>
              <Grid Margin="0,8,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBlock x:Name="SendTotal" Style="{StaticResource Sub}" VerticalAlignment="Center" Text="Nenhum arquivo escolhido."/>
                <StackPanel Grid.Column="1" Orientation="Horizontal">
                  <Button x:Name="SendRemoveBtn" Style="{StaticResource SecondaryBtn}" Content="Remover selecionado"/>
                  <Button x:Name="SendClearBtn" Style="{StaticResource SecondaryBtn}" Content="Limpar" Margin="8,0,0,0"/>
                </StackPanel>
              </Grid>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0">
            <StackPanel>
              <TextBlock Text="Mensagem para quem vai receber (opcional)" Style="{StaticResource Label}"/>
              <TextBox x:Name="SendMsg" Style="{StaticResource Input}"/>
              <TextBlock Text="Por quanto tempo o link fica disponível" Style="{StaticResource Label}" Margin="0,14,0,6"/>
              <ComboBox x:Name="SendTime" Width="460" HorizontalAlignment="Left" Padding="8,6">
                <ComboBoxItem Content="Sem prazo fixo e sem limite de tamanho (sai do ar se ficar muito tempo sem downloads)" IsSelected="True"/>
                <ComboBoxItem Content="3 dias (até 2 GB)"/>
                <ComboBoxItem Content="1 hora (até 100 MB)"/>
              </ComboBox>
              <StackPanel Orientation="Horizontal" Margin="0,16,0,0">
                <Button x:Name="SendBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE898;" Content="Enviar e gerar o link"/>
                <Button x:Name="SendCancelBtn" Style="{StaticResource SecondaryBtn}" Content="Cancelar" Margin="8,0,0,0" Visibility="Collapsed"/>
              </StackPanel>
              <ProgressBar x:Name="SendProgress" Height="8" Margin="0,14,0,0" Minimum="0" Maximum="100" Foreground="{DynamicResource AccBrush}" Background="{DynamicResource TrackBrush}" BorderThickness="0" Visibility="Collapsed"/>
              <TextBlock x:Name="SendStatus" Style="{StaticResource Sub}" Margin="0,6,0,0" TextWrapping="Wrap"/>
              <TextBlock Style="{StaticResource Sub}" FontSize="11" Margin="0,10,0,0" TextWrapping="Wrap" Text="Os arquivos são guardados por serviços gratuitos de envio (Gofile, Temp.sh ou tmpfiles.org). Qualquer pessoa com o link consegue baixar, então não envie documentos sigilosos."/>
            </StackPanel>
          </Border>
          <Border x:Name="SendResult" Style="{StaticResource Card}" Margin="0,14,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock FontSize="16" FontWeight="SemiBold"><Run Text="&#xE73E;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="  Pronto! Compartilhe este link:"/></TextBlock>
              <TextBox x:Name="SendLink" Style="{StaticResource Input}" IsReadOnly="True" Margin="0,10,0,0" FontSize="14"/>
              <TextBlock x:Name="SendLinkInfo" Style="{StaticResource Sub}" Margin="0,6,0,0" TextWrapping="Wrap"/>
              <WrapPanel Margin="0,12,0,0">
                <Button x:Name="SendCopyBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE8C8;" Content="Copiar link" Margin="0,0,8,6"/>
                <Button x:Name="SendMailBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE715;" Content="Enviar por e-mail" Margin="0,0,8,6"/>
                <Button x:Name="SendWhatsBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE8BD;" Content="Enviar no WhatsApp" Margin="0,0,8,6"/>
                <Button x:Name="SendOpenBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE774;" Content="Abrir o link" Margin="0,0,8,6"/>
              </WrapPanel>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0" Padding="6">
            <StackPanel>
              <TextBlock Text="Enviados" Style="{StaticResource Label}" Margin="10,8,0,4"/>
              <ListView x:Name="SendHist" Height="190" BorderThickness="0" FontSize="13">
                <ListView.View>
                  <GridView>
                    <GridViewColumn Header="Data" Width="120" DisplayMemberBinding="{Binding Data}"/>
                    <GridViewColumn Header="Arquivo" Width="300" DisplayMemberBinding="{Binding Nome}"/>
                    <GridViewColumn Header="Tamanho" Width="90" DisplayMemberBinding="{Binding Tamanho}"/>
                    <GridViewColumn Header="Disponível até" Width="170" DisplayMemberBinding="{Binding Expira}"/>
                    <GridViewColumn Header="Link" Width="240" DisplayMemberBinding="{Binding Link}"/>
                  </GridView>
                </ListView.View>
              </ListView>
              <WrapPanel Margin="10,8,0,6">
                <Button x:Name="SendHCopyBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE8C8;" Content="Copiar link" Margin="0,0,8,0"/>
                <Button x:Name="SendHOpenBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE774;" Content="Abrir" Margin="0,0,8,0"/>
                <Button x:Name="SendHRemoveBtn" Style="{StaticResource SecondaryBtn}" Content="Remover da lista"/>
              </WrapPanel>
            </StackPanel>
          </Border>
        </StackPanel>
      </ScrollViewer>

      <!-- ===================== Painel: PDF ===================== -->
      <ScrollViewer x:Name="PanelPdf" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
        <StackPanel x:Name="PdfDrop" Margin="30,26,30,24" AllowDrop="True" Background="Transparent">
          <TextBlock Text="Ferramentas de PDF" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,16" TextWrapping="Wrap" Text="Junte, separe e edite PDFs. Tudo é feito aqui no seu computador: nenhum arquivo vai para a internet."/>
          <WrapPanel>
            <RadioButton x:Name="PdfModeMerge" Style="{StaticResource TabChip}" Tag="&#xEA86;" Content="Juntar" IsChecked="True"/>
            <RadioButton x:Name="PdfModeSplit" Style="{StaticResource TabChip}" Tag="&#xE8C6;" Content="Separar"/>
            <RadioButton x:Name="PdfModeEdit" Style="{StaticResource TabChip}" Tag="&#xE7C3;" Content="Editar páginas"/>
            <RadioButton x:Name="PdfModeStamp" Style="{StaticResource TabChip}" Tag="&#xE8FD;" Content="Numerar e marca d'água"/>
            <RadioButton x:Name="PdfModeToImg" Style="{StaticResource TabChip}" Tag="&#xE91B;" Content="PDF em imagens"/>
            <RadioButton x:Name="PdfModeImg" Style="{StaticResource TabChip}" Tag="&#xEB9F;" Content="JPG e PNG em PDF"/>
            <RadioButton x:Name="PdfModeWord" Style="{StaticResource TabChip}" Tag="&#xE8A5;" Content="Word em PDF"/>
            <RadioButton x:Name="PdfModeLock" Style="{StaticResource TabChip}" Tag="&#xE72E;" Content="Senha"/>
          </WrapPanel>

          <!-- Juntar -->
          <Border x:Name="PdfMerge" Style="{StaticResource Card}" Margin="0,6,0,0">
            <StackPanel>
              <TextBlock Text="Junte vários PDFs (e imagens JPG ou PNG) em um só" Style="{StaticResource Label}"/>
              <TextBlock Style="{StaticResource Sub}" TextWrapping="Wrap" Margin="0,0,0,10" Text="Adicione os arquivos (ou arraste para cá) e coloque na ordem que quiser. O primeiro da lista vem primeiro no PDF final. Imagens JPG e PNG viram páginas."/>
              <ListBox x:Name="PdfMergeList" Height="150" BorderThickness="1" BorderBrush="{DynamicResource LineBrush}" Background="Transparent" Foreground="{DynamicResource InkBrush}">
                <ListBox.ItemTemplate><DataTemplate><StackPanel Orientation="Horizontal"><TextBlock Text="{Binding Ico}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" Foreground="{DynamicResource SecFgBrush}" Margin="0,0,8,0" VerticalAlignment="Center"/><TextBlock Text="{Binding Texto}" VerticalAlignment="Center"/></StackPanel></DataTemplate></ListBox.ItemTemplate>
              </ListBox>
              <WrapPanel Margin="0,10,0,0">
                <Button x:Name="PdfMergeAddBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE710;" Content="Adicionar PDFs" Margin="0,0,8,8"/>
                <Button x:Name="PdfMergeUpBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE74A;" Content="Subir" Margin="0,0,8,8"/>
                <Button x:Name="PdfMergeDownBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE74B;" Content="Descer" Margin="0,0,8,8"/>
                <Button x:Name="PdfMergeRemoveBtn" Style="{StaticResource SecondaryBtn}" Content="Remover" Margin="0,0,8,8"/>
                <Button x:Name="PdfMergeClearBtn" Style="{StaticResource SecondaryBtn}" Content="Limpar" Margin="0,0,8,8"/>
              </WrapPanel>
              <Button x:Name="PdfMergeBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xEA86;" Content="Juntar em um PDF" HorizontalAlignment="Left" Margin="0,6,0,0"/>
            </StackPanel>
          </Border>

          <!-- Separar -->
          <Border x:Name="PdfSplit" Style="{StaticResource Card}" Margin="0,6,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Text="Separe as páginas de um PDF" Style="{StaticResource Label}"/>
              <Grid Margin="0,4,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBox x:Name="PdfSplitFile" Style="{StaticResource Input}" IsReadOnly="True"/>
                <Button x:Name="PdfSplitPickBtn" Grid.Column="1" Style="{StaticResource SecondaryBtn}" Tag="&#xE8E5;" Content="Escolher PDF" Margin="8,0,0,0"/>
              </Grid>
              <TextBlock x:Name="PdfSplitInfo" Style="{StaticResource Sub}" Margin="0,6,0,12" Text="Nenhum PDF escolhido."/>
              <RadioButton x:Name="PdfSplitEach" Content="Cada página vira um PDF separado" IsChecked="True" Foreground="{DynamicResource InkBrush}" Margin="0,0,0,8"/>
              <StackPanel Orientation="Horizontal" Margin="0,0,0,8">
                <RadioButton x:Name="PdfSplitEvery" Content="Dividir a cada" VerticalAlignment="Center" Foreground="{DynamicResource InkBrush}"/>
                <TextBox x:Name="PdfSplitN" Style="{StaticResource Input}" Width="60" Margin="8,0,8,0" Text="2" HorizontalContentAlignment="Center"/>
                <TextBlock Text="páginas" VerticalAlignment="Center"/>
              </StackPanel>
              <StackPanel Orientation="Horizontal">
                <RadioButton x:Name="PdfSplitRange" Content="Tirar só estas páginas:" VerticalAlignment="Center" Foreground="{DynamicResource InkBrush}"/>
                <TextBox x:Name="PdfSplitPages" Style="{StaticResource Input}" Width="180" Margin="8,0,8,0"/>
                <TextBlock Text="ex.: 1-3, 5, 8" Style="{StaticResource Sub}" VerticalAlignment="Center"/>
              </StackPanel>
              <Button x:Name="PdfSplitBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE8C6;" Content="Separar" HorizontalAlignment="Left" Margin="0,16,0,0"/>
            </StackPanel>
          </Border>

          <!-- Editar páginas -->
          <Border x:Name="PdfEdit" Style="{StaticResource Card}" Margin="0,6,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Text="Gire, mude de ordem ou apague páginas" Style="{StaticResource Label}"/>
              <Grid Margin="0,4,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBox x:Name="PdfEditFile" Style="{StaticResource Input}" IsReadOnly="True"/>
                <Button x:Name="PdfEditPickBtn" Grid.Column="1" Style="{StaticResource SecondaryBtn}" Tag="&#xE8E5;" Content="Escolher PDF" Margin="8,0,0,0"/>
              </Grid>
              <TextBlock x:Name="PdfEditInfo" Style="{StaticResource Sub}" Margin="0,6,0,8" TextWrapping="Wrap" Text="Escolha um PDF. Clique nas páginas para selecionar (Ctrl ou Shift para várias)."/>
              <ListBox x:Name="PdfPages" Height="330" SelectionMode="Extended" BorderThickness="1" BorderBrush="{DynamicResource LineBrush}" Background="Transparent" ScrollViewer.HorizontalScrollBarVisibility="Disabled" Foreground="{DynamicResource InkBrush}">
                <ListBox.ItemsPanel><ItemsPanelTemplate><WrapPanel/></ItemsPanelTemplate></ListBox.ItemsPanel>
                <ListBox.ItemTemplate>
                  <DataTemplate>
                    <StackPanel Width="118" Margin="4">
                      <Border Height="150" CornerRadius="6" Background="White" BorderBrush="{DynamicResource LineBrush}" BorderThickness="1" ClipToBounds="True">
                        <Grid>
                          <TextBlock Text="&#xE7C3;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="34" Foreground="#C9C6D6" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                          <Image Source="{Binding Thumb}" Stretch="Uniform" Margin="4">
                            <Image.LayoutTransform><RotateTransform Angle="{Binding Rot}"/></Image.LayoutTransform>
                          </Image>
                        </Grid>
                      </Border>
                      <TextBlock Text="{Binding Label}" HorizontalAlignment="Center" FontSize="12" Margin="0,4,0,0"/>
                    </StackPanel>
                  </DataTemplate>
                </ListBox.ItemTemplate>
              </ListBox>
              <WrapPanel Margin="0,10,0,0">
                <Button x:Name="PdfRotLBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE7A7;" Content="Girar para a esquerda" Margin="0,0,8,8"/>
                <Button x:Name="PdfRotRBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE7A6;" Content="Girar para a direita" Margin="0,0,8,8"/>
                <Button x:Name="PdfMoveLBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE72B;" Content="Mover para trás" Margin="0,0,8,8"/>
                <Button x:Name="PdfMoveRBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE72A;" Content="Mover para frente" Margin="0,0,8,8"/>
                <Button x:Name="PdfDelBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE74D;" Content="Apagar" Margin="0,0,8,8"/>
                <Button x:Name="PdfResetBtn" Style="{StaticResource SecondaryBtn}" Content="Desfazer tudo" Margin="0,0,8,8"/>
              </WrapPanel>
              <Button x:Name="PdfEditSaveBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE74E;" Content="Salvar PDF editado" HorizontalAlignment="Left" Margin="0,6,0,0"/>
            </StackPanel>
          </Border>

          <!-- Numerar e marca d'água -->
          <Border x:Name="PdfStamp" Style="{StaticResource Card}" Margin="0,6,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Text="Numere as páginas e coloque marca d'água" Style="{StaticResource Label}"/>
              <Grid Margin="0,4,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBox x:Name="PdfStampFile" Style="{StaticResource Input}" IsReadOnly="True"/>
                <Button x:Name="PdfStampPickBtn" Grid.Column="1" Style="{StaticResource SecondaryBtn}" Tag="&#xE8E5;" Content="Escolher PDF" Margin="8,0,0,0"/>
              </Grid>
              <CheckBox x:Name="PdfNumChk" Content="Numerar as páginas" IsChecked="True" Margin="0,16,0,10"/>
              <WrapPanel x:Name="PdfNumOpts" Margin="46,0,0,0">
                <TextBlock Text="Onde:" VerticalAlignment="Center" Margin="0,0,8,8"/>
                <ComboBox x:Name="PdfNumPos" Width="190" Margin="0,0,18,8">
                  <ComboBoxItem Content="Embaixo, no meio" IsSelected="True"/>
                  <ComboBoxItem Content="Embaixo, à direita"/>
                  <ComboBoxItem Content="Em cima, à direita"/>
                </ComboBox>
                <TextBlock Text="Formato:" VerticalAlignment="Center" Margin="0,0,8,8"/>
                <ComboBox x:Name="PdfNumFmt" Width="170" Margin="0,0,18,8">
                  <ComboBoxItem Content="1, 2, 3..." IsSelected="True"/>
                  <ComboBoxItem Content="Página 1 de 10"/>
                  <ComboBoxItem Content="1/10"/>
                </ComboBox>
                <TextBlock Text="Numerar a partir da página" VerticalAlignment="Center" Margin="0,0,8,8"/>
                <TextBox x:Name="PdfNumStart" Style="{StaticResource SmallInput}" Width="50" Text="1" HorizontalContentAlignment="Center" VerticalAlignment="Center" Margin="0,0,0,8"/>
              </WrapPanel>
              <CheckBox x:Name="PdfMarkChk" Content="Colocar marca d'água (texto clarinho na diagonal de cada página)" Margin="0,12,0,10"/>
              <StackPanel x:Name="PdfMarkOpts" Orientation="Horizontal" Margin="46,0,0,0">
                <TextBlock Text="Texto:" VerticalAlignment="Center" Margin="0,0,8,0"/>
                <TextBox x:Name="PdfMarkText" Style="{StaticResource Input}" Width="320" Text="CONFIDENCIAL"/>
              </StackPanel>
              <Button x:Name="PdfStampBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE8FD;" Content="Aplicar no PDF" HorizontalAlignment="Left" Margin="0,16,0,0"/>
            </StackPanel>
          </Border>

          <!-- PDF em imagens -->
          <Border x:Name="PdfToImg" Style="{StaticResource Card}" Margin="0,6,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Text="Transforme as páginas de um PDF em imagens" Style="{StaticResource Label}"/>
              <Grid Margin="0,4,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBox x:Name="PdfToImgFile" Style="{StaticResource Input}" IsReadOnly="True"/>
                <Button x:Name="PdfToImgPickBtn" Grid.Column="1" Style="{StaticResource SecondaryBtn}" Tag="&#xE8E5;" Content="Escolher PDF" Margin="8,0,0,0"/>
              </Grid>
              <TextBlock x:Name="PdfToImgInfo" Style="{StaticResource Sub}" Margin="0,6,0,12" Text="Cada página vira uma imagem, numa pasta nova ao lado do PDF."/>
              <StackPanel Orientation="Horizontal" Margin="0,0,0,10">
                <RadioButton x:Name="PdfToImgJpg" Content="JPG (arquivo menor)" IsChecked="True" Foreground="{DynamicResource InkBrush}" Margin="0,0,24,0"/>
                <RadioButton x:Name="PdfToImgPng" Content="PNG (máxima nitidez)" Foreground="{DynamicResource InkBrush}"/>
              </StackPanel>
              <StackPanel Orientation="Horizontal">
                <TextBlock Text="Resolução:" VerticalAlignment="Center"/>
                <ComboBox x:Name="PdfToImgDpi" Width="300" Margin="10,0,0,0">
                  <ComboBoxItem Content="Normal (150 DPI): boa para a tela" IsSelected="True"/>
                  <ComboBoxItem Content="Alta (300 DPI): boa para imprimir"/>
                  <ComboBoxItem Content="Leve (96 DPI): arquivos pequenos"/>
                </ComboBox>
              </StackPanel>
              <Button x:Name="PdfToImgBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE91B;" Content="Converter em imagens" HorizontalAlignment="Left" Margin="0,16,0,0"/>
            </StackPanel>
          </Border>

          <!-- Word em PDF -->
          <Border x:Name="PdfWord" Style="{StaticResource Card}" Margin="0,6,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Text="Converta documentos do Word em PDF" Style="{StaticResource Label}"/>
              <TextBlock Style="{StaticResource Sub}" TextWrapping="Wrap" Margin="0,0,0,8" Text="Funciona com .docx, .doc, .rtf, .odt e .txt. O PDF fica na mesma pasta do documento, com o mesmo nome."/>
              <Border x:Name="PdfWordEngineBox" CornerRadius="8" Background="{DynamicResource SelBrush}" Padding="12,8" Margin="0,0,0,10">
                <StackPanel>
                  <TextBlock x:Name="PdfWordEngine" TextWrapping="Wrap" Text="Procurando o Word ou o LibreOffice..."/>
                  <Button x:Name="PdfWordGetLoBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE774;" Content="Baixar o LibreOffice (grátis)" HorizontalAlignment="Left" Margin="0,8,0,0" Visibility="Collapsed"/>
                </StackPanel>
              </Border>
              <ListBox x:Name="PdfWordList" Height="140" BorderThickness="1" BorderBrush="{DynamicResource LineBrush}" Background="Transparent" Foreground="{DynamicResource InkBrush}">
                <ListBox.ItemTemplate><DataTemplate><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE8A5;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" Foreground="{DynamicResource SecFgBrush}" Margin="0,0,8,0" VerticalAlignment="Center"/><TextBlock Text="{Binding Texto}" VerticalAlignment="Center"/></StackPanel></DataTemplate></ListBox.ItemTemplate>
              </ListBox>
              <WrapPanel Margin="0,10,0,0">
                <Button x:Name="PdfWordAddBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE710;" Content="Adicionar documentos" Margin="0,0,8,8"/>
                <Button x:Name="PdfWordRemoveBtn" Style="{StaticResource SecondaryBtn}" Content="Remover" Margin="0,0,8,8"/>
                <Button x:Name="PdfWordClearBtn" Style="{StaticResource SecondaryBtn}" Content="Limpar" Margin="0,0,8,8"/>
              </WrapPanel>
              <Button x:Name="PdfWordBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xEA90;" Content="Converter em PDF" HorizontalAlignment="Left" Margin="0,6,0,0"/>
            </StackPanel>
          </Border>

          <!-- Fotos em PDF -->
          <Border x:Name="PdfImg" Style="{StaticResource Card}" Margin="0,6,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Text="Converta imagens JPG e PNG em PDF" Style="{StaticResource Label}"/>
              <TextBlock Style="{StaticResource Sub}" TextWrapping="Wrap" Margin="0,0,0,10" Text="Funciona com JPG, PNG e outras imagens (BMP, GIF, TIFF). Ótimo para documentos fotografados com o celular: cada imagem vira uma página A4, na ordem da lista."/>
              <ListBox x:Name="PdfImgList" Height="150" BorderThickness="1" BorderBrush="{DynamicResource LineBrush}" Background="Transparent" Foreground="{DynamicResource InkBrush}">
                <ListBox.ItemTemplate><DataTemplate><StackPanel Orientation="Horizontal"><TextBlock Text="{Binding Ico}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" Foreground="{DynamicResource SecFgBrush}" Margin="0,0,8,0" VerticalAlignment="Center"/><TextBlock Text="{Binding Texto}" VerticalAlignment="Center"/></StackPanel></DataTemplate></ListBox.ItemTemplate>
              </ListBox>
              <WrapPanel Margin="0,10,0,0">
                <Button x:Name="PdfImgAddBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE710;" Content="Adicionar imagens" Margin="0,0,8,8"/>
                <Button x:Name="PdfImgUpBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE74A;" Content="Subir" Margin="0,0,8,8"/>
                <Button x:Name="PdfImgDownBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE74B;" Content="Descer" Margin="0,0,8,8"/>
                <Button x:Name="PdfImgRemoveBtn" Style="{StaticResource SecondaryBtn}" Content="Remover" Margin="0,0,8,8"/>
                <Button x:Name="PdfImgClearBtn" Style="{StaticResource SecondaryBtn}" Content="Limpar" Margin="0,0,8,8"/>
              </WrapPanel>
              <RadioButton x:Name="PdfImgOne" Content="Todas as imagens em um PDF só" IsChecked="True" Foreground="{DynamicResource InkBrush}" Margin="0,6,0,6"/>
              <RadioButton x:Name="PdfImgEach" Content="Um PDF separado para cada imagem" Foreground="{DynamicResource InkBrush}" Margin="0,0,0,8"/>
              <Button x:Name="PdfImgBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xEA90;" Content="Converter em PDF" HorizontalAlignment="Left" Margin="0,6,0,0"/>
            </StackPanel>
          </Border>

          <!-- Senha -->
          <Border x:Name="PdfLock" Style="{StaticResource Card}" Margin="0,6,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Text="Coloque ou tire a senha de um PDF" Style="{StaticResource Label}"/>
              <Grid Margin="0,4,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBox x:Name="PdfLockFile" Style="{StaticResource Input}" IsReadOnly="True"/>
                <Button x:Name="PdfLockPickBtn" Grid.Column="1" Style="{StaticResource SecondaryBtn}" Tag="&#xE8E5;" Content="Escolher PDF" Margin="8,0,0,0"/>
              </Grid>
              <TextBlock Text="Senha" Style="{StaticResource Label}" Margin="0,14,0,6"/>
              <TextBox x:Name="PdfLockPw" Style="{StaticResource Input}" Width="320" HorizontalAlignment="Left"/>
              <TextBlock Style="{StaticResource Sub}" FontSize="12" Margin="0,6,0,0" TextWrapping="Wrap" Text="Para tirar a senha, digite a senha atual do PDF. Guarde bem a senha que colocar: sem ela, o PDF não abre."/>
              <StackPanel Orientation="Horizontal" Margin="0,16,0,0">
                <Button x:Name="PdfLockBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE72E;" Content="Colocar senha"/>
                <Button x:Name="PdfUnlockBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE785;" Content="Tirar senha" Margin="8,0,0,0"/>
              </StackPanel>
            </StackPanel>
          </Border>

          <!-- Resultado -->
          <Border x:Name="PdfResult" Style="{StaticResource Card}" Margin="0,14,0,0" Visibility="Collapsed">
            <StackPanel>
              <ProgressBar x:Name="PdfProgress" Height="6" Margin="0,0,0,10" IsIndeterminate="True" Foreground="{DynamicResource AccBrush}" Background="{DynamicResource TrackBrush}" BorderThickness="0"/>
              <TextBlock x:Name="PdfStatus" TextWrapping="Wrap" FontWeight="SemiBold"/>
              <StackPanel x:Name="PdfDoneBtns" Orientation="Horizontal" Margin="0,12,0,0" Visibility="Collapsed">
                <Button x:Name="PdfOpenBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE8E5;" Content="Abrir PDF"/>
                <Button x:Name="PdfFolderBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE838;" Content="Mostrar na pasta" Margin="8,0,0,0"/>
              </StackPanel>
            </StackPanel>
          </Border>
        </StackPanel>
      </ScrollViewer>

      <!-- ===================== Painel: Converter ===================== -->
      <ScrollViewer x:Name="PanelConv" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
        <StackPanel x:Name="ConvDrop" Margin="30,26,30,24" AllowDrop="True" Background="Transparent">
          <TextBlock Text="Converter vídeo e áudio" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,16" TextWrapping="Wrap" Text="Converta arquivos que já estão no computador: vídeo para MP4, só o áudio em MP3, M4A ou WAV, ou diminua um vídeo para mandar por WhatsApp ou e-mail. Tudo é feito aqui, sem internet."/>
          <Border Style="{StaticResource Card}">
            <StackPanel>
              <TextBlock Text="Arquivos" Style="{StaticResource Label}"/>
              <TextBlock Style="{StaticResource Sub}" TextWrapping="Wrap" Margin="0,0,0,10" Text="Adicione vídeos ou músicas (ou arraste para cá). Aceita MP4, MKV, MOV, AVI, WEBM, MP3, M4A, WAV, FLAC, OGG e outros."/>
              <ListBox x:Name="ConvList" Height="150" BorderThickness="1" BorderBrush="{DynamicResource LineBrush}" Background="Transparent" Foreground="{DynamicResource InkBrush}" HorizontalContentAlignment="Stretch">
                <ListBox.ItemTemplate><DataTemplate><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Text="{Binding Ico}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" Foreground="{DynamicResource SecFgBrush}" Margin="0,0,8,0" VerticalAlignment="Center"/><TextBlock Grid.Column="1" Text="{Binding Texto}" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/><TextBlock Grid.Column="2" Text="{Binding Estado}" Foreground="{DynamicResource SubBrush}" FontSize="12" Margin="10,0,4,0" VerticalAlignment="Center"/></Grid></DataTemplate></ListBox.ItemTemplate>
              </ListBox>
              <WrapPanel Margin="0,10,0,0">
                <Button x:Name="ConvAddBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE710;" Content="Adicionar arquivos" Margin="0,0,8,8"/>
                <Button x:Name="ConvRemoveBtn" Style="{StaticResource SecondaryBtn}" Content="Remover" Margin="0,0,8,8"/>
                <Button x:Name="ConvClearBtn" Style="{StaticResource SecondaryBtn}" Content="Limpar" Margin="0,0,8,8"/>
              </WrapPanel>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0">
            <StackPanel>
              <TextBlock Text="Converter para" Style="{StaticResource Label}"/>
              <WrapPanel Margin="0,4,0,0">
                <RadioButton x:Name="ConvMp4" Style="{StaticResource TabChip}" Tag="&#xE714;" Content="MP4 (vídeo)" IsChecked="True"/>
                <RadioButton x:Name="ConvMp3" Style="{StaticResource TabChip}" Tag="&#xEC4F;" Content="MP3 (só o áudio)"/>
                <RadioButton x:Name="ConvM4a" Style="{StaticResource TabChip}" Tag="&#xE7F6;" Content="M4A (só o áudio)"/>
                <RadioButton x:Name="ConvWav" Style="{StaticResource TabChip}" Tag="&#xE767;" Content="WAV (sem compressão)"/>
                <RadioButton x:Name="ConvSmall" Style="{StaticResource TabChip}" Tag="&#xE8C6;" Content="Diminuir vídeo (WhatsApp, e-mail)"/>
              </WrapPanel>
              <StackPanel x:Name="ConvSizeRow" Orientation="Horizontal" Margin="0,4,0,0" Visibility="Collapsed">
                <TextBlock Text="Tamanho máximo:" VerticalAlignment="Center"/>
                <ComboBox x:Name="ConvSize" Width="300" Margin="10,0,0,0">
                  <ComboBoxItem Content="16 MB (bem leve, bom para WhatsApp)" IsSelected="True"/>
                  <ComboBoxItem Content="25 MB (anexo de e-mail no Gmail)"/>
                  <ComboBoxItem Content="50 MB"/>
                  <ComboBoxItem Content="100 MB"/>
                  <ComboBoxItem Content="Outro tamanho..."/>
                </ComboBox>
                <TextBox x:Name="ConvSizeMB" Style="{StaticResource SmallInput}" Width="60" Margin="10,0,0,0" Text="10" HorizontalContentAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed"/>
                <TextBlock x:Name="ConvSizeMBLabel" Text="MB" VerticalAlignment="Center" Margin="6,0,0,0" Visibility="Collapsed"/>
              </StackPanel>
              <StackPanel x:Name="ConvBrRow" Orientation="Horizontal" Margin="0,4,0,0" Visibility="Collapsed">
                <TextBlock Text="Qualidade do áudio:" VerticalAlignment="Center"/>
                <ComboBox x:Name="ConvBr" Width="240" Margin="10,0,0,0">
                  <ComboBoxItem Content="320 kbps (máxima)"/>
                  <ComboBoxItem Content="192 kbps (recomendado)" IsSelected="True"/>
                  <ComboBoxItem Content="128 kbps (arquivo menor)"/>
                </ComboBox>
              </StackPanel>
              <TextBlock x:Name="ConvHint" Style="{StaticResource Sub}" FontSize="12" Margin="0,8,0,0" TextWrapping="Wrap" Text="MP4 funciona em qualquer celular, TV e computador. O arquivo novo fica na mesma pasta do original."/>
              <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
                <Button x:Name="ConvBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE895;" Content="Converter"/>
                <Button x:Name="ConvCancelBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE711;" Content="Cancelar" Margin="8,0,0,0" Visibility="Collapsed"/>
              </StackPanel>
              <ProgressBar x:Name="ConvProgress" Height="8" Margin="0,14,0,0" Minimum="0" Maximum="100" Foreground="{DynamicResource AccBrush}" Background="{DynamicResource TrackBrush}" BorderThickness="0" Visibility="Collapsed"/>
              <TextBlock x:Name="ConvStatus" TextWrapping="Wrap" FontWeight="SemiBold" Margin="0,8,0,0"/>
              <Button x:Name="ConvOpenBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE838;" Content="Mostrar na pasta" HorizontalAlignment="Left" Margin="0,10,0,0" Visibility="Collapsed"/>
            </StackPanel>
          </Border>
        </StackPanel>
      </ScrollViewer>

      <!-- ===================== Painel: Canais seguidos ===================== -->
      <Grid x:Name="PanelChannels" Visibility="Collapsed" Margin="30,26,30,16">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <StackPanel>
          <TextBlock Text="Canais seguidos" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,18" TextWrapping="Wrap" Text="Siga canais e playlists (do YouTube e de outros sites). Enquanto o programa estiver aberto, ele confere a cada 6 horas e baixa sozinho os vídeos novos. Os vídeos que já existiam quando você começou a seguir não são baixados."/>
        </StackPanel>
        <Border Grid.Row="1" Style="{StaticResource Card}">
          <StackPanel>
            <TextBlock Text="Link do canal ou da playlist" Style="{StaticResource Label}"/>
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <TextBox x:Name="ChanUrl" Style="{StaticResource Input}"/>
              <ComboBox x:Name="ChanMode" Grid.Column="1" Width="190" Margin="10,0,0,0" Padding="8,8" VerticalContentAlignment="Center">
                <ComboBoxItem Tag="&#xE714;" Content="Vídeo (MP4)" IsSelected="True"/>
                <ComboBoxItem Tag="&#xEC4F;" Content="Só o áudio (MP3)"/>
              </ComboBox>
              <Button x:Name="ChanAddBtn" Grid.Column="2" Style="{StaticResource PrimaryBtn}" Tag="&#xE710;" Content="Seguir" Margin="10,0,0,0"/>
            </Grid>
            <TextBlock x:Name="ChanInfo" Style="{StaticResource Sub}" Margin="2,8,0,0" TextWrapping="Wrap" Text="Exemplo: https://www.youtube.com/@nomedocanal"/>
          </StackPanel>
        </Border>
        <Border Grid.Row="2" Style="{StaticResource Card}" Padding="6" Margin="0,14,0,0">
          <ListView x:Name="ChanList" BorderThickness="0" FontSize="13">
            <ListView.View>
              <GridView>
                <GridViewColumn Header="Canal ou playlist" Width="330" DisplayMemberBinding="{Binding Nome}"/>
                <GridViewColumn Header="Formato" Width="110" DisplayMemberBinding="{Binding Formato}"/>
                <GridViewColumn Header="Última verificação" Width="150" DisplayMemberBinding="{Binding Ultima}"/>
                <GridViewColumn Header="Vídeos novos baixados" Width="150" DisplayMemberBinding="{Binding Baixados}"/>
              </GridView>
            </ListView.View>
          </ListView>
        </Border>
        <WrapPanel Grid.Row="3" Margin="0,12,0,0">
          <Button x:Name="ChanCheckBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE72C;" Content="Verificar agora" Margin="0,0,8,0"/>
          <Button x:Name="ChanOpenBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE838;" Content="Abrir pasta" Margin="0,0,8,0"/>
          <Button x:Name="ChanRemoveBtn" Style="{StaticResource SecondaryBtn}" Content="Deixar de seguir"/>
        </WrapPanel>
      </Grid>

      <!-- ===================== Painel: Filmes ===================== -->
      <Grid x:Name="PanelMovies" Visibility="Collapsed" Margin="30,26,30,16">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition/>
        </Grid.RowDefinitions>
        <StackPanel>
          <TextBlock Text="Filmes, séries e desenhos livres" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,18"
                     Text="Obras em domínio público ou com licença livre: acervo do Internet Archive (com torrent oficial) e filmes abertos da Blender. Legenda em português quando disponível. Para lançamentos, use a seção Onde assistir."/>
        </StackPanel>
        <Border Grid.Row="1" Style="{StaticResource Card}" Padding="16">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <TextBox x:Name="MovieQuery" Style="{StaticResource Input}"/>
            <ComboBox x:Name="CategoryBox" Grid.Column="1" Width="250" Margin="10,0,0,0" SelectedIndex="0" VerticalContentAlignment="Center" Padding="8,6">
              <ComboBoxItem Tag="&#xE8B2;" Content="Filmes clássicos"/>
              <ComboBoxItem Tag="&#xE7F4;" Content="Séries de TV antigas"/>
              <ComboBoxItem Tag="&#xE790;" Content="Desenhos e animação"/>
              <ComboBoxItem Tag="&#xE714;" Content="Cinema mudo"/>
              <ComboBoxItem Tag="&#xE8B2;" Content="Terror e ficção científica"/>
              <ComboBoxItem Tag="&#xE8B2;" Content="Film noir"/>
              <ComboBoxItem Tag="&#xE8F1;" Content="Filmes educativos e de época"/>
              <ComboBoxItem Tag="&#xE721;" Content="Tudo no Internet Archive"/>
              <ComboBoxItem Tag="&#xE790;" Content="Filmes abertos da Blender"/>
            </ComboBox>
            <Button x:Name="SearchBtn" Grid.Column="2" Style="{StaticResource PrimaryBtn}" Tag="&#xE721;" Content="Buscar" Margin="10,0,0,0"/>
          </Grid>
        </Border>
        <Grid Grid.Row="2" Margin="0,14,0,0">
          <Grid.ColumnDefinitions>
            <ColumnDefinition/>
            <ColumnDefinition Width="340"/>
          </Grid.ColumnDefinitions>
          <Border Style="{StaticResource Card}" Padding="6">
            <DockPanel>
              <TextBlock x:Name="ResultsInfo" DockPanel.Dock="Top" Margin="10,6,10,6" Foreground="{DynamicResource SubBrush}" Text="Digite um título (em inglês costuma achar mais) e clique em Buscar. Com a busca vazia, mostra os mais baixados da categoria."/>
              <ListView x:Name="ResultsList" BorderThickness="0" FontSize="13">
                <ListView.View>
                  <GridView>
                    <GridViewColumn Header="Título" Width="330" DisplayMemberBinding="{Binding Title}"/>
                    <GridViewColumn Header="Ano" Width="60" DisplayMemberBinding="{Binding Year}"/>
                    <GridViewColumn Header="Info" Width="120" DisplayMemberBinding="{Binding Downloads}"/>
                  </GridView>
                </ListView.View>
              </ListView>
            </DockPanel>
          </Border>
          <Border Grid.Column="1" Style="{StaticResource Card}" Margin="14,0,0,0">
            <ScrollViewer VerticalScrollBarVisibility="Auto">
              <StackPanel>
                <TextBlock x:Name="DetTitle" Text="Selecione um título" FontSize="18" FontWeight="Bold" TextWrapping="Wrap"/>
                <TextBlock x:Name="DetInfo" Style="{StaticResource Sub}" FontSize="12" Margin="0,6,0,0"/>
                <TextBlock x:Name="DetSubs" Foreground="{DynamicResource AccBrush}" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,8,0,0"/>
                <Button x:Name="DetTorrentBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE896;" Content="Baixar .torrent" Margin="0,14,0,0" IsEnabled="False"/>
                <Button x:Name="DetSubsBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE7F0;" Content="Baixar legendas" Margin="0,8,0,0" IsEnabled="False"/>
                <Button x:Name="DetVideoBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE896;" Content="Baixar o vídeo direto" Margin="0,8,0,0" IsEnabled="False"/>
                <Button x:Name="DetSiteBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE774;" Content="Ver no archive.org" Margin="0,8,0,0" IsEnabled="False"/>
                <TextBlock x:Name="DetDesc" Style="{StaticResource Sub}" FontSize="13" Margin="0,14,0,0"/>
              </StackPanel>
            </ScrollViewer>
          </Border>
        </Grid>
      </Grid>


      <!-- ===================== Painel: Livros ===================== -->
      <Grid x:Name="PanelBooks" Visibility="Collapsed" Margin="30,26,30,16">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition/>
        </Grid.RowDefinitions>
        <StackPanel>
          <TextBlock Text="Livros grátis" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,18" TextWrapping="Wrap" Text="Livros em domínio público ou liberados para baixar, do Project Gutenberg e do Internet Archive. Leia no computador, no celular ou no leitor de livros digitais."/>
        </StackPanel>
        <Border Grid.Row="1" Style="{StaticResource Card}" Padding="16">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <TextBox x:Name="BookQuery" Style="{StaticResource Input}"/>
            <ComboBox x:Name="BookLang" Grid.Column="1" Width="200" Margin="10,0,0,0" SelectedIndex="0" VerticalContentAlignment="Center" Padding="8,6">
              <ComboBoxItem Content="Em português"/>
              <ComboBoxItem Content="Todos os idiomas"/>
            </ComboBox>
            <Button x:Name="BookSearchBtn" Grid.Column="2" Style="{StaticResource PrimaryBtn}" Tag="&#xE721;" Content="Buscar" Margin="10,0,0,0"/>
          </Grid>
        </Border>
        <Grid Grid.Row="2" Margin="0,14,0,0">
          <Grid.ColumnDefinitions>
            <ColumnDefinition/>
            <ColumnDefinition Width="320"/>
          </Grid.ColumnDefinitions>
          <Border Style="{StaticResource Card}" Padding="6">
            <DockPanel>
              <TextBlock x:Name="BookInfo" DockPanel.Dock="Top" Margin="10,6,10,6" Foreground="{DynamicResource SubBrush}" TextWrapping="Wrap" Text="Digite o nome de um livro ou de um autor (ex.: Machado de Assis, Dom Casmurro, Eça de Queirós) e clique em Buscar."/>
              <ListBox x:Name="BookList" BorderThickness="0" Background="Transparent" Foreground="{DynamicResource InkBrush}" HorizontalContentAlignment="Stretch" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
                <ListBox.ItemTemplate>
                  <DataTemplate>
                    <Grid Margin="2,4">
                      <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
                      <Border Width="40" Height="58" CornerRadius="4" Background="{DynamicResource SecBgBrush}" ClipToBounds="True">
                        <Grid>
                          <TextBlock Text="&#xE8F1;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="18" Foreground="{DynamicResource SecFgBrush}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                          <Image Source="{Binding Cover}" Stretch="UniformToFill"/>
                        </Grid>
                      </Border>
                      <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                        <TextBlock Text="{Binding Title}" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
                        <TextBlock Text="{Binding Sub}" FontSize="12" Foreground="{DynamicResource SubBrush}" TextTrimming="CharacterEllipsis" Margin="0,3,0,0"/>
                      </StackPanel>
                    </Grid>
                  </DataTemplate>
                </ListBox.ItemTemplate>
              </ListBox>
            </DockPanel>
          </Border>
          <Border Grid.Column="1" Style="{StaticResource Card}" Margin="14,0,0,0">
            <ScrollViewer VerticalScrollBarVisibility="Auto">
              <StackPanel>
                <Border Width="92" Height="130" CornerRadius="6" Background="{DynamicResource SecBgBrush}" HorizontalAlignment="Left" ClipToBounds="True">
                  <Grid>
                    <TextBlock Text="&#xE8F1;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="36" Foreground="{DynamicResource SecFgBrush}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    <Image x:Name="BookCover" Stretch="UniformToFill"/>
                  </Grid>
                </Border>
                <TextBlock x:Name="BookTitle" Text="Escolha um livro" FontSize="17" FontWeight="Bold" TextWrapping="Wrap" Margin="0,12,0,0"/>
                <TextBlock x:Name="BookAuthor" FontSize="14" TextWrapping="Wrap" Margin="0,4,0,0"/>
                <TextBlock x:Name="BookMeta" Style="{StaticResource Sub}" FontSize="12" Margin="0,6,0,0"/>
                <Button x:Name="BookEpubBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE896;" Content="Baixar EPUB" Margin="0,14,0,0" Visibility="Collapsed"/>
                <Button x:Name="BookPdfBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE896;" Content="Baixar PDF" Margin="0,8,0,0" Visibility="Collapsed"/>
                <Button x:Name="BookTxtBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE896;" Content="Baixar só o texto (.txt)" Margin="0,8,0,0" Visibility="Collapsed"/>
                <Button x:Name="BookSiteBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE774;" Content="Ver no site" Margin="0,8,0,0" Visibility="Collapsed"/>
                <TextBlock x:Name="BookKindleTip" Style="{StaticResource Sub}" FontSize="11" TextWrapping="Wrap" Margin="0,10,0,0" Visibility="Collapsed" Text="EPUB abre no celular (Google Play Livros, Apple Books) e em leitores digitais. Para o Kindle, mande o EPUB pelo &quot;Enviar para Kindle&quot; da Amazon."/>
                <TextBlock x:Name="BookStatus" TextWrapping="Wrap" FontWeight="SemiBold" Margin="0,12,0,0"/>
                <Button x:Name="BookOpenBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE838;" Content="Mostrar na pasta" Margin="0,8,0,0" Visibility="Collapsed"/>
              </StackPanel>
            </ScrollViewer>
          </Border>
        </Grid>
      </Grid>

      <!-- ===================== Painel: Onde assistir ===================== -->
      <Grid x:Name="PanelWatch" Visibility="Collapsed" Margin="30,26,30,16">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition/>
        </Grid.RowDefinitions>
        <StackPanel>
          <TextBlock Text="Onde assistir" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,18"
                     Text="Descubra em quais serviços um filme, série ou anime está disponível no Brasil: assinatura, grátis, aluguel ou compra."/>
        </StackPanel>
        <Border Grid.Row="1" Style="{StaticResource Card}" Padding="16">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <TextBox x:Name="WatchQuery" Style="{StaticResource Input}"/>
            <Button x:Name="WatchSearchBtn" Grid.Column="1" Style="{StaticResource PrimaryBtn}" Tag="&#xE721;" Content="Buscar" Margin="10,0,0,0"/>
            <Button x:Name="JustWatchBtn" Grid.Column="2" Style="{StaticResource SecondaryBtn}" Content="Abrir no JustWatch" Margin="10,0,0,0"/>
          </Grid>
        </Border>
        <Grid Grid.Row="2" Margin="0,14,0,0">
          <Grid.ColumnDefinitions>
            <ColumnDefinition/>
            <ColumnDefinition Width="360"/>
          </Grid.ColumnDefinitions>
          <Border Style="{StaticResource Card}" Padding="6">
            <DockPanel>
              <TextBlock x:Name="WatchInfo" DockPanel.Dock="Top" Margin="10,6,10,6" Foreground="{DynamicResource SubBrush}" TextWrapping="Wrap" Text="Digite o nome de um filme, série ou anime."/>
              <ListView x:Name="WatchList" BorderThickness="0" FontSize="13">
                <ListView.View>
                  <GridView>
                    <GridViewColumn Header="Título" Width="340" DisplayMemberBinding="{Binding Title}"/>
                    <GridViewColumn Header="Tipo" Width="70" DisplayMemberBinding="{Binding Type}"/>
                    <GridViewColumn Header="Ano" Width="60" DisplayMemberBinding="{Binding Year}"/>
                  </GridView>
                </ListView.View>
              </ListView>
            </DockPanel>
          </Border>
          <Border Grid.Column="1" Style="{StaticResource Card}" Margin="14,0,0,0">
            <ScrollViewer VerticalScrollBarVisibility="Auto">
              <StackPanel>
                <TextBlock x:Name="WatchTitle" Text="Selecione um título" FontSize="18" FontWeight="Bold" TextWrapping="Wrap"/>
                <TextBlock x:Name="WatchText" TextWrapping="Wrap" Margin="0,12,0,0" FontSize="14"/>
                <Button x:Name="WatchOpenBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE774;" Content="Ver as opções no navegador" Margin="0,16,0,0" IsEnabled="False"/>
                <TextBlock x:Name="WatchOverview" Style="{StaticResource Sub}" FontSize="13" Margin="0,14,0,0"/>
                <TextBlock Style="{StaticResource Sub}" FontSize="11" Margin="0,16,0,0" Text="Disponibilidade fornecida pela JustWatch, via TMDB."/>
              </StackPanel>
            </ScrollViewer>
          </Border>
        </Grid>
      </Grid>

      <!-- ===================== Painel: Tutoriais ===================== -->
      <Grid x:Name="PanelTutorials" Visibility="Collapsed" Margin="30,26,30,16">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition/>
        </Grid.RowDefinitions>
        <StackPanel>
          <TextBlock Text="Tutoriais" Style="{StaticResource H1}"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,4,0,18" Text="Vídeos curtos mostrando, passo a passo, como usar cada parte do Harry Downloads."/>
        </StackPanel>
        <Grid Grid.Row="1">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="290"/>
            <ColumnDefinition/>
          </Grid.ColumnDefinitions>
          <Border Style="{StaticResource Card}" Padding="8">
            <ListBox x:Name="TutList" BorderThickness="0" Background="Transparent" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
              <ListBox.ItemTemplate>
                <DataTemplate>
                  <StackPanel Margin="4,8">
                    <TextBlock Text="{Binding Title}" FontWeight="SemiBold" FontSize="14" TextWrapping="Wrap"/>
                    <TextBlock Text="{Binding Desc}" Foreground="{DynamicResource SubBrush}" FontSize="12" TextWrapping="Wrap" Margin="0,2,0,0"/>
                    <TextBlock Text="{Binding Dur}" Foreground="{DynamicResource AccBrush}" FontSize="11" Margin="0,3,0,0"/>
                  </StackPanel>
                </DataTemplate>
              </ListBox.ItemTemplate>
            </ListBox>
          </Border>
          <Border Grid.Column="1" Style="{StaticResource Card}" Margin="14,0,0,0" Padding="14">
            <DockPanel>
              <StackPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                <Grid>
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition/>
                    <ColumnDefinition Width="Auto"/>
                  </Grid.ColumnDefinitions>
                  <Button x:Name="TutPlayBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE768;" Content="Assistir" MinWidth="130"/>
                  <Slider x:Name="TutSlider" Grid.Column="1" VerticalAlignment="Center" Margin="14,0" Minimum="0" Maximum="1" IsMoveToPointEnabled="True"/>
                  <TextBlock x:Name="TutTime" Grid.Column="2" VerticalAlignment="Center" Foreground="{DynamicResource SubBrush}" Text="0:00 / 0:00"/>
                </Grid>
                <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
                  <Button x:Name="TutExternalBtn" Style="{StaticResource SecondaryBtn}" Content="Abrir no player do Windows"/>
                  <Button x:Name="TutNarrBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE767;" Content="Gerar narração de novo" Margin="8,0,0,0"/>
                </StackPanel>
                <TextBlock x:Name="TutNarrInfo" Style="{StaticResource Sub}" FontSize="12" Margin="0,8,0,0"/>
              </StackPanel>
              <Border Background="#0F0D1A" CornerRadius="10">
                <Grid>
                  <MediaElement x:Name="Player" LoadedBehavior="Manual" UnloadedBehavior="Stop" Stretch="Uniform" ScrubbingEnabled="True"/>
                  <TextBlock x:Name="TutHint" Foreground="#A9A3C9" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap" Margin="30" Text="Escolha um tutorial à esquerda."/>
                </Grid>
              </Border>
            </DockPanel>
          </Border>
        </Grid>
      </Grid>

      <!-- ===================== Painel: Configurações ===================== -->
      <ScrollViewer x:Name="PanelSettings" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" Padding="30,26,30,16">
        <StackPanel>
          <TextBlock Text="Configurações" Style="{StaticResource H1}" Margin="0,0,0,18"/>
          <Border Style="{StaticResource Card}">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE8B7;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Pasta de downloads"/></TextBlock>
              <TextBlock x:Name="SetFolderText" Style="{StaticResource Sub}"/>
              <Button x:Name="SetFolderBtn" Style="{StaticResource SecondaryBtn}" Content="Alterar pasta" HorizontalAlignment="Left" Margin="0,10,0,0"/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE896;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Downloads"/></TextBlock>
              <StackPanel Orientation="Horizontal" Margin="0,4,0,0">
                <TextBlock Text="Baixar ao mesmo tempo:" VerticalAlignment="Center" Margin="0,0,10,0"/>
                <ComboBox x:Name="ParallelBox" Width="200" Padding="8,6">
                  <ComboBoxItem Content="1 por vez"/>
                  <ComboBoxItem Content="2 ao mesmo tempo"/>
                  <ComboBoxItem Content="3 ao mesmo tempo"/>
                </ComboBox>
              </StackPanel>
              <CheckBox x:Name="OrganizeChk" Content="Organizar a pasta sozinho: Vídeos e Músicas, separados por site" Margin="0,12,0,0"/>
              <CheckBox x:Name="DupChk" Content="Avisar quando eu tentar baixar algo que já está na pasta" Margin="0,8,0,0"/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE895;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Ferramentas"/></TextBlock>
              <TextBlock Style="{StaticResource Sub}" Text="O Harry Downloads usa o yt-dlp, o Deno e o FFmpeg (gratuitos e de código aberto). Eles são baixados sozinhos e atualizados ao abrir o programa. Se os downloads começarem a falhar, clique abaixo."/>
              <Button x:Name="UpdateToolsBtn" Style="{StaticResource SecondaryBtn}" Content="Atualizar ferramentas agora" HorizontalAlignment="Left" Margin="0,10,0,0"/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE7F0;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Legendas em português (OpenSubtitles)"/></TextBlock>
              <TextBlock Style="{StaticResource Sub}" Text="Quando um filme não tiver legenda no acervo, o Harry Downloads busca uma em português no OpenSubtitles.com e baixa junto. Para isso é preciso uma chave de API gratuita: crie uma conta no site, abra a página de API (consumers) e crie uma chave. Usuário e senha são opcionais, mas aumentam o limite diário de downloads."/>
              <Button x:Name="OsSiteBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE774;" Content="Criar conta e chave grátis no OpenSubtitles" HorizontalAlignment="Left" Margin="0,10,0,14"/>
              <TextBlock Text="Chave de API" Style="{StaticResource Label}"/>
              <TextBox x:Name="OsKeyBox" Style="{StaticResource Input}" Width="440" HorizontalAlignment="Left"/>
              <TextBlock Text="Usuário do OpenSubtitles (opcional)" Style="{StaticResource Label}" Margin="0,12,0,6"/>
              <TextBox x:Name="OsUserBox" Style="{StaticResource Input}" Width="440" HorizontalAlignment="Left"/>
              <TextBlock Text="Senha (opcional, guardada criptografada neste computador)" Style="{StaticResource Label}" Margin="0,12,0,6"/>
              <Border Background="{DynamicResource CardBrush}" BorderBrush="{DynamicResource InBrBrush}" BorderThickness="1.5" CornerRadius="10" Width="440" HorizontalAlignment="Left" Padding="10,8">
                <PasswordBox x:Name="OsPassBox" BorderThickness="0" FontSize="15" Background="Transparent" Foreground="{DynamicResource InkBrush}" CaretBrush="{DynamicResource InkBrush}"/>
              </Border>
              <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
                <Button x:Name="OsSaveBtn" Style="{StaticResource PrimaryBtn}" Content="Salvar"/>
                <TextBlock x:Name="OsSavedText" VerticalAlignment="Center" Margin="12,0,0,0" Foreground="#2E9E5B" FontWeight="SemiBold"/>
              </StackPanel>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE7F4;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Onde assistir (TMDB)"/></TextBlock>
              <TextBlock Style="{StaticResource Sub}" Text="Para a seção Onde assistir mostrar os serviços aqui dentro, é preciso uma chave gratuita do TMDB (The Movie Database): crie uma conta no site, abra Configurações > API e copie a 'Chave da API' ou o 'Token de leitura'. Sem a chave, o botão Abrir no JustWatch continua funcionando."/>
              <Button x:Name="TmdbSiteBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE774;" Content="Criar conta e chave grátis no TMDB" HorizontalAlignment="Left" Margin="0,10,0,14"/>
              <TextBlock Text="Chave da API ou token de leitura" Style="{StaticResource Label}"/>
              <TextBox x:Name="TmdbKeyBox" Style="{StaticResource Input}" Width="440" HorizontalAlignment="Left"/>
              <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
                <Button x:Name="TmdbSaveBtn" Style="{StaticResource PrimaryBtn}" Content="Salvar"/>
                <TextBlock x:Name="TmdbSavedText" VerticalAlignment="Center" Margin="12,0,0,0" Foreground="#2E9E5B" FontWeight="SemiBold"/>
              </StackPanel>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE895;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Atualizações"/></TextBlock>
              <TextBlock x:Name="UpdateText" Style="{StaticResource Sub}"/>
              <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
                <Button x:Name="CheckUpdateBtn" Style="{StaticResource SecondaryBtn}" Content="Procurar atualização agora"/>
                <Button x:Name="UpdateFileBtn" Style="{StaticResource SecondaryBtn}" Content="Atualizar a partir de um arquivo..." Margin="8,0,0,0"/>
              </StackPanel>
              <CheckBox x:Name="AutoUpdChk" Content="Instalar as atualizações sozinho, sem perguntar (só quando nada estiver baixando)" Margin="0,12,0,0"/>
              <TextBlock Style="{StaticResource Sub}" FontSize="12" Margin="0,4,0,0" Text="O programa verifica ao abrir e depois a cada 3 horas, enquanto estiver aberto."/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE790;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Aparência e avisos"/></TextBlock>
              <StackPanel Orientation="Horizontal" Margin="0,4,0,0">
                <TextBlock Text="Tema:" VerticalAlignment="Center" Margin="0,0,10,0"/>
                <ComboBox x:Name="ThemeBox" Width="200" Padding="8,6">
                  <ComboBoxItem Content="Automático (igual ao Windows)"/>
                  <ComboBoxItem Content="Claro"/>
                  <ComboBoxItem Content="Escuro"/>
                </ComboBox>
              </StackPanel>
              <CheckBox x:Name="NotifyChk" Content="Mostrar um aviso do Windows quando um download terminar" Margin="0,12,0,0"/>
              <CheckBox x:Name="ClipWatchChk" Content="Preencher o link sozinho quando eu copiar um link e voltar para o programa" Margin="0,8,0,0"/>
              <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
                <TextBlock Text="Cor do programa:" VerticalAlignment="Center" Margin="0,0,10,0"/>
                <ComboBox x:Name="AccentBox" Width="200" Padding="8,6">
                  <ComboBox.ItemTemplate>
                    <DataTemplate>
                      <StackPanel Orientation="Horizontal">
                        <Ellipse Width="14" Height="14" Fill="{Binding Cor}" Margin="0,0,9,0" VerticalAlignment="Center"/>
                        <TextBlock Text="{Binding Nome}" VerticalAlignment="Center"/>
                      </StackPanel>
                    </DataTemplate>
                  </ComboBox.ItemTemplate>
                </ComboBox>
              </StackPanel>
              <CheckBox x:Name="TrayChk" Content="Ao fechar a janela, continuar perto do relógio (e oferecer baixar os links que eu copiar)" Margin="0,14,0,0"/>
              <CheckBox x:Name="AutostartChk" Content="Abrir o Harry Downloads junto com o Windows (fica perto do relógio)" Margin="0,8,0,0"/>
              <CheckBox x:Name="CtxMenuChk" Content="Mostrar o Harry Downloads no botão direito do mouse (em PDFs, imagens, vídeos e músicas)" Margin="0,8,0,0"/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE774;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Atualização pela internet (GitHub)"/></TextBlock>
              <TextBlock Style="{StaticResource Sub}" Text="O programa verifica se há uma versão nova publicada no GitHub e se atualiza sozinho, sem você precisar baixar o .zip."/>
              <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
                <Button x:Name="GhSaveBtn" Style="{StaticResource PrimaryBtn}" Tag="&#xE72C;" Content="Verificar atualizações agora"/>
              </StackPanel>
              <TextBlock x:Name="GhSaved" Margin="0,8,0,0" Foreground="#2E9E5B" FontWeight="SemiBold" TextWrapping="Wrap"/>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE74E;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Backup"/></TextBlock>
              <TextBlock Style="{StaticResource Sub}" Text="Guarde o histórico, os canais seguidos e as suas preferências em um arquivo, para ter uma cópia ou levar para outro computador."/>
              <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
                <Button x:Name="BackupSaveBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE74E;" Content="Salvar backup..."/>
                <Button x:Name="BackupLoadBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE8B5;" Content="Restaurar backup..." Margin="8,0,0,0"/>
              </StackPanel>
            </StackPanel>
          </Border>
          <Border Style="{StaticResource Card}" Margin="0,14,0,0">
            <StackPanel>
              <TextBlock Style="{StaticResource Label}"><Run Text="&#xE946;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="{DynamicResource SecFgBrush}"/><Run Text="   Sobre"/></TextBlock>
              <TextBlock x:Name="AboutText" Style="{StaticResource Sub}"/>
              <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
                <Button x:Name="SetReportBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE9D9;" Content="Gerar relatório de erro"/>
                <Button x:Name="GhReport2Btn" Style="{StaticResource SecondaryBtn}" Tag="&#xEBE8;" Content="Relatar erro no GitHub" Margin="8,0,0,0"/>
                <Button x:Name="NewsBtn" Style="{StaticResource SecondaryBtn}" Tag="&#xE734;" Content="Ver novidades" Margin="8,0,0,0"/>
                <Button x:Name="UninstallBtn" Style="{StaticResource SecondaryBtn}" Content="Desinstalar o Harry Downloads" Margin="8,0,0,0"/>
              </StackPanel>
            </StackPanel>
          </Border>
        </StackPanel>
      </ScrollViewer>

      <!-- ===================== Barra de status ===================== -->
      <Border Grid.Row="1" Background="{DynamicResource CardBrush}" BorderBrush="{DynamicResource LineBrush}" BorderThickness="0,1,0,0" Padding="30,12">
        <Grid>
          <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <StackPanel>
            <TextBlock x:Name="StatusText" Text="Pronto." FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
            <ProgressBar x:Name="Progress" Height="8" Margin="0,8,0,0" Minimum="0" Maximum="100" Foreground="{DynamicResource AccBrush}" Background="{DynamicResource TrackBrush}" BorderThickness="0"/>
          </StackPanel>
          <Button x:Name="CancelBtn" Grid.Column="1" Style="{StaticResource SecondaryBtn}" Tag="&#xE711;" Content="Cancelar" Margin="16,0,0,0" IsEnabled="False" VerticalAlignment="Center"/>
        </Grid>
      </Border>
    </Grid>

    <!-- Busca rápida (Ctrl+K) -->
    <Grid x:Name="Palette" Grid.ColumnSpan="2" Visibility="Collapsed" Background="#99000000" Panel.ZIndex="50">
      <Grid Width="580" VerticalAlignment="Top" Margin="0,80,0,0">
        <Border Background="{DynamicResource CardBrush}" CornerRadius="14">
          <Border.Effect><DropShadowEffect BlurRadius="28" ShadowDepth="6" Opacity="0.35"/></Border.Effect>
        </Border>
        <Border Background="{DynamicResource CardBrush}" CornerRadius="14" BorderBrush="{DynamicResource LineBrush}" BorderThickness="1" Padding="10">
          <StackPanel>
            <Grid Margin="6,4,6,8">
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
              <TextBlock Text="&#xE721;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="16" Foreground="{DynamicResource SecFgBrush}" VerticalAlignment="Center"/>
              <TextBox x:Name="PaletteBox" Grid.Column="1" Margin="10,0,0,0" FontSize="16" BorderThickness="0" Background="Transparent" Foreground="{DynamicResource InkBrush}" CaretBrush="{DynamicResource InkBrush}" VerticalContentAlignment="Center"/>
              <TextBlock x:Name="PaletteHint" Grid.Column="1" Margin="12,0,0,0" FontSize="16" Foreground="{DynamicResource SubBrush}" IsHitTestVisible="False" VerticalAlignment="Center" Text="O que você quer fazer? (ex.: juntar PDF, MP3, histórico)"/>
            </Grid>
            <Border Height="1" Background="{DynamicResource LineBrush}" Margin="0,0,0,6"/>
            <ListBox x:Name="PaletteList" MaxHeight="380" BorderThickness="0" Background="Transparent" Foreground="{DynamicResource InkBrush}" HorizontalContentAlignment="Stretch" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
              <ListBox.ItemTemplate>
                <DataTemplate>
                  <Grid Margin="4,5">
                    <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                    <Border Width="30" Height="30" CornerRadius="8" Background="{DynamicResource SecBgBrush}">
                      <TextBlock Text="{Binding Ico}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="14" Foreground="{DynamicResource SecFgBrush}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <TextBlock Grid.Column="1" Text="{Binding Nome}" Margin="12,0,0,0" VerticalAlignment="Center" FontSize="14"/>
                    <TextBlock Grid.Column="2" Text="{Binding Onde}" Margin="10,0,6,0" VerticalAlignment="Center" FontSize="12" Foreground="{DynamicResource SubBrush}"/>
                  </Grid>
                </DataTemplate>
              </ListBox.ItemTemplate>
            </ListBox>
            <TextBlock x:Name="PaletteEmpty" Text="Nada encontrado. Tente outra palavra." Style="{StaticResource Sub}" Margin="10,8" Visibility="Collapsed"/>
            <TextBlock Text="Enter abre   •   ↑ ↓ escolhem   •   Esc fecha" FontSize="11" Foreground="{DynamicResource SubBrush}" Margin="8,8,0,2"/>
          </StackPanel>
        </Border>
      </Grid>
    </Grid>
  </Grid>
</Window>
'@

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$script:tXaml = $script:t0.ElapsedMilliseconds
$ui = @{}
foreach ($node in $xaml.SelectNodes("//*[@*[local-name()='Name']]")) {
    $n = $node.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($n) { $ui[$n] = $win.FindName($n) }
}
# Ícones vetoriais (Segoe Fluent Icons / MDL2) nos botões: o glifo vai no Tag
function Set-Btn($b, [int]$g, [string]$t) { $b.Tag = [string][char]$g; $b.Content = $t }
function Set-IconText($tb, [int]$g, [string]$t, [double]$size = 0) {
    $tb.Inlines.Clear()
    $r = New-Object System.Windows.Documents.Run ([string][char]$g)
    $r.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe Fluent Icons, Segoe MDL2 Assets'
    if ($size -gt 0) { $r.FontSize = $size; $tb.Inlines.Add($r); $tb.Inlines.Add((New-Object System.Windows.Documents.LineBreak)) }
    else { $tb.Inlines.Add($r); $t = "  $t" }
    $tb.Inlines.Add((New-Object System.Windows.Documents.Run $t))
}
foreach ($ico in @($IconPath, (Join-Path $AppDir 'HarryDownloads.ico'))) {
    if (Test-Path -LiteralPath $ico) {
        try {
            $ms = New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($ico))
            $win.Icon = [Windows.Media.Imaging.BitmapFrame]::Create($ms, [Windows.Media.Imaging.BitmapCreateOptions]::None, [Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
            break
        } catch {}
    }
}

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

# ---------- Tutoriais ----------
$TutMeta = @(
    @{ File = '01-baixar-videos-e-musicas.mp4'; Title = '1. Baixar vídeos e músicas'; Desc = 'Prévia do link, formato, qualidade, fila e aviso quando terminar.'; Dur = '1:50' },
    @{ File = '02-musicas-do-spotify.mp4'; Title = '2. Músicas do Spotify'; Desc = 'Músicas, álbuns e playlists, inclusive as com mais de 100 músicas.'; Dur = '1:11' },
    @{ File = '03-fila-playlists-e-trechos.mp4'; Title = '3. Fila, playlists e trechos'; Desc = 'Vários links de uma vez, escolher vídeos da playlist e baixar só um trecho.'; Dur = '0:55' },
    @{ File = '04-historico.mp4'; Title = '4. Histórico'; Desc = 'Procurar, tocar aqui dentro, abrir e baixar de novo o que você já baixou.'; Dur = '1:05' },
    @{ File = '05-filmes-e-series-livres.mp4'; Title = '5. Filmes e séries livres'; Desc = 'Buscar, baixar o .torrent ou o vídeo, e a legenda em português.'; Dur = '1:13' },
    @{ File = '06-onde-assistir.mp4'; Title = '6. Onde assistir'; Desc = 'Em quais serviços um filme, série ou anime está no Brasil.'; Dur = '0:40' },
    @{ File = '07-configuracoes-e-atualizacoes.mp4'; Title = '7. Configurações e atualizações'; Desc = 'Downloads ao mesmo tempo, cores, relógio, atualizações e backup.'; Dur = '1:36' },
    @{ File = '08-canais-seguidos.mp4'; Title = '8. Canais seguidos'; Desc = 'Siga canais e playlists e receba os vídeos novos sozinho.'; Dur = '1:03' },
    @{ File = '09-enviar-arquivos.mp4'; Title = '9. Enviar arquivos'; Desc = 'Mande arquivos grandes para qualquer pessoa por um link.'; Dur = '1:22' },
    @{ File = '10-ferramentas-de-pdf.mp4'; Title = '10. Ferramentas de PDF'; Desc = 'Juntar, separar, numerar e editar PDFs, PDF em imagens, JPG, PNG e Word em PDF, e senha.'; Dur = '1:51' },
    @{ File = '11-converter-agendar-e-atalhos.mp4'; Title = '11. Converter, agendar e atalhos'; Desc = 'Converter e diminuir vídeos, fila agendada, busca Ctrl+K e botão direito do mouse.'; Dur = '2:05' },
    @{ File = '12-livros-gratis.mp4'; Title = '12. Livros grátis'; Desc = 'Buscar e baixar livros em domínio público, em EPUB, PDF ou texto.'; Dur = '0:59' }
)
function Get-TutDir {
    foreach ($d in @((Join-Path $AppDir 'tutoriais'), (Join-Path $PSScriptRoot 'tutoriais'))) {
        if (Test-Path -LiteralPath (Join-Path $d $TutMeta[0].File)) { return $d }
    }
    return (Join-Path $AppDir 'tutoriais')
}
function Ensure-Tutorials {
    $dir = Get-TutDir
    $falta = @($TutMeta | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path $dir $_.File)) -or
        -not (Test-Path -LiteralPath (Join-Path $dir ([IO.Path]::ChangeExtension($_.File, '.json'))))
    })
    if ($falta.Count -eq 0) { return }
    $dirs = @((Split-Path (Get-DefaultOut) -Parent), [Environment]::GetFolderPath('Desktop')) | Select-Object -Unique
    $zips = @(foreach ($d in $dirs) { Get-ChildItem -LiteralPath $d -File -Filter 'HarryDownloads*.zip' -ErrorAction SilentlyContinue }) | Sort-Object LastWriteTime -Descending
    foreach ($z in $zips) { if ((Extract-Tutorials $z.FullName) -gt 0) { break } }
}
function Load-Tutorials {
    $dir = Get-TutDir
    $items = @(foreach ($t in $TutMeta) {
        $p = Join-Path $dir $t.File
        $pn = [IO.Path]::ChangeExtension($p, '.narrado.mp4')
        if (Test-Path -LiteralPath $p) {
            $usar = $p; $dur = $t.Dur
            if ((Test-Path -LiteralPath $pn) -and (Get-Item -LiteralPath $pn).LastWriteTime -gt (Get-Item -LiteralPath $p).LastWriteTime) { $usar = $pn; $dur = "$($t.Dur)   •   com narração" }
            [pscustomobject]@{ Title = $t.Title; Desc = $t.Desc; Dur = $dur; Path = $usar; Orig = $p }
        }
    })
    $ui.TutList.ItemsSource = $items
    if ($items.Count -eq 0) {
        $ui.TutHint.Text = 'Os vídeos tutoriais não foram encontrados. Baixe o HarryDownloads.zip mais recente para a pasta Downloads e abra o programa de novo.'
    }
}
function Need-Narration {
    $dir = Get-TutDir
    foreach ($t in $TutMeta) {
        $p = Join-Path $dir $t.File
        $pn = [IO.Path]::ChangeExtension($p, '.narrado.mp4')
        $js = [IO.Path]::ChangeExtension($p, '.json')
        if ((Test-Path -LiteralPath $p) -and (Test-Path -LiteralPath $js)) {
            if (-not (Test-Path -LiteralPath $pn)) { return $true }
            if ((Get-Item -LiteralPath $pn).LastWriteTime -le (Get-Item -LiteralPath $p).LastWriteTime) { return $true }
        }
    }
    return $false
}
function Start-Narration([bool]$force) {
    if ($script:narrRunning) { return }
    if ($force) {
        try { $ui.Player.Stop(); $ui.Player.Close(); $ui.Player.Source = $null } catch {}
        $script:playing = $false
        Set-Btn $ui.TutPlayBtn 0xE768 'Assistir'
        $ui.TutHint.Visibility = 'Visible'
        $ui.TutHint.Text = 'Gravando a narração...'
    }
    $script:narrRunning = $true
    $ui.TutNarrBtn.IsEnabled = $false
    $ui.TutNarrInfo.Text = 'Preparando a narração dos tutoriais (só na primeira vez, leva alguns minutos)...'
    Start-Bg $JobNarrate @{ Files = @($TutMeta | ForEach-Object { $_.File }); Dir = (Get-TutDir); Force = $force }
}
function Format-Time([double]$sec) {
    $ts = [TimeSpan]::FromSeconds([Math]::Max(0, $sec))
    return ('{0}:{1:00}' -f [int][Math]::Floor($ts.TotalMinutes), $ts.Seconds)
}

function Save-Config {
    New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
    $enc = ''
    if ($script:Os.Pass) { $enc = ConvertTo-SecureString $script:Os.Pass -AsPlainText -Force | ConvertFrom-SecureString }
    @{ Out = $script:Out; OsApiKey = $script:Os.ApiKey; OsUser = $script:Os.User; OsPass = $enc; Tmdb = $script:Tmdb
       Theme = $script:Cfg.Theme; Notify = $script:Cfg.Notify; ClipWatch = $script:Cfg.ClipWatch; GhRepo = $script:Cfg.GhRepo; AutoUpd = $script:Cfg.AutoUpd
       ToolsUpd = $script:Cfg.ToolsUpd; DenoUpd = $script:Cfg.DenoUpd; LastSeen = $script:Cfg.LastSeen
       Parallel = $script:Cfg.Parallel; Organize = $script:Cfg.Organize; DupCheck = $script:Cfg.DupCheck; Accent = $script:Cfg.Accent
       TrayClose = $script:Cfg.TrayClose; Autostart = $script:Cfg.Autostart; TrayTip = $script:Cfg.TrayTip; CanvaTip = $script:Cfg.CanvaTip; Owner = $script:Cfg.Owner; Wizard = $script:Cfg.Wizard; CtxMenu = $script:Cfg.CtxMenu; SchedAt = $script:Cfg.SchedAt } | ConvertTo-Json | Set-Content -LiteralPath $ConfigPath -Encoding UTF8
}
function Update-FolderUi {
    $ui.FolderText.Text = $script:Out
    $ui.SetFolderText.Text = $script:Out
}
function Show-Msg([string]$text, [string]$icon = 'Information', [string]$buttons = 'OK') {
    if ($SelfTest) { try { $script:selfLog.Add("MENSAGEM: $($text -replace '\s+', ' ')") } catch {}; return 'OK' }
    return [System.Windows.MessageBox]::Show($win, $text, $AppName, $buttons, $icon)
}
$LogDir = Join-Path $AppDir 'logs'
$LogFile = Join-Path $LogDir 'harry.log'
$script:logCount = 0
function Write-LogFile([string]$t) {
    try {
        if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Force -Path $LogDir | Out-Null }
        $script:logCount++
        if (($script:logCount % 200) -eq 1 -and (Test-Path -LiteralPath $LogFile) -and (Get-Item -LiteralPath $LogFile).Length -gt 2MB) {
            Move-Item -LiteralPath $LogFile -Destination "$LogFile.old" -Force
        }
        [IO.File]::AppendAllText($LogFile, ('[{0:dd/MM HH:mm:ss}] {1}' -f (Get-Date), $t) + "`r`n", [Text.Encoding]::UTF8)
    } catch {}
}
function Add-Log([string]$t) {
    $ui.LogBox.AppendText($t + "`r`n")
    if ($ui.LogBox.Text.Length -gt 300000) { $ui.LogBox.Text = $ui.LogBox.Text.Substring($ui.LogBox.Text.Length - 200000) }
    $ui.LogBox.ScrollToEnd()
    Write-LogFile $t
}
function Update-DetButtons {
    $d = $script:det
    $free = -not $script:busy
    $ui.DetTorrentBtn.IsEnabled = $free -and $d -and $d.Torrent
    $ui.DetSubsBtn.IsEnabled    = $free -and $d
    $ui.DetSiteBtn.Content      = if ($d -and $d.Src -eq 'yt') { 'Ver no YouTube' } else { 'Ver no archive.org' }
    $ui.DetSubsBtn.Content      = if ($d -and @($d.Subs).Count -eq 0) { 'Buscar legenda em português' } else { 'Baixar legendas' }
    $ui.DetVideoBtn.IsEnabled   = $free -and $d -and $d.Video
    $ui.DetSiteBtn.IsEnabled    = [bool]$d
}
function Is-Downloading { return ($script:dlRunning -or $script:running.Count -gt 0) }
function Set-Busy([bool]$b) {
    $script:busy = $b -or (Is-Downloading)
    $b = $script:busy
    if ((Is-Downloading) -or $script:schedAt) { Set-Btn $ui.DownloadBtn 0xE710 'Adicionar à fila' } else { Set-Btn $ui.DownloadBtn 0xE896 'Baixar agora' }
    $ui.UpdateToolsBtn.IsEnabled = -not $b
    $ui.CancelBtn.IsEnabled = $b
    Update-DetButtons
}

$script:running = @{}
function Start-Bg([string]$body, [hashtable]$vars, [string]$kind = 'bg', [int]$jid = 0) {
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'STA'
    $rs.Open()
    $rs.SessionStateProxy.SetVariable('sync', $sync)
    $rs.SessionStateProxy.SetVariable('Tools', $Tools)
    $rs.SessionStateProxy.SetVariable('AppDir', $AppDir)
    if ($vars) { foreach ($k in $vars.Keys) { $rs.SessionStateProxy.SetVariable($k, $vars[$k]) } }
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($Common + "`n" + $body)
    $h = $ps.BeginInvoke()
    [void]$script:jobs.Add(@{ PS = $ps; H = $h; RS = $rs; Kind = $kind; Jid = $jid })
}

$script:dlRunning = $false
function Start-Download([string]$body, [hashtable]$vars) {
    if ($script:running.Count -gt 0) { [void](Show-Msg 'Espere a fila de downloads terminar (ou cancele) antes de baixar daqui.' 'Warning'); return }
    $script:dlRunning = $true
    $sync.Cancel = $false
    Set-Busy $true
    $ui.Progress.IsIndeterminate = $true
    $ui.StatusText.Text = 'Iniciando...'
    Start-Bg $body $vars 'dl'
}

# ---------- Tema (claro/escuro) ----------
$script:AccHex = '#6C4DF6'
# Cores de destaque: Acc, Hover, Text (menu) e, para claro/escuro: fundo do botão secundário, texto dele, item selecionado
$Accents = [ordered]@{
    roxo     = @{ Acc = '#6C4DF6'; Hover = '#B9A9FB'; Text = '#A08BFF'; Light = @('#ECE9FE', '#4B33C9', '#F3F0FF'); Dark = @('#2D2650', '#CFC4FF', '#2A2346') }
    azul     = @{ Acc = '#2563EB'; Hover = '#93B4F8'; Text = '#7FA8FF'; Light = @('#E3EDFE', '#1D4ED8', '#EFF5FF'); Dark = @('#1E2A4A', '#BFD3FF', '#1A2440') }
    verde    = @{ Acc = '#16A34A'; Hover = '#86D9A5'; Text = '#6EE7A0'; Light = @('#DDF5E6', '#15803D', '#EEFAF2'); Dark = @('#183A2A', '#B4F0CB', '#15301F') }
    vermelho = @{ Acc = '#DC2626'; Hover = '#F2A0A0'; Text = '#FF8A8A'; Light = @('#FDE4E4', '#B91C1C', '#FEF2F2'); Dark = @('#4A1D22', '#FFC4C4', '#3A181C') }
    laranja  = @{ Acc = '#EA580C'; Hover = '#F7B48C'; Text = '#FFA570'; Light = @('#FDEBDD', '#C2410C', '#FFF6EE'); Dark = @('#4A2A18', '#FFD0B0', '#3A2216') }
    rosa     = @{ Acc = '#DB2777'; Hover = '#F0A1C6'; Text = '#FF8CC0'; Light = @('#FCE4F0', '#BE185D', '#FDF2F8'); Dark = @('#4A1C33', '#FFC2DE', '#3A1729') }
}
$Palettes = @{
    light = @{ BgBrush = '#F4F5FA'; CardBrush = '#FFFFFF'; InkBrush = '#1B1730'; SubBrush = '#6B6880'; LineBrush = '#E8E7F0'; InBrBrush = '#D9D7E6'
               OptBrBrush = '#E3E1EE'; SecBgBrush = '#ECE9FE'; SecFgBrush = '#4B33C9'; SelBrush = '#F3F0FF'; TrackBrush = '#ECEAF5'; ScrollBrush = '#C9C6D6'; ScrollHoverBrush = '#A9A5BC' }
    dark  = @{ BgBrush = '#14121C'; CardBrush = '#1F1B2C'; InkBrush = '#ECEAF6'; SubBrush = '#A9A4C0'; LineBrush = '#2F2A42'; InBrBrush = '#3B3552'
               OptBrBrush = '#3B3552'; SecBgBrush = '#2D2650'; SecFgBrush = '#CFC4FF'; SelBrush = '#2A2346'; TrackBrush = '#2F2A42'; ScrollBrush = '#4A4462'; ScrollHoverBrush = '#6A6388' }
}
$script:isDark = $false
function Set-TitleBarDark([bool]$dark) {
    try {
        $h = (New-Object System.Windows.Interop.WindowInteropHelper $win).Handle
        if ($h -eq [IntPtr]::Zero) { return }
        $v = [int]$dark
        if ([HarryNative.Win]::DwmSetWindowAttribute($h, 20, [ref]$v, 4) -ne 0) { [void][HarryNative.Win]::DwmSetWindowAttribute($h, 19, [ref]$v, 4) }
    } catch {}
}
function Apply-Theme {
    $dark = $false
    if ($script:Cfg.Theme -eq 'dark') { $dark = $true }
    elseif ($script:Cfg.Theme -ne 'light') {
        try { $dark = ((Get-ItemPropertyValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' -ErrorAction Stop) -eq 0) } catch {}
    }
    $pal = @{}
    $base = if ($dark) { $Palettes.dark } else { $Palettes.light }
    foreach ($k in $base.Keys) { $pal[$k] = $base[$k] }
    $a = $Accents["$($script:Cfg.Accent)"]
    if (-not $a) { $a = $Accents['roxo'] }
    $pal.AccBrush = $a.Acc; $pal.AccHoverBrush = $a.Hover; $pal.AccTextBrush = $a.Text
    $v = if ($dark) { $a.Dark } else { $a.Light }
    $pal.SecBgBrush = $v[0]; $pal.SecFgBrush = $v[1]; $pal.SelBrush = $v[2]
    $script:AccHex = $a.Acc
    foreach ($k in @($pal.Keys)) {
        try {
            $col = [System.Windows.Media.Color]([System.Windows.Media.ColorConverter]::ConvertFromString([string]$pal[$k]))
            $br = [System.Windows.Media.SolidColorBrush]::new($col)
            $br.Freeze()
            # Remove/Add (em vez de [chave] = valor) para o WPF receber o pincel "puro", sem o invólucro do PowerShell
            if ($win.Resources.Contains($k)) { $win.Resources.Remove($k) }
            $win.Resources.Add($k, $br.psobject.BaseObject)
        } catch { Write-LogFile "Tema: não consegui aplicar $k ($($_.Exception.Message))" }
    }
    $script:isDark = $dark
    Set-TitleBarDark $dark
}

# ---------- Avisos do Windows ----------
$script:trayIcon = $null
function Show-Toast([string]$title, [string]$text) {
    if (-not $script:Cfg.Notify) { return }
    try {
        Ensure-Tray
        $script:trayOffer = $null
        if ($text.Length -gt 200) { $text = $text.Substring(0, 200) + '...' }
        $script:trayIcon.ShowBalloonTip(6000, $title, $text, [System.Windows.Forms.ToolTipIcon]::Info)
    } catch {}
}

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

# ---------- Mensagens vindas das tarefas ----------
function Handle-Msg($m) {
    switch ($m.T) {
        'log' { Add-Log $m.V }
        'prog' {
            if ($m.J) {
                $r = $script:running[[int]$m.J]
                if ($r) {
                    $r.Item.Status = ($m.S -replace '\s+•\s+', ' • ')
                    if ($m.V -ge 0) { $r.Item.Percent = $m.V; $r.V = $m.V } elseif ($m.V -eq -1) { $r.V = -1 }
                    Update-QueueStatus
                }
                return
            }
            $ui.StatusText.Text = $m.S
            if ($m.V -eq -1) { $ui.Progress.IsIndeterminate = $true }
            elseif ($m.V -ge 0) { $ui.Progress.IsIndeterminate = $false; $ui.Progress.Value = $m.V }
        }
        'chan' { Handle-Chan $m }
        'xprog' { Handle-XProg $m }
        'own' { Handle-OwnerStats $m }
        'canva' { Handle-Canva $m }
        'thumb' { $x = $ui.SendList.SelectedItem; if ($m.File -and $x -and $x.Path -eq $m.Src) { Set-SendThumbImage $m.File } elseif ($x -and $x.Path -eq $m.Src) { $ui.SendThumbText.Text = 'Sem prévia' } }
        'xdone' { Handle-XDone $m }
        'pdfdone' { Handle-PdfDone $m }
        'books' { Handle-Books $m }
        'bookfiles' { Handle-BookFiles $m }
        'bookdl' { Handle-BookDl $m }
        'convprog' { Handle-ConvProg $m }
        'convdone' { Handle-ConvDone $m }
        'pdfpages' { Handle-PdfPages $m }
        'pdfthumb' { Handle-PdfThumb $m }
        'pdfprog' { if ($script:pdfBusy) { $ui.PdfStatus.Text = $m.S } elseif ($ui.PdfModeEdit.IsChecked) { $ui.PdfEditInfo.Text = $m.S } }
        'preview' { Show-Preview $m }
        'gh' { Handle-Gh $m }
        'ghdl' {
            if ($m.Ok) {
                try { Apply-Update (Read-UpdatePackage $m.Path) } catch { [void](Show-Msg "Não consegui instalar a atualização: $($_.Exception.Message)" 'Warning') }
            } else { $script:ghBusy = $false; Write-LogFile "GitHub: falha ao baixar ($($m.Msg))"; if (-not $script:Cfg.AutoUpd) { [void](Show-Msg "Não consegui baixar a atualização: $($m.Msg)" 'Warning') } }
        }
        'tools' {
            $script:toolsReady = $true
            if ($m.Ok) {
                $script:Cfg.ToolsUpd = (Get-Date).ToString('o')
                if ($m.Deno) { $script:Cfg.DenoUpd = $script:Cfg.ToolsUpd }
                try { Save-Config } catch {}
            }
            if ($m.Quiet) {
                Write-LogFile $(if ($m.Ok) { 'Ferramentas atualizadas (verificação semanal).' } else { "Falha ao atualizar as ferramentas: $($m.Msg)" })
                if (-not (Is-Downloading)) { $ui.StatusText.Text = 'Pronto.'; $ui.Progress.IsIndeterminate = $false }
                Pump-Queue
                return
            }
            Set-Busy $false
            $ui.Progress.IsIndeterminate = $false
            $ui.Progress.Value = 0
            if ($m.Ok) {
                try { if (Need-Narration) { Start-Narration $false } } catch {}
                $ui.StatusText.Text = 'Pronto.'
                $ui.ToolsStatus.Text = if ($sync.HasFF) { '● Tudo pronto' } else { '● Pronto (sem FFmpeg: sem MP3 e vídeos até ~720p)' }
                $ui.ToolsStatus.Foreground = '#7DDB9A'
                if ($script:Cfg.GhRepo -and -not $script:ghChecked) { $script:ghChecked = $true; Start-Bg $JobGhCheck @{ Repo = $script:Cfg.GhRepo; Manual = $false } }
            } else {
                $ui.StatusText.Text = 'Não consegui preparar as ferramentas. Verifique a internet.'
                $ui.ToolsStatus.Text = '● Sem ferramentas: verifique a internet e abra o programa de novo'
                $ui.ToolsStatus.Foreground = '#FF9B9B'
                Add-Log "Erro: $($m.Msg)"
            }
            Start-PreviewSoon
            Pump-Queue
        }
        'done' {
            if ($m.Q) { Finish-QueueItem $m; return }
            $script:dlRunning = $false
            if ($m.ToolsUpd) { $script:Cfg.ToolsUpd = (Get-Date).ToString('o'); try { Save-Config } catch {} }
            Set-Busy $false
            $ui.Progress.IsIndeterminate = $false
            Pump-Queue
            if ($m.Ok -and $script:archiveWhat) {
                $kinds = @{ torrent = 'Filme (.torrent)'; subs = 'Legenda'; video = 'Filme' }
                $d = $script:archiveDet
                $file = if ($m.OpenFile) { $m.OpenFile } else { $null }
                Add-History $d.Title $kinds[$script:archiveWhat] $(if ($d.Src -eq 'yt') { $d.Video } else { "https://archive.org/details/$($d.Id)" }) $file $m.Folder 'archive' '' ''
            }
            $script:archiveWhat = $null
            if ($m.Ok) {
                $ui.Progress.Value = 100
                $ui.StatusText.Text = "✔  $($m.Msg)"
                Add-Log "OK: $($m.Msg)"
                if ($m.OpenFile) {
                    try { Start-Process -FilePath $m.OpenFile }
                    catch {
                        if ((Show-Msg "Arquivo .torrent salvo em:`n$($m.OpenFile)`n`nPara usá-lo você precisa de um programa de torrent, como o qBittorrent (gratuito).`n`nQuer abrir a pasta?" 'Information' 'YesNo') -eq 'Yes') {
                            Start-Process explorer.exe -ArgumentList "`"$($m.Folder)`""
                        }
                    }
                } elseif ((Show-Msg "$($m.Msg)`n`nQuer abrir a pasta?" 'Information' 'YesNo') -eq 'Yes') {
                    Start-Process explorer.exe -ArgumentList "`"$($m.Folder)`""
                }
            } else {
                $ui.Progress.Value = 0
                $ui.StatusText.Text = "⚠  $($m.Msg -replace "`n+", ' ')"
                Add-Log "ERRO: $($m.Msg)"
                if (-not $m.Cancel) { [void](Show-Msg $m.Msg 'Warning') }
            }
        }
        'results' {
            $ui.SearchBtn.IsEnabled = $true
            $ui.ResultsList.ItemsSource = $m.Items
            if ($m.Error) { $ui.ResultsInfo.Text = "Erro na busca: $($m.Error)" }
            elseif (@($m.Items).Count -eq 0) { $ui.ResultsInfo.Text = 'Nada encontrado. Tente outro nome (títulos em inglês costumam funcionar melhor) ou a categoria "Tudo".' }
            else { $ui.ResultsInfo.Text = "$(@($m.Items).Count) resultado(s). Clique em um título para ver os detalhes." }
        }
        'narrprog' { $ui.TutNarrInfo.Text = "$($m.S)" }
        'narr' {
            $script:narrRunning = $false
            $ui.TutNarrBtn.IsEnabled = $true
            if ($m.Ok) {
                $ui.TutNarrInfo.Text = "Narração pronta (voz: $($m.Voice))."
                $sel = $ui.TutList.SelectedIndex
                if (-not $script:playing) { Load-Tutorials; if ($sel -ge 0) { $script:noAutoPlay = $true; $ui.TutList.SelectedIndex = $sel; $script:noAutoPlay = $false } }
                else { $script:reloadTut = $true }
            } elseif ($m.NoVoice) {
                $ui.TutNarrInfo.Text = 'Para ouvir a narração, adicione a voz em português no Windows: Configurações > Hora e idioma > Fala > Adicionar vozes > Português (Brasil). Depois clique em "Gerar narração de novo". Os vídeos continuam funcionando sem som.'
            } else {
                $ui.TutNarrInfo.Text = "Não consegui gerar a narração: $($m.Msg)"
                Add-Log "Narração: $($m.Msg)"
            }
        }
        'wresults' {
            $ui.WatchSearchBtn.IsEnabled = $true
            $ui.WatchList.ItemsSource = $m.Items
            if ($m.Error) { $ui.WatchInfo.Text = $m.Error }
            elseif (@($m.Items).Count -eq 0) { $ui.WatchInfo.Text = 'Nada encontrado. Tente outro nome.' }
            else { $ui.WatchInfo.Text = "$(@($m.Items).Count) resultado(s). Clique em um título." }
        }
        'wdetails' {
            if ($m.Id -ne $script:watchId) { return }
            if ($m.Error) { $ui.WatchText.Text = "Erro: $($m.Error)"; return }
            $ui.WatchTitle.Text = $m.Title
            $ui.WatchText.Text = $m.Text
            $ui.WatchOverview.Text = $m.Overview
            $script:watchLink = $m.Link
            $ui.WatchOpenBtn.IsEnabled = [bool]$m.Link
        }
        'details' {
            if ($m.Id -ne $script:selectedId) { return }
            if ($m.Error) { $ui.DetInfo.Text = "Erro ao carregar: $($m.Error)"; return }
            $script:det = $m
            $ui.DetTitle.Text = $m.Title
            $ui.DetInfo.Text = $m.Info
            $subs = @($m.Subs)
            if ($subs.Count -gt 0) {
                $names = ($subs | ForEach-Object { [IO.Path]::GetFileName($_.Name) } | Select-Object -First 6) -join ', '
                $ui.DetSubs.Text = "$($subs.Count) legenda(s) disponível(is): $names"
            } else {
                $ui.DetSubs.Text = if ($m.Src -eq 'yt') { 'A legenda em português vem junto com o filme, quando o vídeo tiver uma.' } elseif ($script:Os.ApiKey) { 'Sem legenda no acervo: a legenda em português será buscada no OpenSubtitles.' } else { 'Sem legenda no acervo. Configure o OpenSubtitles em Configurações para baixar uma em português.' }
            }
            if (-not $m.Torrent -and $m.Src -ne 'yt') { $ui.DetSubs.Text += "`nSem arquivo .torrent para este título." }
            $ui.DetDesc.Text = $m.Desc
            Update-DetButtons
        }
    }
}

# Barra de status: a barrinha só aparece quando algo está acontecendo, e os avisos somem sozinhos
$script:statusAt = Get-Date
$script:statusTick = 0
try {
    $dpd = [System.ComponentModel.DependencyPropertyDescriptor]::FromProperty([System.Windows.Controls.TextBlock]::TextProperty, [System.Windows.Controls.TextBlock])
    $dpd.AddValueChanged($ui.StatusText, [EventHandler]{ $script:statusAt = Get-Date })
} catch {}
function Update-StatusBar {
    $active = (Is-Downloading) -or $ui.Progress.IsIndeterminate -or $script:busy
    $ui.Progress.Visibility = if ($active) { 'Visible' } else { 'Collapsed' }
    $ui.CancelBtn.Visibility = if ($ui.CancelBtn.IsEnabled) { 'Visible' } else { 'Collapsed' }
    if (-not $active -and $ui.StatusText.Text -ne 'Pronto.' -and ((Get-Date) - $script:statusAt).TotalSeconds -gt 12) { $ui.StatusText.Text = 'Pronto.' }
    try { Test-ScheduleDue } catch {}
    if (($script:statusTick % 16) -eq 0) { try { [void](Process-Inbox) } catch {} }
}
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(120)
$timer.Add_Tick({
    if ((++$script:statusTick % 4) -eq 0) { try { Update-StatusBar } catch {} }
    try {
        if ($ui.Player.Source -and $ui.Player.NaturalDuration.HasTimeSpan) {
            $tot = $ui.Player.NaturalDuration.TimeSpan.TotalSeconds
            $ui.TutSlider.Maximum = $tot
            if (-not $script:tutDrag) { $ui.TutSlider.Value = $ui.Player.Position.TotalSeconds }
            $ui.TutTime.Text = (Format-Time $ui.TutSlider.Value) + ' / ' + (Format-Time $tot)
        }
    } catch {}
    try { if ($script:showEvent -and $script:showEvent.WaitOne(0)) { Show-Main; try { [void](Process-Inbox) } catch {} } } catch {}
    $msg = $null
    while ($sync.Queue.TryDequeue([ref]$msg)) {
        try { Handle-Msg $msg } catch { Write-LogFile "Erro ao tratar mensagem '$($msg.T)': $($_.Exception.Message) (linha $($_.InvocationInfo.ScriptLineNumber))" }
    }
    for ($i = $script:jobs.Count - 1; $i -ge 0; $i--) {
        $j = $script:jobs[$i]
        if ($j.H.IsCompleted) {
            try { [void]$j.PS.EndInvoke($j.H) } catch { Add-Log "Erro interno: $($_.Exception.Message)" }
            foreach ($e in $j.PS.Streams.Error) { Add-Log "Erro interno: $e" }
            $j.PS.Dispose(); $j.RS.Dispose()
            $script:jobs.RemoveAt($i)
            if ($j.Kind -eq 'xfer' -and $script:sending) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { try { Handle-Msg $msg } catch {} }
                if ($script:sending) { Handle-XDone @{ T = 'xdone'; Ok = $false; Msg = 'Erro inesperado no envio. Veja os detalhes técnicos.' } }
            }
            if ($j.Kind -eq 'bookdl' -and $script:bookBusy) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { try { Handle-Msg $msg } catch {} }
                if ($script:bookBusy) { Handle-BookDl @{ T = 'bookdl'; Ok = $false; Msg = 'erro inesperado. Veja os detalhes técnicos.' } }
            }
            if ($j.Kind -eq 'conv' -and $script:convBusy) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { try { Handle-Msg $msg } catch {} }
                if ($script:convBusy) { Handle-ConvDone @{ T = 'convdone'; Res = @(); Cancel = $false } ; $ui.ConvStatus.Text = '⚠  Erro inesperado na conversão. Veja os detalhes técnicos.' }
            }
            if ($j.Kind -eq 'pdfop' -and $script:pdfBusy) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { try { Handle-Msg $msg } catch {} }
                if ($script:pdfBusy) { Handle-PdfDone @{ T = 'pdfdone'; Ok = $false; Msg = 'erro inesperado. Veja os detalhes técnicos.' } }
            }
            if ($j.Kind -eq 'q' -and $script:running.ContainsKey([int]$j.Jid)) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { Handle-Msg $msg }
                if ($script:running.ContainsKey([int]$j.Jid)) { Finish-QueueItem @{ T = 'done'; Q = $true; J = [int]$j.Jid; Ok = $false; Msg = 'Erro inesperado. Veja os detalhes técnicos.'; Files = @() } }
            }
            if ($j.Kind -in @('dl', 'tools') -and ($script:dlRunning -or -not $script:toolsReady)) {
                $msg = $null
                while ($sync.Queue.TryDequeue([ref]$msg)) { Handle-Msg $msg }
                if ($script:dlRunning -or -not $script:toolsReady) {
                    if ($j.Kind -eq 'dl') { $script:dlRunning = $false }
                    if ($j.Kind -eq 'tools') { $script:toolsReady = $true }
                    Set-Busy $false; $ui.Progress.IsIndeterminate = $false; $ui.StatusText.Text = '⚠  Erro inesperado. Veja os detalhes técnicos.'
                    Pump-Queue
                }
            }
        }
    }
})

# ---------- Interações ----------
function Update-FormatUi {
    $social = $script:site -in @('Instagram', 'Twitter', 'TikTok', 'Facebook')
    $ui.QualityPanel.Visibility = if ($ui.OptVideo.IsChecked -and -not $social) { 'Visible' } else { 'Collapsed' }
    $ui.BitratePanel.Visibility = if ($ui.OptMp3.IsChecked) { 'Visible' } else { 'Collapsed' }
    $ui.SubsChk.Visibility = if ($ui.OptVideo.IsChecked -and $script:site -in @('YouTube', 'Vimeo', 'Outro', 'Multi')) { 'Visible' } else { 'Collapsed' }
    Update-PvSize
}
$script:multi = $null
function Paste-Text([string]$t) {
    $n = @([regex]::Matches($t, $rxSpTrack) | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique).Count
    $links = @([regex]::Matches($t, 'https?://[^\s"<>]+') | ForEach-Object { $_.Value.TrimEnd('.', ',', ';', ')', ']') } | Select-Object -Unique)
    if ($n -gt 1) {
        $script:multi = $null
        $script:pasted = $t
        $script:pastedMarker = "🎵 $n músicas do Spotify coladas"
        $ui.UrlBox.Text = $script:pastedMarker
    } elseif ($links.Count -gt 1) {
        $script:pasted = $null
        $script:multi = $links
        $script:pastedMarker = "🔗 $($links.Count) links colados"
        $ui.UrlBox.Text = $script:pastedMarker
    } else {
        $script:pasted = $null
        $script:multi = $null
        $ui.UrlBox.Text = ($t -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -First 1)
        if ($ui.UrlBox.Text) { $ui.UrlBox.Text = $ui.UrlBox.Text.Trim() }
    }
    $ui.UrlBox.CaretIndex = $ui.UrlBox.Text.Length
}
function Do-Paste {
    $t = ''
    try { $t = [Windows.Clipboard]::GetText() } catch {}
    Paste-Text $t
}
function Update-UrlUi {
    $u = $ui.UrlBox.Text.Trim()
    if (($script:pasted -or $script:multi) -and $ui.UrlBox.Text -ne $script:pastedMarker) { $script:pasted = $null; $script:multi = $null }
    $script:site = if ($script:pasted) { 'Spotify' } elseif ($script:multi) { 'Multi' } elseif ($u) { Get-Site $u } else { '' }
    $ui.SiteBadge.Text = switch ($script:site) {
        'YouTube'   { 'YouTube detectado' }
        'Instagram' { 'Instagram detectado: baixa na melhor qualidade disponível' }
        'Twitter'   { 'Twitter/X detectado: baixa na melhor qualidade disponível' }
        'TikTok'    { 'TikTok detectado: baixa na melhor qualidade disponível' }
        'Facebook'  { 'Facebook detectado: baixa na melhor qualidade disponível (vídeos privados pedem login no navegador)' }
        'SoundCloud' { if ($u -match '/sets/') { 'Playlist do SoundCloud detectada: as músicas vêm com capa e nome do artista' } else { 'SoundCloud detectado: a música vem com capa e nome do artista' } }
        'Twitch'    { 'Twitch detectado: vídeos salvos e clipes (para lives, use Cancelar quando quiser parar)' }
        'Vimeo'     { 'Vimeo detectado' }
        'Spotify'   { if ($script:pasted) { 'Lista do Spotify colada: as músicas vêm em MP3 (o áudio é buscado no YouTube)' } else { "Spotify detectado: as músicas vêm em MP3 (o áudio é buscado no YouTube).`nPlaylist com mais de 100 músicas? No app do Spotify, clique numa música, aperte Ctrl+A e Ctrl+C, e cole aqui." } }
        'Outro'     { if ($u -match '^https?://') { 'Outro site: vamos tentar mesmo assim' } else { '' } }
        'Multi'     { "$(@($script:multi).Count) links: cada um entra na fila com o formato escolhido abaixo" }
        default     { '' }
    }
    $isSp = $script:site -eq 'Spotify'
    $isSc = $script:site -eq 'SoundCloud'
    $ui.OptVideo.IsEnabled = -not ($isSp -or $isSc)
    $ui.OptM4a.IsEnabled = -not $isSp
    if ($isSp -or ($isSc -and $ui.OptVideo.IsChecked)) { $ui.OptMp3.IsChecked = $true }
    $ui.PlaylistChk.Visibility = if ($script:site -eq 'YouTube' -and $u -match '[?&]list=') { 'Visible' } else { 'Collapsed' }
    if ($u -match 'youtube\.com/playlist\?') { $ui.PlaylistChk.IsChecked = $true }
    $ui.ClipPanel.Visibility = if ($script:site -and $script:site -notin @('Spotify', 'Multi')) { 'Visible' } else { 'Collapsed' }
    Update-FormatUi
    Start-PreviewSoon
}

$ui.UrlBox.Add_TextChanged({ Update-UrlUi })
$ui.OptVideo.Add_Checked({ Update-FormatUi })
$ui.OptMp3.Add_Checked({ Update-FormatUi })
$ui.OptM4a.Add_Checked({ Update-FormatUi })

function Show-Panel([string]$name) {
    if ($name -ne 'PanelTutorials' -and $script:playing) { $ui.Player.Pause(); $script:playing = $false; Set-Btn $ui.TutPlayBtn 0xE768 'Continuar' }
    foreach ($pn in @('PanelDownload', 'PanelSend', 'PanelPdf', 'PanelConv', 'PanelBooks', 'PanelChannels', 'PanelHistory', 'PanelMovies', 'PanelWatch', 'PanelTutorials', 'PanelSettings', 'PanelOwner')) {
        $ui[$pn].Visibility = if ($pn -eq $name) { 'Visible' } else { 'Collapsed' }
    }
}
$ui.NavDownload.Add_Checked({ Show-Panel 'PanelDownload' })
$ui.NavMovies.Add_Checked({ Show-Panel 'PanelMovies'; $ui.MovieQuery.Focus() | Out-Null })
$ui.NavWatch.Add_Checked({ Show-Panel 'PanelWatch'; $ui.WatchQuery.Focus() | Out-Null })
$ui.NavSettings.Add_Checked({ Show-Panel 'PanelSettings' })
$ui.NavHistory.Add_Checked({ Show-Panel 'PanelHistory' })
$ui.NavChannels.Add_Checked({ Show-Panel 'PanelChannels' })
$ui.NavSend.Add_Checked({ Show-Panel 'PanelSend' })
$ui.NavPdf.Add_Checked({ Show-Panel 'PanelPdf' })
$ui.NavConv.Add_Checked({ Show-Panel 'PanelConv' })
$ui.NavBooks.Add_Checked({ Show-Panel 'PanelBooks'; [void]$ui.BookQuery.Focus() })
$ui.NavOwner.Add_Checked({ Show-Panel 'PanelOwner'; if (-not $script:ownLoaded) { Start-OwnerStats } })
$ui.NavTutorials.Add_Checked({ Show-Panel 'PanelTutorials' })

$script:playing = $false
$script:tutDrag = $false
$script:narrRunning = $false
$script:noAutoPlay = $false
$script:reloadTut = $false
$ui.TutNarrBtn.Add_Click({ Start-Narration $true })
$ui.TutList.Add_SelectionChanged({
    $it = $ui.TutList.SelectedItem
    if (-not $it) { return }
    $ui.Player.Stop()
    $ui.Player.Source = [Uri]$it.Path
    $ui.TutHint.Visibility = 'Collapsed'
    if ($script:noAutoPlay) { Set-Btn $ui.TutPlayBtn 0xE768 'Assistir'; return }
    $ui.Player.Play()
    $script:playing = $true
    Set-Btn $ui.TutPlayBtn 0xE769 'Pausar'
})
$ui.TutPlayBtn.Add_Click({
    if (-not $ui.Player.Source) {
        if (@($ui.TutList.ItemsSource).Count -gt 0) { $ui.TutList.SelectedIndex = 0 }
        return
    }
    if ($script:playing) { $ui.Player.Pause(); $script:playing = $false; Set-Btn $ui.TutPlayBtn 0xE768 'Continuar' }
    else { $ui.Player.Play(); $script:playing = $true; Set-Btn $ui.TutPlayBtn 0xE769 'Pausar' }
})
$ui.Player.Add_MediaEnded({
    $ui.Player.Stop()
    $script:playing = $false
    Set-Btn $ui.TutPlayBtn 0xE768 'Assistir de novo'
    if ($script:reloadTut) {
        $script:reloadTut = $false
        $sel = $ui.TutList.SelectedIndex
        Load-Tutorials
        if ($sel -ge 0) { $script:noAutoPlay = $true; $ui.TutList.SelectedIndex = $sel; $script:noAutoPlay = $false }
    }
})
$ui.Player.Add_MediaFailed({
    $script:playing = $false
    Set-Btn $ui.TutPlayBtn 0xE768 'Assistir'
    $ui.TutHint.Visibility = 'Visible'
    $ui.TutHint.Text = 'Não consegui tocar o vídeo aqui dentro. Clique em "Abrir no player do Windows".'
})
$ui.TutSlider.Add_PreviewMouseLeftButtonDown({ $script:tutDrag = $true })
$ui.TutSlider.Add_PreviewMouseLeftButtonUp({
    if ($ui.Player.Source) { $ui.Player.Position = [TimeSpan]::FromSeconds($ui.TutSlider.Value) }
    $script:tutDrag = $false
})
$ui.TutExternalBtn.Add_Click({
    $it = $ui.TutList.SelectedItem
    if (-not $it -and @($ui.TutList.ItemsSource).Count -gt 0) { $it = @($ui.TutList.ItemsSource)[0] }
    if ($it) {
        if ($script:playing) { $ui.Player.Pause(); $script:playing = $false; Set-Btn $ui.TutPlayBtn 0xE768 'Continuar' }
        Start-Process -FilePath $it.Path
    }
})

$ui.PasteBtn.Add_Click({ Do-Paste })
$ui.UrlBox.Add_PreviewKeyDown({
    param($s, $e)
    if ($e.Key -eq 'V' -and ([System.Windows.Input.Keyboard]::Modifiers -band [System.Windows.Input.ModifierKeys]::Control)) {
        Do-Paste
        $e.Handled = $true
    }
})

$pickFolder = {
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Escolha onde salvar os downloads'
    $dlg.SelectedPath = $script:Out
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $script:Out = $dlg.SelectedPath
        Save-Config
        Update-FolderUi
    }
}
$ui.ChangeFolderBtn.Add_Click($pickFolder)
$ui.SetFolderBtn.Add_Click($pickFolder)
$ui.OpenFolderBtn.Add_Click({
    New-Item -ItemType Directory -Force -Path $script:Out | Out-Null
    Start-Process explorer.exe -ArgumentList "`"$($script:Out)`""
})

function Get-ClipTimes {
    if (-not $ui.ClipChk.IsChecked -or $ui.ClipPanel.Visibility -ne 'Visible') { return @($null, $null) }
    $rx = '^\s*(\d+:){0,2}\d+(\.\d+)?\s*$'
    $cs = $ui.ClipStart.Text.Trim(); $ce = $ui.ClipEnd.Text.Trim()
    if ($cs -and $cs -notmatch $rx) { throw "O início do trecho ($cs) não está no formato minutos:segundos, por exemplo 1:20." }
    if ($ce -and $ce -notmatch $rx) { throw "O fim do trecho ($ce) não está no formato minutos:segundos, por exemplo 3:45." }
    if ($cs -match '^\s*0+(:0+)*\s*$') { $cs = '' }
    if (-not $cs -and -not $ce) { throw 'Preencha o início ou o fim do trecho (ou desmarque "Baixar só um trecho").' }
    return @($cs, $ce)
}
$ui.DownloadBtn.Add_Click({
    if (-not $script:toolsReady) { [void](Show-Msg 'Espere as ferramentas terminarem de ser preparadas (veja a barra embaixo).'); return }
    $u = $ui.UrlBox.Text.Trim()
    if ($script:pasted) { $u = $script:pasted }
    if (-not $script:multi -and $u -notmatch '^\s*(https?://|spotify:)') {
        [void](Show-Msg 'Cole um link válido (começando com http:// ou https://).' 'Warning')
        return
    }
    $mode = if ($ui.OptVideo.IsChecked) { 'video' } elseif ($ui.OptMp3.IsChecked) { 'mp3' } else { 'm4a' }
    $q = @('', '1080', '720', '480', '360')[[Math]::Max(0, $ui.QualityBox.SelectedIndex)]
    $br = @('320', '192', '128')[[Math]::Max(0, $ui.BitrateBox.SelectedIndex)]
    $subs = ($ui.SubsChk.Visibility -eq 'Visible') -and [bool]$ui.SubsChk.IsChecked
    try { $clip = Get-ClipTimes } catch { [void](Show-Msg $_.Exception.Message 'Warning'); return }
    if ($script:multi) {
        $links = @($script:multi | Where-Object { -not (In-Queue $_ $mode) })
        if ($script:Cfg.DupCheck) {
            $dups = @($links | Where-Object { Find-Dup $_ $mode })
            if ($dups.Count -gt 0) {
                $ans = Show-Msg "$($dups.Count) destes links você já baixou (os arquivos ainda estão na pasta).`n`nPular esses e baixar só os outros?" 'Question' 'YesNoCancel'
                if ($ans -eq 'Cancel') { return }
                if ($ans -eq 'Yes') { $links = @($links | Where-Object { $dups -notcontains $_ }) }
            }
        }
        foreach ($l in $links) { Add-QueueItem (New-QItem $l $mode $q $br $false $subs $null $null $null $l) }
    } else {
        if (-not $script:pasted -and (In-Queue $u $mode)) { [void](Show-Msg 'Esse link já está na fila de downloads.'); return }
        if (-not $script:pasted -and $script:Cfg.DupCheck -and -not $clip[0] -and -not $clip[1]) {
            $d = Find-Dup $u $mode
            if ($d) {
                $ans = Show-Msg "Você já baixou isso em $($d.Data):`n$($d.Titulo)`n`nO arquivo ainda está na pasta. Baixar de novo mesmo assim?`n`n(Clique em Não para abrir a pasta onde ele está.)" 'Question' 'YesNoCancel'
                if ($ans -eq 'No') { try { Start-Process explorer.exe -ArgumentList "/select,`"$($d.Arquivo)`"" } catch {}; return }
                if ($ans -ne 'Yes') { return }
            }
        }
        $pl = ($ui.PlaylistChk.Visibility -eq 'Visible') -and [bool]$ui.PlaylistChk.IsChecked
        $title = $u
        $items = $null
        if ($script:pasted) { $title = $script:pastedMarker }
        elseif ($script:pv -and $script:pv.Url -eq $u -and $script:pv.Title) {
            $title = $script:pv.Title
            if ($script:pv.IsList) { $items = $script:pvItems; if ($items) { $pl = $true } }
        }
        Add-QueueItem (New-QItem $u $mode $q $br $pl $subs $items $clip[0] $clip[1] $title)
    }
    $script:lastClip = $ui.UrlBox.Text.Trim()
    $ui.UrlBox.Text = ''
    $ui.ClipChk.IsChecked = $false
    Hide-Preview
})

# Fila: botões
$ui.QueueList.ItemsSource = $script:queue
function Remove-QItem($it) {
    if (-not $it) { return }
    if ($it.State -eq 'running') {
        if ((Show-Msg 'Esse item está sendo baixado agora. Cancelar o download?' 'Question' 'YesNo') -eq 'Yes') {
            foreach ($r in @($script:running.Values)) { if ([object]::ReferenceEquals($r.Item, $it)) { Cancel-Job $r } }
        }
        return
    }
    [void]$script:queue.Remove($it)
    if ($script:queue.Count -eq 0) { $ui.QueueCard.Visibility = 'Collapsed' }
}
$ui.QRemoveBtn.Add_Click({
    $it = $ui.QueueList.SelectedItem
    if (-not $it) { [void](Show-Msg 'Clique primeiro em um item da fila.'); return }
    Remove-QItem $it
})
# O "X" de cada cartão da fila
$ui.QueueList.AddHandler([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent, [System.Windows.RoutedEventHandler]{
    param($s, $e)
    $b = $e.OriginalSource
    if ($b -is [System.Windows.Controls.Button] -and $b.DataContext -is [HarryItem]) { $e.Handled = $true; Remove-QItem $b.DataContext }
})
$ui.QClearBtn.Add_Click({
    foreach ($it in @($script:queue | Where-Object { $_.State -in @('done', 'error', 'canceled') })) { [void]$script:queue.Remove($it) }
    if ($script:queue.Count -eq 0) { $ui.QueueCard.Visibility = 'Collapsed' }
})
$ui.QOpenBtn.Add_Click({
    $d = $script:Out
    $it = $ui.QueueList.SelectedItem
    if ($it) { $d = Get-ItemOut $it }
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    Start-Process explorer.exe -ArgumentList "`"$d`""
})

# Prévia: eventos
$ui.QualityBox.Add_SelectionChanged({ Update-PvSize })
$ui.PlaylistChk.Add_Checked({ Start-PreviewSoon })
$ui.PlaylistChk.Add_Unchecked({ Start-PreviewSoon })
$ui.PvPickBtn.Add_Click({ if ($script:pv -and $script:pv.IsList) { Pick-PlaylistItems } })
$ui.ClipChk.Add_Checked({ $ui.ClipFields.Visibility = 'Visible'; Update-PvSize; $ui.ClipEnd.Focus() | Out-Null })
$ui.ClipChk.Add_Unchecked({ $ui.ClipFields.Visibility = 'Collapsed'; Update-PvSize })

# Histórico: botões
function Get-HistSel {
    $h = $ui.HistList.SelectedItem
    if (-not $h) { [void](Show-Msg 'Clique primeiro em um item do histórico.') }
    return $h
}
$ui.HOpenBtn.Add_Click({
    $h = Get-HistSel; if (-not $h) { return }
    if ($h.Arquivo -and (Test-Path -LiteralPath $h.Arquivo)) { Start-Process -FilePath $h.Arquivo }
    elseif ($h.Pasta -and (Test-Path -LiteralPath $h.Pasta)) { Start-Process explorer.exe -ArgumentList "`"$($h.Pasta)`"" }
    else { [void](Show-Msg 'Não encontrei o arquivo. Ele pode ter sido movido ou apagado.' 'Warning') }
})
$ui.HistList.Add_MouseDoubleClick({ if ($ui.HistList.SelectedItem) { $ui.HOpenBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) } })
$ui.HFolderBtn.Add_Click({
    $h = Get-HistSel; if (-not $h) { return }
    if ($h.Arquivo -and (Test-Path -LiteralPath $h.Arquivo)) { Start-Process explorer.exe -ArgumentList "/select,`"$($h.Arquivo)`"" }
    elseif ($h.Pasta -and (Test-Path -LiteralPath $h.Pasta)) { Start-Process explorer.exe -ArgumentList "`"$($h.Pasta)`"" }
    else { [void](Show-Msg 'Não encontrei a pasta. Ela pode ter sido movida ou apagada.' 'Warning') }
})
$ui.HAgainBtn.Add_Click({
    $h = Get-HistSel; if (-not $h) { return }
    if (-not $h.Url) { return }
    if ($h.Mode -eq 'archive' -or -not $h.Mode) { Start-Process $h.Url; return }
    $mode = "$($h.Mode)"
    $br = if ($h.Bitrate) { "$($h.Bitrate)" } else { '192' }
    Add-QueueItem (New-QItem "$($h.Url)" $mode "$($h.Quality)" $br $false $false $null $null $null "$($h.Titulo)")
    $ui.NavDownload.IsChecked = $true
})
$ui.HRemoveBtn.Add_Click({
    $h = Get-HistSel; if (-not $h) { return }
    [void]$script:hist.Remove($h); Save-History
})
$ui.HClearBtn.Add_Click({
    if ($script:hist.Count -eq 0) { return }
    if ((Show-Msg 'Apagar todo o histórico? (Os arquivos baixados NÃO serão apagados.)' 'Question' 'YesNo') -eq 'Yes') { $script:hist.Clear(); Save-History }
})

# Relatório
$ui.ReportBtn.Add_Click({ try { Make-Report } catch { [void](Show-Msg "Não consegui gerar o relatório: $($_.Exception.Message)" 'Warning') } })
$ui.SetReportBtn.Add_Click({ try { Make-Report } catch { [void](Show-Msg "Não consegui gerar o relatório: $($_.Exception.Message)" 'Warning') } })

# Aparência, avisos e GitHub
$ui.ThemeBox.SelectedIndex = switch ($script:Cfg.Theme) { 'light' { 1 } 'dark' { 2 } default { 0 } }
$ui.NotifyChk.IsChecked = [bool]$script:Cfg.Notify
$ui.ClipWatchChk.IsChecked = [bool]$script:Cfg.ClipWatch
$ui.ThemeBox.Add_SelectionChanged({
    $script:Cfg.Theme = @('auto', 'light', 'dark')[[Math]::Max(0, $ui.ThemeBox.SelectedIndex)]
    Apply-Theme; Save-Config
})
$ui.NotifyChk.Add_Click({ $script:Cfg.Notify = [bool]$ui.NotifyChk.IsChecked; Save-Config; if ($script:Cfg.Notify) { Show-Toast 'Harry Downloads' 'Os avisos estão ligados.' } })
$ui.ClipWatchChk.Add_Click({ $script:Cfg.ClipWatch = [bool]$ui.ClipWatchChk.IsChecked; Save-Config })
$ui.AutoUpdChk.IsChecked = [bool]$script:Cfg.AutoUpd
$ui.AutoUpdChk.Add_Click({ $script:Cfg.AutoUpd = [bool]$ui.AutoUpdChk.IsChecked; Save-Config })

# Verificação periódica no GitHub (a cada 3 horas, com o programa aberto)
$ghTimer = New-Object System.Windows.Threading.DispatcherTimer
$ghTimer.Interval = [TimeSpan]::FromHours(3)
$ghTimer.Add_Tick({ if ($script:Cfg.GhRepo -and -not $script:ghBusy) { Start-Bg $JobGhCheck @{ Repo = $script:Cfg.GhRepo; Manual = $false } } })
$ghTimer.Start()
$ui.GhSaveBtn.Add_Click({
    if ($script:ghBusy) { $ui.GhSaved.Text = 'Já estou verificando...'; return }
    $ui.GhSaved.Text = 'Verificando se há versão nova...'
    Start-Bg $JobGhCheck @{ Repo = $script:Cfg.GhRepo; Manual = $true }
})

# Detectar link copiado
$script:lastClip = ''
$win.Add_Activated({
    if (-not $script:Cfg.ClipWatch) { return }
    $t = ''
    try { $t = "$([Windows.Clipboard]::GetText())".Trim() } catch { return }
    if (-not $t -or $t -eq $script:lastClip) { return }
    $script:lastClip = $t
    if ($t -notmatch '^https?://\S+$') { return }
    if ((Get-Site $t) -eq 'Outro') { return }
    if ($ui.UrlBox.Text.Trim()) { return }
    $ui.NavDownload.IsChecked = $true
    Paste-Text $t
    $ui.SiteBadge.Text = $ui.SiteBadge.Text + '   (link copiado detectado)'
})

# Arrastar e soltar um link
$dragOver = {
    param($s, $e)
    $hasText = $e.Data.GetDataPresent([System.Windows.DataFormats]::UnicodeText) -or $e.Data.GetDataPresent([System.Windows.DataFormats]::Text)
    if ($hasText) { $e.Effects = [System.Windows.DragDropEffects]::Copy; $e.Handled = $true }
}
$win.Add_PreviewDragEnter($dragOver)
$win.Add_PreviewDragOver($dragOver)
$win.Add_PreviewDrop({
    param($s, $e)
    $t = $null
    foreach ($f in @([System.Windows.DataFormats]::UnicodeText, [System.Windows.DataFormats]::Text)) {
        if ($e.Data.GetDataPresent($f)) { $t = [string]$e.Data.GetData($f); break }
    }
    if ($t -and $t -match 'https?://') {
        $e.Handled = $true
        $ui.NavDownload.IsChecked = $true
        Paste-Text $t
        [void]$win.Activate()
    }
})

$ui.CancelBtn.Add_Click({
    $ui.StatusText.Text = 'Cancelando...'
    foreach ($r in @($script:running.Values)) { Cancel-Job $r }
    if ($script:dlRunning) {
        $sync.Cancel = $true
        $p = $sync.Proc
        if ($p) { try { Start-Process taskkill.exe -ArgumentList "/PID $($p.Id) /T /F" -WindowStyle Hidden } catch {} }
    }
})

$doSearch = {
    $q = $ui.MovieQuery.Text.Trim()
    if (-not $q -and $ui.CategoryBox.SelectedIndex -eq 7) { $ui.ResultsInfo.Text = 'Digite o nome do que você procura.'; return }
    $ui.SearchBtn.IsEnabled = $false
    $ui.ResultsInfo.Text = 'Buscando...'
    $ui.ResultsList.ItemsSource = $null
    Start-Bg $JobSearch @{ Query = $q; CatIndex = [Math]::Max(0, $ui.CategoryBox.SelectedIndex) }
}
$ui.SearchBtn.Add_Click($doSearch)
$ui.MovieQuery.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { & $doSearch } })
$ui.UrlBox.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return' -and $ui.DownloadBtn.IsEnabled) { $ui.DownloadBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) } })

$ui.ResultsList.Add_SelectionChanged({
    $it = $ui.ResultsList.SelectedItem
    if (-not $it) { return }
    $script:selectedId = $it.Id
    $script:det = $null
    $ui.DetTitle.Text = $it.Title
    $ui.DetInfo.Text = 'Carregando detalhes...'
    $ui.DetSubs.Text = ''
    $ui.DetDesc.Text = ''
    Update-DetButtons
    if ($it.Src -eq 'yt') {
        $vid = $it.Id.Substring(3)
        Handle-Msg @{
            T = 'details'; Id = $it.Id; Src = 'yt'; Title = $it.Title
            Info = "Blender Studio   •   Licença Creative Commons   •   $($it.Downloads)"
            Desc = 'Filme aberto produzido pela Blender Foundation e publicado no canal oficial da Blender no YouTube. Pode ser baixado e compartilhado livremente, dando crédito aos autores.'
            Video = "https://www.youtube.com/watch?v=$vid"; Torrent = $null; Subs = @(); Year = ''; Imdb = ''
        }
        return
    }
    Start-Bg $JobDetails @{ Id = $it.Id }
})

$ui.DetTorrentBtn.Add_Click({ $script:archiveWhat = 'torrent'; $script:archiveDet = $script:det; Start-Download $JobArchive @{ What = 'torrent'; Det = $script:det; Out = $script:Out; OS = $script:Os.Clone() } })
$ui.DetSubsBtn.Add_Click({ $script:archiveWhat = 'subs'; $script:archiveDet = $script:det; Start-Download $JobArchive @{ What = 'subs'; Det = $script:det; Out = $script:Out; OS = $script:Os.Clone() } })
$ui.DetVideoBtn.Add_Click({ $script:archiveWhat = 'video'; $script:archiveDet = $script:det; Start-Download $JobArchive @{ What = 'video'; Det = $script:det; Out = $script:Out; OS = $script:Os.Clone() } })
$ui.DetSiteBtn.Add_Click({
    if (-not $script:det) { return }
    if ($script:det.Src -eq 'yt') { Start-Process $script:det.Video } else { Start-Process "https://archive.org/details/$($script:det.Id)" }
})

$ui.UpdateToolsBtn.Add_Click({
    Set-Busy $true
    $ui.ToolsStatus.Text = '● Atualizando ferramentas...'
    $ui.ToolsStatus.Foreground = '#8E88AD'
    Start-Bg $JobTools @{ Deno = $true } 'tools'
})

$script:watchId = $null
$script:watchLink = $null
$doWatch = {
    $q = $ui.WatchQuery.Text.Trim()
    if (-not $q) { return }
    $ui.WatchSearchBtn.IsEnabled = $false
    $ui.WatchInfo.Text = 'Buscando...'
    $ui.WatchList.ItemsSource = $null
    Start-Bg $JobWatchSearch @{ Query = $q; Tmdb = $script:Tmdb }
}
$ui.WatchSearchBtn.Add_Click($doWatch)
$ui.WatchQuery.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { & $doWatch } })
$ui.JustWatchBtn.Add_Click({
    $q = $ui.WatchQuery.Text.Trim()
    Start-Process ('https://www.justwatch.com/br/busca?q=' + [Uri]::EscapeDataString($q))
})
$ui.WatchList.Add_SelectionChanged({
    $it = $ui.WatchList.SelectedItem
    if (-not $it) { return }
    $script:watchId = $it.Id
    $script:watchLink = $null
    $ui.WatchOpenBtn.IsEnabled = $false
    $ui.WatchTitle.Text = $it.Title
    $ui.WatchText.Text = 'Carregando...'
    $ui.WatchOverview.Text = ''
    Start-Bg $JobWatchDetails @{ Id = $it.Id; Tmdb = $script:Tmdb }
})
$ui.WatchOpenBtn.Add_Click({ if ($script:watchLink) { Start-Process $script:watchLink } })
$ui.TmdbSiteBtn.Add_Click({ Start-Process 'https://www.themoviedb.org/settings/api' })
$ui.TmdbSaveBtn.Add_Click({
    $script:Tmdb = $ui.TmdbKeyBox.Text.Trim()
    Save-Config
    $ui.TmdbSavedText.Text = '✔ Salvo'
})

$ui.OsSiteBtn.Add_Click({ Start-Process 'https://www.opensubtitles.com/pt-BR/consumers' })
$ui.OsSaveBtn.Add_Click({
    $script:Os.ApiKey = $ui.OsKeyBox.Text.Trim()
    $script:Os.User = $ui.OsUserBox.Text.Trim()
    $script:Os.Pass = $ui.OsPassBox.Password
    Save-Config
    $ui.OsSavedText.Text = if ($script:Os.ApiKey) { '✔ Salvo' } else { '✔ Salvo (sem chave de API a busca de legendas fica desligada)' }
})

$ui.CheckUpdateBtn.Add_Click({
    if (Offer-Update) { return }
    if ($script:Cfg.GhRepo) { Start-Bg $JobGhCheck @{ Repo = $script:Cfg.GhRepo; Manual = $true } }
    else { [void](Show-Msg "Nenhuma versão nova encontrada nas pastas Downloads e Área de Trabalho.`n`nVocê está usando a versão $AppVersion.") }
})
$ui.UpdateFileBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Escolha o arquivo da atualização'
    $dlg.Filter = 'Harry Downloads (*.zip;*.ps1)|*.zip;*.ps1'
    if ($dlg.ShowDialog($win)) {
        try {
            $pkg = Read-UpdatePackage $dlg.FileName
            if (-not $pkg.Script) { [void](Show-Msg 'Esse arquivo não contém o Harry Downloads.' 'Warning'); return }
            $v = if ($pkg.Version) { "$($pkg.Version)" } else { 'desconhecida' }
            if ((Show-Msg "Instalar a versão $v (você está usando a $AppVersion)? O programa vai fechar e abrir de novo sozinho." 'Question' 'YesNo') -eq 'Yes') {
                try { Apply-Update $pkg } catch { [void](Show-Msg "Não consegui instalar a atualização: $($_.Exception.Message)" 'Warning') }
            }
        } catch { [void](Show-Msg "Não consegui ler o arquivo: $($_.Exception.Message)" 'Warning') }
    }
})

$ui.UninstallBtn.Add_Click({
    if ((Show-Msg "Remover o Harry Downloads deste computador?`n`nOs atalhos e as ferramentas serão apagados. Seus arquivos baixados NÃO serão apagados." 'Question' 'YesNo') -ne 'Yes') { return }
    foreach ($lnk in @((Join-Path ([Environment]::GetFolderPath('Desktop')) "$AppName.lnk"), (Join-Path ([Environment]::GetFolderPath('Programs')) "$AppName.lnk"))) {
        Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue
    }
    Remove-Item -LiteralPath $AppDir -Recurse -Force -ErrorAction SilentlyContinue
    try { Set-Autostart $false } catch {}
    try { Set-ContextMenu $false } catch {}
    [void](Show-Msg 'Harry Downloads foi desinstalado.')
    Quit-App
})

$win.Add_Closing({
    param($s, $e)
    if (-not $script:quitting -and $script:Cfg.TrayClose -and -not $SelfTest) {
        $e.Cancel = $true
        [void]$win.Dispatcher.BeginInvoke([Action]{ Hide-ToTray })
        return
    }
    try { if ($script:trayIcon) { $script:trayIcon.Visible = $false; $script:trayIcon.Dispose() } } catch {}
    foreach ($r in @($script:running.Values)) { $p = $r.Sync.Proc; if ($p) { try { Start-Process taskkill.exe -ArgumentList "/PID $($p.Id) /T /F" -WindowStyle Hidden } catch {} } }
    try { if ($script:xsync) { $script:xsync.Cancel = $true; if ($script:xsync.XReq) { $script:xsync.XReq.Abort() } } } catch {}
    try { $script:HPlayerOn = $false; $ui.HPlayer.Close() } catch {}
    $p = $sync.Proc
    if ($p) { try { Start-Process taskkill.exe -ArgumentList "/PID $($p.Id) /T /F" -WindowStyle Hidden } catch {} }
    $timer.Stop()
    try { $ghTimer.Stop() } catch {}
    try { $toolsTimer.Stop() } catch {}
    try { $trayTimer.Stop(); $chanTimer.Stop() } catch {}
    try { Save-Queue } catch {}
})
$win.Add_Closed({ try { [System.Windows.Threading.Dispatcher]::CurrentDispatcher.BeginInvokeShutdown('Background') } catch {} })

# ---------- Sair de verdade ----------
$script:quitting = $false
function Quit-App {
    $script:quitting = $true
    try { $win.Close() } catch {}
}

# ---------- Ícone perto do relógio ----------
function Signal-Opened {
    # Avisa o "Harry Downloads.exe" para fechar a telinha "Abrindo..."
    try { $ev = [System.Threading.EventWaitHandle]::OpenExisting('HarryDownloads.Aberto'); [void]$ev.Set(); $ev.Dispose() } catch {}
}
function Show-Main {
    Signal-Opened
    try {
        if (-not $win.IsVisible) { $win.Show() }
        if ($win.WindowState -eq 'Minimized') { $win.WindowState = 'Normal' }
        [void]$win.Activate()
    } catch {}
}
function Ensure-Tray {
    if ($script:trayIcon) { $script:trayIcon.Visible = $true; return }
    $script:trayIcon = New-Object System.Windows.Forms.NotifyIcon
    $icoFile = @($IconPath, (Join-Path $AppDir 'HarryDownloads.ico')) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($icoFile) { $script:trayIcon.Icon = New-Object System.Drawing.Icon (New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($icoFile))) }
    else { $script:trayIcon.Icon = [System.Drawing.SystemIcons]::Information }
    $script:trayIcon.Text = 'Harry Downloads'
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    [void]$menu.Items.Add('Abrir o Harry Downloads', $null, { Show-Main })
    [void]$menu.Items.Add('Baixar o link copiado (vídeo)', $null, { Tray-Download 'video' })
    [void]$menu.Items.Add('Baixar o link copiado (MP3)', $null, { Tray-Download 'mp3' })
    [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
    [void]$menu.Items.Add('Sair', $null, { Quit-App })
    $script:trayIcon.ContextMenuStrip = $menu
    $script:trayIcon.Add_BalloonTipClicked({
        if ($script:trayOffer -and ((Get-Date) - $script:trayOffer.At).TotalSeconds -lt 60) { $o = $script:trayOffer; $script:trayOffer = $null; Quick-Download $o.Url $null }
        else { Show-Main }
    })
    $script:trayIcon.Add_MouseClick({ param($s, $e) if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { Show-Main } })
    $script:trayIcon.Visible = $true
}
function Get-UiFormat {
    $mode = if ($ui.OptVideo.IsChecked) { 'video' } elseif ($ui.OptMp3.IsChecked) { 'mp3' } else { 'm4a' }
    $q = @('', '1080', '720', '480', '360')[[Math]::Max(0, $ui.QualityBox.SelectedIndex)]
    $br = @('320', '192', '128')[[Math]::Max(0, $ui.BitrateBox.SelectedIndex)]
    return @{ Mode = $mode; Q = $q; Br = $br }
}
function Quick-Download([string]$url, [string]$mode) {
    if (-not $url) { return }
    $f = Get-UiFormat
    if (-not $mode) { $mode = $f.Mode }
    $site = Get-Site $url
    if ($site -eq 'Spotify' -or ($site -eq 'SoundCloud' -and $mode -eq 'video')) { $mode = 'mp3' }
    if (In-Queue $url $mode) { Show-Toast 'Harry Downloads' 'Esse link já está na fila.'; return }
    if (-not $script:toolsReady) { Show-Toast 'Harry Downloads' 'As ferramentas ainda estão sendo preparadas. O download começa logo em seguida.' }
    Add-QueueItem (New-QItem $url $mode $f.Q $f.Br $false $false $null $null $null $url)
    $tipo = if ($mode -eq 'video') { 'vídeo' } else { $mode.ToUpper() }
    $script:trayOffer = $null
    if ($script:trayIcon -and -not $win.IsVisible) { try { $script:trayIcon.ShowBalloonTip(4000, 'Download na fila', "Baixando como $tipo. Clique no ícone para acompanhar.", [System.Windows.Forms.ToolTipIcon]::Info) } catch {} }
}
function Tray-Download([string]$mode) {
    $t = ''
    try { $t = "$([Windows.Clipboard]::GetText())".Trim() } catch {}
    if ($t -notmatch '^https?://\S+$') { Show-Main; [void](Show-Msg 'Copie primeiro o link do vídeo ou da música (Ctrl+C) e tente de novo.'); return }
    $script:trayClip = $t
    Quick-Download $t $mode
}
function Hide-ToTray {
    Ensure-Tray
    try { $script:trayClip = "$([Windows.Clipboard]::GetText())".Trim() } catch { $script:trayClip = '' }
    $win.Hide()
    # Sempre avisa que o programa continua aberto, minimizado ao lado do relógio
    $script:trayOffer = $null
    $txt = 'Ele continua aberto, minimizado aqui ao lado do relógio.'
    $n = $script:running.Count + @($script:queue | Where-Object { $_.State -eq 'pending' }).Count
    if ($n -gt 0) { $txt += " Os downloads continuam ($n na fila)." }
    if ($script:sending) { $txt += ' O envio de arquivos continua.' }
    $txt += "`nClique no ícone para abrir. Para sair de vez: botão direito no ícone > Sair."
    try { $script:trayIcon.ShowBalloonTip(6000, 'O Harry Downloads ainda está aberto', $txt, [System.Windows.Forms.ToolTipIcon]::Info) } catch {}
}
$script:trayClip = ''
$script:trayOffer = $null
$trayTimer = New-Object System.Windows.Threading.DispatcherTimer
$trayTimer.Interval = [TimeSpan]::FromMilliseconds(1500)
$trayTimer.Add_Tick({
    if ($win.IsVisible -or -not $script:Cfg.ClipWatch -or -not $script:trayIcon) { return }
    $t = ''
    try { $t = "$([Windows.Clipboard]::GetText())".Trim() } catch { return }
    if (-not $t -or $t -eq $script:trayClip) { return }
    $script:trayClip = $t
    if ($t -notmatch '^https?://\S+$') { return }
    $site = Get-Site $t
    if ($site -eq 'Outro') { return }
    $f = Get-UiFormat
    $tipo = if ($site -eq 'Spotify' -or ($site -eq 'SoundCloud' -and $f.Mode -eq 'video')) { 'MP3' } elseif ($f.Mode -eq 'video') { 'vídeo' } else { $f.Mode.ToUpper() }
    $script:trayOffer = @{ Url = $t; At = Get-Date }
    try { $script:trayIcon.ShowBalloonTip(10000, "Link do $site copiado", "Clique aqui para baixar como $tipo.", [System.Windows.Forms.ToolTipIcon]::Info) } catch {}
})
$trayTimer.Start()

# ---------- Abrir junto com o Windows ----------
function Set-Autostart([bool]$on) {
    $lnk = Join-Path ([Environment]::GetFolderPath('Startup')) "$AppName.lnk"
    if (-not $on) { Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue; return }
    $exe = Join-Path $AppDir 'Harry Downloads.exe'
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($lnk)
    if (Test-Path -LiteralPath $exe) {
        $sc.TargetPath = $exe
        $sc.Arguments = '-Tray'
        $sc.IconLocation = "$exe,0"
    } else {
        $sc.TargetPath = Join-Path $env:SystemRoot 'System32\conhost.exe'
        $sc.Arguments = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File `"$(Join-Path $AppDir 'HarryDownloads.ps1')`" -Tray"
    }
    $sc.WorkingDirectory = $AppDir
    $sc.Description = $AppName
    $sc.Save()
}

# ---------- Canais seguidos ----------
$ChanPath = Join-Path $AppDir 'canais.json'
$ChanDir = Join-Path $AppDir 'canais'
$script:chans = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$script:chanBusy = $false
function Load-Channels {
    $script:chans.Clear()
    try {
        if (Test-Path -LiteralPath $ChanPath) {
            $arr = [IO.File]::ReadAllText($ChanPath, [Text.Encoding]::UTF8) | ConvertFrom-Json
            foreach ($c in @($arr)) { if ($c -and $c.Url) { $script:chans.Add($c) } }
        }
    } catch {}
    $ui.ChanList.ItemsSource = $script:chans
}
function Save-Channels {
    try {
        New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
        $json = ConvertTo-Json -InputObject @($script:chans) -Depth 4
        [IO.File]::WriteAllText($ChanPath, $json, [Text.Encoding]::UTF8)
    } catch {}
    try { $ui.ChanList.Items.Refresh() } catch {}
}
function Normalize-ChannelUrl([string]$u) {
    $u = $u.Trim()
    if ($u -match '^https?://(www\.|m\.)?youtube\.com/(@[^/?#]+|channel/[^/?#]+|c/[^/?#]+|user/[^/?#]+)/?$') { $u = $u.TrimEnd('/') + '/videos' }
    return $u
}
function Get-ChannelFolder($c) {
    $tipo = if ($c.Mode -eq 'mp3') { 'Músicas' } else { 'Vídeos' }
    $base = if ($script:Cfg.Organize) { Join-Path (Join-Path $script:Out $tipo) 'Canais' } else { Join-Path $script:Out 'Canais' }
    return (Join-Path $base (Clean "$($c.Nome)"))
}
function Count-ChannelDownload([string]$archive) {
    foreach ($c in $script:chans) {
        if ((Join-Path $ChanDir "$($c.Arquivo)") -eq $archive) { $c.Baixados = [int]$c.Baixados + 1; Save-Channels; return }
    }
}
function Start-ChannelCheck([object[]]$list, [switch]$Manual) {
    if ($script:chanBusy -or -not $script:toolsReady) { if ($Manual) { $ui.ChanInfo.Text = 'Espere: já estou verificando (ou as ferramentas ainda estão sendo preparadas).' }; return }
    $l = @($list | ForEach-Object { @{ Url = "$($_.Url)"; Archive = (Join-Path $ChanDir "$($_.Arquivo)") } })
    if ($l.Count -eq 0) { return }
    $script:chanBusy = $true
    $script:chanManual = [bool]$Manual
    if ($Manual) { $ui.ChanInfo.Text = "Verificando $($l.Count) canal(is)..." }
    Start-Bg $JobChannels @{ Op = 'check'; List = $l }
}
function Handle-Chan($m) {
    $script:chanBusy = $false
    if ($m.Error) { $ui.ChanInfo.Text = "⚠  $($m.Error)"; $ui.ChanAddBtn.IsEnabled = $true; return }
    if ($m.Op -eq 'add') {
        $ui.ChanAddBtn.IsEnabled = $true
        $r = @($m.Results)[0]
        if (-not $r -or -not $r.Ok) {
            $ui.ChanInfo.Text = "⚠  Não consegui seguir: $(if ($r) { $r.Msg } else { 'erro desconhecido' })"
            if ($script:pendingChan) { Remove-Item -LiteralPath (Join-Path $ChanDir $script:pendingChan.Arquivo) -Force -ErrorAction SilentlyContinue }
            $script:pendingChan = $null
            return
        }
        $c = $script:pendingChan
        $script:pendingChan = $null
        $c.Nome = $r.Name
        $c.Ultima = (Get-Date).ToString('dd/MM/yyyy HH:mm')
        $script:chans.Add($c)
        Save-Channels
        $ui.ChanUrl.Text = ''
        $ui.ChanInfo.Text = "✔  Seguindo ""$($r.Name)"". Os $($r.Count) vídeos mais recentes foram marcados como vistos; os próximos serão baixados sozinhos."
        return
    }
    $novos = 0; $erros = @()
    foreach ($r in @($m.Results)) {
        $c = $script:chans | Where-Object { "$($_.Url)" -eq $r.Url } | Select-Object -First 1
        if (-not $c) { continue }
        $c.Ultima = (Get-Date).ToString('dd/MM/yyyy HH:mm')
        $c.UltimaIso = (Get-Date).ToString('o')
        if (-not $r.Ok) { $erros += "$($c.Nome): $($r.Msg)"; continue }
        $mode = if ($c.Mode -eq 'mp3') { 'mp3' } else { 'video' }
        foreach ($v in @($r.New)) {
            if (In-Queue $v.Url $mode) { continue }
            $it = New-QItem $v.Url $mode '' '192' $false $false $null $null $null "📡 $($v.Title)"
            $it.Archive = Join-Path $ChanDir "$($c.Arquivo)"
            $it.Folder = Get-ChannelFolder $c
            Add-QueueItem $it
            $novos++
        }
    }
    Save-Channels
    $txt = if ($novos -gt 0) { "$novos vídeo(s) novo(s) entraram na fila de downloads." } else { '✔  Nenhum vídeo novo.' }
    if ($erros.Count -gt 0) { $txt += "`n⚠  " + ($erros -join "`n⚠  ") }
    $ui.ChanInfo.Text = $txt
    if ($novos -gt 0 -and -not $win.IsActive) { Show-Toast 'Canais seguidos' "$novos vídeo(s) novo(s) sendo baixado(s)." }
}
$ui.ChanAddBtn.Add_Click({
    if (-not $script:toolsReady) { $ui.ChanInfo.Text = 'Espere as ferramentas terminarem de ser preparadas.'; return }
    if ($script:chanBusy) { $ui.ChanInfo.Text = 'Espere a verificação atual terminar.'; return }
    $u = $ui.ChanUrl.Text.Trim()
    if ($u -notmatch '^https?://\S+$') { $ui.ChanInfo.Text = '⚠  Cole o link de um canal ou de uma playlist (começando com https://).'; return }
    $u = Normalize-ChannelUrl $u
    if ($script:chans | Where-Object { "$($_.Url)" -eq $u }) { $ui.ChanInfo.Text = 'Você já segue esse canal.'; return }
    $mode = if ($ui.ChanMode.SelectedIndex -eq 1) { 'mp3' } else { 'video' }
    $arq = ('{0}.txt' -f [guid]::NewGuid().ToString('N').Substring(0, 12))
    $script:pendingChan = [pscustomobject]@{ Url = $u; Nome = $u; Mode = $mode; Formato = $(if ($mode -eq 'mp3') { 'MP3' } else { 'Vídeo' }); Arquivo = $arq; Ultima = ''; UltimaIso = (Get-Date).ToString('o'); Baixados = 0; Adicionado = (Get-Date).ToString('dd/MM/yyyy') }
    $ui.ChanAddBtn.IsEnabled = $false
    $ui.ChanInfo.Text = 'Lendo o canal... (pode levar alguns segundos)'
    $script:chanBusy = $true
    Start-Bg $JobChannels @{ Op = 'add'; List = @(@{ Url = $u; Archive = (Join-Path $ChanDir $arq) }) }
})
$ui.ChanCheckBtn.Add_Click({
    if ($script:chans.Count -eq 0) { $ui.ChanInfo.Text = 'Você ainda não segue nenhum canal. Cole o link acima e clique em Seguir.'; return }
    $sel = @($ui.ChanList.SelectedItems)
    $list = if ($sel.Count -gt 0) { $sel } else { @($script:chans) }
    Start-ChannelCheck $list -Manual
})
$ui.ChanOpenBtn.Add_Click({
    $c = $ui.ChanList.SelectedItem
    $d = if ($c) { Get-ChannelFolder $c } elseif ($script:Cfg.Organize) { Join-Path $script:Out 'Vídeos\Canais' } else { Join-Path $script:Out 'Canais' }
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    Start-Process explorer.exe -ArgumentList "`"$d`""
})
$ui.ChanRemoveBtn.Add_Click({
    $c = $ui.ChanList.SelectedItem
    if (-not $c) { $ui.ChanInfo.Text = 'Clique primeiro em um canal da lista.'; return }
    if ((Show-Msg "Deixar de seguir ""$($c.Nome)""?`n`nOs vídeos já baixados continuam na pasta." 'Question' 'YesNo') -ne 'Yes') { return }
    Remove-Item -LiteralPath (Join-Path $ChanDir "$($c.Arquivo)") -Force -ErrorAction SilentlyContinue
    [void]$script:chans.Remove($c)
    Save-Channels
    $ui.ChanInfo.Text = 'Pronto, você deixou de seguir esse canal.'
})
$chanTimer = New-Object System.Windows.Threading.DispatcherTimer
$chanTimer.Interval = [TimeSpan]::FromMinutes(10)
$chanTimer.Add_Tick({
    if (-not $script:toolsReady -or $script:chanBusy -or $script:chans.Count -eq 0) { return }
    $due = @($script:chans | Where-Object {
        $t = [datetime]::MinValue
        try { if ($_.UltimaIso) { $t = [datetime]::Parse("$($_.UltimaIso)") } } catch {}
        ((Get-Date) - $t).TotalHours -ge 6
    })
    if ($due.Count -gt 0) { Start-ChannelCheck $due }
})
$chanTimer.Start()

# ---------- Histórico: busca, filtro e player ----------
function Test-HistItem($h) {
    $f = $ui.HistFilter.SelectedIndex
    $mode = "$($h.Mode)"
    if ($f -eq 1 -and $mode -ne 'video') { return $false }
    if ($f -eq 2 -and $mode -notin @('mp3', 'm4a')) { return $false }
    if ($f -eq 3 -and $mode -ne 'archive') { return $false }
    if ($f -eq 4 -and $mode -ne 'livro') { return $false }
    $q = $ui.HistSearch.Text.Trim()
    if ($q) {
        $hay = "$($h.Titulo) $($h.Tipo) $($h.Url)"
        if ($hay.IndexOf($q, [StringComparison]::OrdinalIgnoreCase) -lt 0) { return $false }
    }
    return $true
}
function Update-HistFilter {
    $ui.HistSearchHint.Visibility = if ($ui.HistSearch.Text) { 'Collapsed' } else { 'Visible' }
    try {
        $view = [System.Windows.Data.CollectionViewSource]::GetDefaultView($script:hist)
        if (-not $ui.HistSearch.Text.Trim() -and $ui.HistFilter.SelectedIndex -le 0) { $view.Filter = $null }
        else { $view.Filter = [Predicate[object]]{ param($o) Test-HistItem $o } }
        $view.Refresh()
    } catch { Write-LogFile "Filtro do histórico: $($_.Exception.Message)" }
}
$ui.HistSearch.Add_TextChanged({ Update-HistFilter })
$ui.HistFilter.Add_SelectionChanged({ Update-HistFilter })

$script:HPlayerOn = $false
$script:hpDrag = $false
function Play-Here($h) {
    $f = "$($h.Arquivo)"
    if (-not $f -or -not (Test-Path -LiteralPath $f)) { [void](Show-Msg 'Não encontrei o arquivo. Ele pode ter sido movido ou apagado.' 'Warning'); return }
    $ext = [IO.Path]::GetExtension($f).ToLowerInvariant()
    $video = @('.mp4', '.m4v', '.mov', '.wmv', '.avi')
    $audio = @('.mp3', '.m4a', '.aac', '.wav', '.wma')
    if ($ext -notin ($video + $audio)) {
        [void](Show-Msg "Esse tipo de arquivo ($ext) não toca aqui dentro. Vou abrir no player do Windows.")
        Start-Process -FilePath $f
        return
    }
    try { if ($script:playing) { $ui.Player.Pause(); $script:playing = $false; Set-Btn $ui.TutPlayBtn 0xE768 'Continuar' } } catch {}
    $ui.HVideoBox.Visibility = if ($ext -in $video) { 'Visible' } else { 'Collapsed' }
    $ui.HPlayerCard.Visibility = 'Visible'
    $ui.HPTitle.Text = "$($h.Titulo)"
    $ui.HPSlider.Value = 0
    $ui.HPlayer.Source = [Uri]$f
    $ui.HPlayer.Play()
    $script:HPlayerOn = $true
    $ui.HPPauseBtn.Content = [string][char]0xE769
}
$ui.HPlayBtn.Add_Click({ $h = Get-HistSel; if ($h) { Play-Here $h } })
$ui.HPPauseBtn.Add_Click({
    if (-not $ui.HPlayer.Source) { return }
    if ($script:HPlayerOn) { $ui.HPlayer.Pause(); $script:HPlayerOn = $false; $ui.HPPauseBtn.Content = [string][char]0xE768 }
    else { $ui.HPlayer.Play(); $script:HPlayerOn = $true; $ui.HPPauseBtn.Content = [string][char]0xE769 }
})
$ui.HPCloseBtn.Add_Click({
    try { $ui.HPlayer.Stop(); $ui.HPlayer.Close(); $ui.HPlayer.Source = $null } catch {}
    $script:HPlayerOn = $false
    $ui.HPlayerCard.Visibility = 'Collapsed'
})
$ui.HPlayer.Add_MediaEnded({ $ui.HPlayer.Stop(); $script:HPlayerOn = $false; $ui.HPPauseBtn.Content = [string][char]0xE768 })
$ui.HPlayer.Add_MediaFailed({ param($s, $e) $script:HPlayerOn = $false; [void](Show-Msg "Não consegui tocar esse arquivo aqui dentro ($($e.ErrorException.Message)). Use Abrir arquivo." 'Warning') })
$ui.HPSlider.Add_PreviewMouseDown({ $script:hpDrag = $true })
$ui.HPSlider.Add_PreviewMouseUp({ $script:hpDrag = $false; try { $ui.HPlayer.Position = [TimeSpan]::FromSeconds($ui.HPSlider.Value) } catch {} })
$hpTimer = New-Object System.Windows.Threading.DispatcherTimer
$hpTimer.Interval = [TimeSpan]::FromMilliseconds(250)
$hpTimer.Add_Tick({
    try {
        if ($ui.HPlayerCard.Visibility -ne 'Visible' -or -not $ui.HPlayer.Source) { return }
        if ($ui.HPlayer.NaturalDuration.HasTimeSpan) {
            $tot = $ui.HPlayer.NaturalDuration.TimeSpan.TotalSeconds
            $ui.HPSlider.Maximum = [Math]::Max(1, $tot)
            if (-not $script:hpDrag) { $ui.HPSlider.Value = $ui.HPlayer.Position.TotalSeconds }
            $ui.HPTime.Text = (Format-Time $ui.HPSlider.Value) + ' / ' + (Format-Time $tot)
        }
    } catch {}
})
$hpTimer.Start()

# ---------- Configurações novas ----------
$ui.ParallelBox.SelectedIndex = [Math]::Min(2, [Math]::Max(0, [int]$script:Cfg.Parallel - 1))
$ui.ParallelBox.Add_SelectionChanged({ $script:Cfg.Parallel = [Math]::Max(0, $ui.ParallelBox.SelectedIndex) + 1; Save-Config; Pump-Queue })
$ui.OrganizeChk.IsChecked = [bool]$script:Cfg.Organize
$ui.OrganizeChk.Add_Click({ $script:Cfg.Organize = [bool]$ui.OrganizeChk.IsChecked; Save-Config })
$ui.DupChk.IsChecked = [bool]$script:Cfg.DupCheck
$ui.DupChk.Add_Click({ $script:Cfg.DupCheck = [bool]$ui.DupChk.IsChecked; Save-Config })
$accKeys = @($Accents.Keys)
$accNames = @{ roxo = 'Roxo'; azul = 'Azul'; verde = 'Verde'; vermelho = 'Vermelho'; laranja = 'Laranja'; rosa = 'Rosa' }
$ui.AccentBox.ItemsSource = @($accKeys | ForEach-Object { [pscustomobject]@{ Nome = $accNames[$_]; Cor = $Accents[$_].Acc } })
$ui.AccentBox.SelectedIndex = [Math]::Max(0, [array]::IndexOf($accKeys, "$($script:Cfg.Accent)"))
$ui.AccentBox.Add_SelectionChanged({ $script:Cfg.Accent = $accKeys[[Math]::Max(0, $ui.AccentBox.SelectedIndex)]; Apply-Theme; Save-Config })
$ui.TrayChk.IsChecked = [bool]$script:Cfg.TrayClose
$ui.TrayChk.Add_Click({
    $script:Cfg.TrayClose = [bool]$ui.TrayChk.IsChecked; Save-Config
    if ($script:Cfg.TrayClose) { Ensure-Tray } elseif ($script:trayIcon -and -not $script:Cfg.Notify) { $script:trayIcon.Visible = $false }
})
$ui.AutostartChk.IsChecked = [bool]$script:Cfg.Autostart
$ui.AutostartChk.Add_Click({
    $on = [bool]$ui.AutostartChk.IsChecked
    try { Set-Autostart $on; $script:Cfg.Autostart = $on; Save-Config }
    catch { $ui.AutostartChk.IsChecked = -not $on; [void](Show-Msg "Não consegui mudar isso: $($_.Exception.Message)" 'Warning') }
})

# ---------- Enviar arquivos ----------
$SentPath = Join-Path $AppDir 'enviados.json'
$script:sendFiles = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$script:sentList = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$script:xsync = $null
$ui.SendList.ItemsSource = $script:sendFiles
$ui.SendHist.ItemsSource = $script:sentList
function Get-PathSize([string]$pth) {
    if (Test-Path -LiteralPath $pth -PathType Container) {
        $m = Get-ChildItem -LiteralPath $pth -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum
        return [double]$m.Sum
    }
    return [double](Get-Item -LiteralPath $pth).Length
}
function Update-SendTotal {
    $n = $script:sendFiles.Count
    if ($n -eq 0) { $ui.SendTotal.Text = 'Nenhum arquivo escolhido.'; return }
    $tot = ($script:sendFiles | Measure-Object -Property Size -Sum).Sum
    $extra = if ($n -gt 1 -or ($script:sendFiles | Where-Object { $_.Pasta })) { ' (vão juntos num arquivo .zip)' } else { '' }
    $ui.SendTotal.Text = "$n item(ns) • $(Format-Size $tot) no total$extra"
}
function Add-SendPaths([string[]]$paths) {
    foreach ($pth in $paths) {
        if (-not $pth -or -not (Test-Path -LiteralPath $pth)) { continue }
        if ($script:sendFiles | Where-Object { $_.Path -eq $pth }) { continue }
        $pasta = Test-Path -LiteralPath $pth -PathType Container
        $sz = Get-PathSize $pth
        $icone = if ($pasta) { [string][char]0xE838 } else { [string][char]0xE7C3 }
        $script:sendFiles.Add([pscustomobject]@{ Path = $pth; Pasta = $pasta; Size = $sz; Ico = $icone; Texto = "$([IO.Path]::GetFileName($pth.TrimEnd('\')))   ($(Format-Size $sz))" })
    }
    Update-SendTotal
    $ui.SendResult.Visibility = 'Collapsed'
}
function Load-Sent {
    $script:sentList.Clear()
    try {
        if (Test-Path -LiteralPath $SentPath) {
            foreach ($x in @([IO.File]::ReadAllText($SentPath, [Text.Encoding]::UTF8) | ConvertFrom-Json)) { if ($x -and $x.Link) { $script:sentList.Add($x) } }
        }
    } catch {}
}
function Save-Sent {
    try {
        New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
        [IO.File]::WriteAllText($SentPath, (ConvertTo-Json -InputObject @($script:sentList) -Depth 3), [Text.Encoding]::UTF8)
    } catch {}
}
function Set-SendBusy([bool]$b) {
    $script:sending = $b
    $ui.SendBtn.IsEnabled = -not $b
    $ui.SendAddFilesBtn.IsEnabled = -not $b; $ui.SendAddFolderBtn.IsEnabled = -not $b
    $ui.SendRemoveBtn.IsEnabled = -not $b; $ui.SendClearBtn.IsEnabled = -not $b
    $ui.SendCancelBtn.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    $ui.SendProgress.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
}
function Format-Eta([double]$sec) {
    if ($sec -lt 0) { return '' }
    if ($sec -lt 60) { return "$([int]$sec) s" }
    if ($sec -lt 3600) { return "$([int]($sec / 60)) min" }
    return ('{0:N1} h' -f ($sec / 3600))
}
function Handle-XProg($m) {
    if ($m.V -lt 0) { $ui.SendProgress.IsIndeterminate = $true; $ui.SendStatus.Text = $m.S; return }
    $ui.SendProgress.IsIndeterminate = $false
    $ui.SendProgress.Value = $m.V
    if ($m.Total) {
        $txt = "$($m.S)  $([Math]::Round($m.V))% • $(Format-Size $m.Sent) de $(Format-Size $m.Total)"
        if ($m.Speed -gt 0) { $txt += " • $(Format-Size $m.Speed)/s" }
        $eta = Format-Eta $m.Eta
        if ($eta -and $m.V -lt 100) { $txt += " • falta(m) cerca de $eta" }
        if ($m.V -ge 100) { $txt = $m.S }
        $ui.SendStatus.Text = $txt
    } else { $ui.SendStatus.Text = $m.S }
}
function Get-SendExpiry([string]$time) {
    switch ($time) {
        '72h' { return (Get-Date).AddHours(72).ToString('dd/MM/yyyy HH:mm') }
        '24h' { return (Get-Date).AddHours(24).ToString('dd/MM/yyyy HH:mm') }
        '12h' { return (Get-Date).AddHours(12).ToString('dd/MM/yyyy HH:mm') }
        '1h' { return (Get-Date).AddHours(1).ToString('dd/MM/yyyy HH:mm') }
        default { return 'Sem prazo fixo' }
    }
}
function Handle-XDone($m) {
    Set-SendBusy $false
    if (-not $m.Ok) {
        $ui.SendStatus.Text = if ($m.Cancel) { 'Envio cancelado.' } else { "⚠  $($m.Msg)" }
        if (-not $m.Cancel -and -not $win.IsActive) { Show-Toast 'Envio não concluído' "$($m.Msg)" }
        return
    }
    $exp = Get-SendExpiry "$($m.Time)"
    $item = [pscustomobject]@{ Data = (Get-Date).ToString('dd/MM/yyyy HH:mm'); Nome = "$($m.Name)"; Tamanho = (Format-Size $m.Size); Expira = $exp; Link = "$($m.Link)"; Mensagem = $ui.SendMsg.Text.Trim(); Servico = "$($m.Service)" }
    $script:sentList.Insert(0, $item)
    Save-Sent
    $script:lastSent = $item
    $ui.SendLink.Text = $item.Link
    $ui.SendLinkInfo.Text = if ($exp -eq 'Sem prazo fixo') { "$($item.Nome) ($($item.Tamanho)). O link fica no ar enquanto as pessoas continuarem baixando; sai do ar se ficar muito tempo sem downloads." } else { "$($item.Nome) ($($item.Tamanho)). O link funciona até $exp." }
    if ($m.Aviso) { $ui.SendLinkInfo.Text += "`n⚠  $($m.Aviso)" }
    $ui.SendResult.Visibility = 'Visible'
    $ui.SendStatus.Text = '✔  Enviado!'
    try { [Windows.Clipboard]::SetText($item.Link); $ui.SendStatus.Text = '✔  Enviado! O link já foi copiado: é só colar (Ctrl+V) onde quiser.' } catch {}
    $script:sendFiles.Clear(); Update-SendTotal
    if (-not $win.IsActive) { Show-Toast 'Envio concluído' "O link de $($item.Nome) foi copiado." }
}
function Start-Transfer([string[]]$paths, [string]$service, [string]$time, [string]$zipName) {
    $script:xsync = [hashtable]::Synchronized(@{ Queue = $sync.Queue; Cancel = $false; XReq = $null; Proc = $null; HasFF = $sync.HasFF })
    Set-SendBusy $true
    $ui.SendProgress.Value = 0
    $ui.SendStatus.Text = 'Começando o envio...'
    $ui.SendResult.Visibility = 'Collapsed'
    Start-Bg $JobTransfer @{ sync = $script:xsync; Paths = $paths; Service = $service; Time = $time; ZipName = $zipName } 'xfer'
}
function Get-SendShareText($it) {
    $t = ''
    if ($it.Mensagem) { $t += "$($it.Mensagem)`n`n" }
    $t += "Baixe aqui: $($it.Link)`n($($it.Nome), $($it.Tamanho)"
    if ($it.Expira -and $it.Expira -ne 'Sem prazo fixo') { $t += "; disponível até $($it.Expira)" }
    $t += ")`n`nEnviado com o Harry Downloads"
    return $t
}
$ui.SendAddFilesBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Multiselect = $true
    $dlg.Title = 'Escolha os arquivos para enviar'
    if ($dlg.ShowDialog($win)) { Add-SendPaths $dlg.FileNames }
})
$ui.SendAddFolderBtn.Add_Click({
    $fb = New-Object System.Windows.Forms.FolderBrowserDialog
    $fb.Description = 'Escolha a pasta para enviar (ela vai inteira, num arquivo .zip)'
    if ($fb.ShowDialog() -eq 'OK') { Add-SendPaths @($fb.SelectedPath) }
})
$ui.SendDrop.Add_DragOver({ param($s, $e) if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) { $e.Effects = 'Copy' } else { $e.Effects = 'None' }; $e.Handled = $true })
$ui.SendDrop.Add_Drop({ param($s, $e) if ($script:sending) { return }; $f = $e.Data.GetData([Windows.DataFormats]::FileDrop); if ($f) { Add-SendPaths ([string[]]$f) } })
$ui.SendRemoveBtn.Add_Click({ $x = $ui.SendList.SelectedItem; if ($x) { [void]$script:sendFiles.Remove($x); Update-SendTotal } })
$ui.SendClearBtn.Add_Click({ $script:sendFiles.Clear(); Update-SendTotal })
$ui.SendBtn.Add_Click({
    if ($script:sendFiles.Count -eq 0) { $ui.SendStatus.Text = 'Escolha primeiro os arquivos (ou arraste para o quadro acima).'; return }
    $opt = @(@('gofile', ''), @('tempsh', '72h'), @('tmpfiles', '1h'))[[Math]::Max(0, [Math]::Min(2, $ui.SendTime.SelectedIndex))]
    $tot = ($script:sendFiles | Measure-Object -Property Size -Sum).Sum
    $lim = switch ($opt[0]) { 'tempsh' { 2GB } 'tmpfiles' { 100MB } default { 0 } }
    if ($lim -and $tot -gt $lim) {
        [void](Show-Msg "Os arquivos somam $(Format-Size $tot), mais que o limite dessa opção ($(Format-Size $lim)).`n`nEscolha a opção ""Sem prazo fixo"", que não tem limite de tamanho." 'Warning')
        return
    }
    $nome = $ui.SendMsg.Text.Trim()
    if ($nome.Length -gt 60) { $nome = $nome.Substring(0, 60) }
    if (-not $nome) { $nome = 'Arquivos ' + (Get-Date).ToString('yyyy-MM-dd HHmm') }
    Start-Transfer @($script:sendFiles | ForEach-Object { $_.Path }) $opt[0] $opt[1] $nome
})
$ui.SendCancelBtn.Add_Click({
    if (-not $script:xsync) { return }
    $script:xsync.Cancel = $true
    $ui.SendStatus.Text = 'Cancelando...'
    try { if ($script:xsync.XReq) { $script:xsync.XReq.Abort() } } catch {}
    try { if ($script:xsync.Proc) { $script:xsync.Proc.Kill() } } catch {}
})
$ui.SendCopyBtn.Add_Click({ try { [Windows.Clipboard]::SetText($ui.SendLink.Text); $ui.SendStatus.Text = 'Link copiado.' } catch {} })
$ui.SendOpenBtn.Add_Click({ if ($ui.SendLink.Text) { Start-Process $ui.SendLink.Text } })
$ui.SendMailBtn.Add_Click({
    $it = $script:lastSent; if (-not $it) { return }
    $assunto = if ($it.Mensagem) { $it.Mensagem } else { "Arquivo para você: $($it.Nome)" }
    $u = 'mailto:?subject=' + [Uri]::EscapeDataString($assunto) + '&body=' + [Uri]::EscapeDataString((Get-SendShareText $it))
    try { Start-Process $u } catch { [void](Show-Msg 'Não encontrei um programa de e-mail neste computador. Use Copiar link e cole no seu e-mail.' 'Warning') }
})
$ui.SendWhatsBtn.Add_Click({
    $it = $script:lastSent; if (-not $it) { return }
    Start-Process ('https://wa.me/?text=' + [Uri]::EscapeDataString((Get-SendShareText $it)))
})
$ui.SendHCopyBtn.Add_Click({ $x = $ui.SendHist.SelectedItem; if ($x) { try { [Windows.Clipboard]::SetText("$($x.Link)"); $ui.SendStatus.Text = 'Link copiado.' } catch {} } })
$ui.SendHOpenBtn.Add_Click({ $x = $ui.SendHist.SelectedItem; if ($x) { Start-Process "$($x.Link)" } })
$ui.SendHist.Add_MouseDoubleClick({ $x = $ui.SendHist.SelectedItem; if ($x) { try { [Windows.Clipboard]::SetText("$($x.Link)"); $ui.SendStatus.Text = 'Link copiado.' } catch {} } })
$ui.SendHRemoveBtn.Add_Click({ $x = $ui.SendHist.SelectedItem; if ($x) { [void]$script:sentList.Remove($x); Save-Sent } })
Load-Sent

# ---------- Relatar erro no GitHub ----------
function Hide-Personal([string]$t) {
    if ($env:USERPROFILE) { $t = $t.Replace($env:USERPROFILE, '%USERPROFILE%') }
    if ($env:USERNAME) { $t = $t -replace [regex]::Escape($env:USERNAME), '<usuario>' }
    if ($env:COMPUTERNAME) { $t = $t -replace [regex]::Escape($env:COMPUTERNAME), '<computador>' }
    return $t
}
function Get-GitHubReportUrl {
    $L = Get-ReportLines
    $i = $L.IndexOf('--- Registro (últimas 500 linhas) ---')
    $cab = if ($i -gt 0) { $L.GetRange(0, $i) } else { $L }
    $reg = if ($i -gt 0) { @($L.GetRange($i + 1, $L.Count - $i - 1) | Select-Object -Last 40) } else { @() }
    $txt = "**O que aconteceu:**`n(escreva aqui o que você estava fazendo e o que deu errado)`n`n**Detalhes técnicos (gerados pelo programa):**`n``````n" + (($cab | Where-Object { $_ -notmatch '^Pasta de downloads' }) -join "`n") + "`n--- Registro (últimas linhas) ---`n" + ($reg -join "`n") + "`n``````"
    $txt = Hide-Personal $txt
    # sem os endereços que a pessoa baixou
    $txt = $txt -replace 'https?://[^\s''"<>]+', '<link>'
    if ($txt.Length -gt 6000) { $txt = $txt.Substring(0, 6000) + "`n``````" }
    $titulo = "Erro no Harry Downloads $AppVersion"
    return "https://github.com/$($script:Cfg.GhRepo)/issues/new?title=" + [Uri]::EscapeDataString($titulo) + '&body=' + [Uri]::EscapeDataString($txt)
}
function Report-GitHub {
    $ok = Show-Msg "Vou abrir o GitHub com um relato de erro já preenchido com os detalhes técnicos (sem seu nome de usuário, nome do computador nem os links que você baixou).`n`n1. Escreva no começo o que aconteceu.`n2. Confira o texto.`n3. Clique em ""Create"" (ou ""Submit new issue"").`n`nÉ preciso entrar numa conta gratuita do GitHub. Continuar?" 'Question' 'YesNo'
    if ($ok -ne 'Yes') { return }
    try { Start-Process (Get-GitHubReportUrl) } catch { [void](Show-Msg "Não consegui abrir o navegador: $($_.Exception.Message)" 'Warning') }
}
$ui.GhReportBtn.Add_Click({ Report-GitHub })
$ui.GhReport2Btn.Add_Click({ Report-GitHub })

# ---------- Usar no Canva ----------
$CanvaOk = @('.jpg', '.jpeg', '.png', '.heic', '.webp', '.svg', '.gif', '.mp4', '.mov', '.webm', '.mkv', '.mpeg', '.mpg', '.mp3', '.m4a', '.wav', '.ogg', '.pdf')
$JobConvert = @'
try {
    Ensure-Tools
    if (-not (Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe'))) { throw 'O FFmpeg não está disponível.' }
    Send @{ T = 'prog'; S = "Convertendo para o Canva: $([IO.Path]::GetFileName($Src))..."; V = -1 }
    $a = if ($Kind -eq 'audio') { @('-y', '-i', $Src, '-vn', '-c:a', 'libmp3lame', '-b:a', '192k', $Dst) } else { @('-y', '-i', $Src, '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '21', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', $Dst) }
    $code = Run-Ffmpeg $a
    if ($code -ne 0 -or -not (Test-Path -LiteralPath $Dst)) { throw 'Não consegui converter o arquivo.' }
    Send @{ T = 'canva'; Ok = $true; File = $Dst }
} catch { Send @{ T = 'canva'; Ok = $false; Msg = $_.Exception.Message } }
'@
function Open-InCanva([string]$f) {
    try { Start-Process 'https://www.canva.com/' } catch {}
    try { Start-Process explorer.exe -ArgumentList "/select,`"$f`"" } catch {}
    try {
        $col = New-Object System.Collections.Specialized.StringCollection
        [void]$col.Add($f)
        [Windows.Clipboard]::SetFileDropList($col)
    } catch {}
    $ui.StatusText.Text = "Canva aberto: arraste $([IO.Path]::GetFileName($f)) da pasta para a página do Canva (ou clique em Uploads)."
    if (-not $script:Cfg.CanvaTip) {
        $script:Cfg.CanvaTip = $true; try { Save-Config } catch {}
        [void](Show-Msg "Abri o Canva no navegador e a pasta com o arquivo já selecionado.`n`nPara usar no seu design: arraste o arquivo da pasta para a página do Canva. Também dá para clicar em Uploads, no Canva, e escolher o arquivo.`n`n(Se você entrar no Canva pela primeira vez, faça o login antes.)")
    }
}
function Use-InCanva($h) {
    $f = "$($h.Arquivo)"
    if (-not $f -or -not (Test-Path -LiteralPath $f)) { [void](Show-Msg 'Não encontrei o arquivo. Ele pode ter sido movido ou apagado.' 'Warning'); return }
    $ext = [IO.Path]::GetExtension($f).ToLowerInvariant()
    if ($ext -in $CanvaOk) { Open-InCanva $f; return }
    $audio = @('.opus', '.flac', '.aac', '.wma', '.oga', '.m4b')
    $kind = if ($ext -in $audio) { 'audio' } else { 'video' }
    $novo = [IO.Path]::ChangeExtension($f, $(if ($kind -eq 'audio') { '.mp3' } else { '.mp4' }))
    if (Test-Path -LiteralPath $novo) { Open-InCanva $novo; return }
    if ((Show-Msg "O Canva não aceita arquivos $ext. Posso criar uma cópia em $([IO.Path]::GetExtension($novo).ToUpper().TrimStart('.')) ao lado do original e abrir no Canva. Continuar?" 'Question' 'YesNo') -ne 'Yes') { return }
    $ui.HCanvaBtn.IsEnabled = $false
    Start-Bg $JobConvert @{ Src = $f; Dst = $novo; Kind = $kind }
}
function Handle-Canva($m) {
    $ui.HCanvaBtn.IsEnabled = $true
    $ui.Progress.IsIndeterminate = $false
    if ($m.Ok) { Open-InCanva $m.File } else { $ui.StatusText.Text = "⚠  $($m.Msg)"; [void](Show-Msg $m.Msg 'Warning') }
}
$ui.HCanvaBtn.Add_Click({ $h = Get-HistSel; if ($h) { Use-InCanva $h } })

# ---------- Enviar arquivos: prévia ----------
$JobThumb = @'
try {
    $out = Join-Path $env:TEMP ('harry-previa-' + [guid]::NewGuid().ToString('N').Substring(0, 8) + '.jpg')
    $code = Run-Ffmpeg @('-y', '-ss', '1', '-i', $Src, '-frames:v', '1', '-vf', 'scale=340:-2', $out)
    if ($code -ne 0 -or -not (Test-Path -LiteralPath $out)) { $code = Run-Ffmpeg @('-y', '-i', $Src, '-frames:v', '1', '-vf', 'scale=340:-2', $out) }
    Send @{ T = 'thumb'; Src = $Src; File = $(if (Test-Path -LiteralPath $out) { $out } else { '' }) }
} catch { Send @{ T = 'thumb'; Src = $Src; File = '' } }
'@
function Set-SendThumbImage([string]$f) {
    try {
        $bi = New-Object System.Windows.Media.Imaging.BitmapImage
        $bi.BeginInit()
        $bi.CacheOption = 'OnLoad'
        $bi.DecodePixelWidth = 340
        $bi.UriSource = [Uri]$f
        $bi.EndInit()
        $bi.Freeze()
        $ui.SendThumb.Source = $bi
        $ui.SendThumbText.Text = ''
    } catch { $ui.SendThumb.Source = $null; $ui.SendThumbText.Text = 'Sem prévia' }
}
function Update-SendThumb {
    $x = $ui.SendList.SelectedItem
    $ui.SendThumb.Source = $null
    if (-not $x) { $ui.SendThumbText.Text = "Clique num item`npara ver a prévia"; return }
    if ($x.Pasta) { Set-IconText $ui.SendThumbText 0xE838 'Pasta' 30; return }
    $ext = [IO.Path]::GetExtension($x.Path).ToLowerInvariant()
    if ($ext -in @('.jpg', '.jpeg', '.png', '.bmp', '.gif', '.tif', '.tiff', '.ico', '.webp', '.heic')) { $ui.SendThumbText.Text = '...'; Set-SendThumbImage $x.Path; return }
    if ($ext -in @('.mp4', '.mov', '.mkv', '.webm', '.avi', '.wmv', '.m4v', '.mpg', '.mpeg', '.flv') -and (Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe'))) {
        $ui.SendThumbText.Text = 'Gerando prévia...'
        Start-Bg $JobThumb @{ Src = $x.Path }
        return
    }
    Set-IconText $ui.SendThumbText 0xE7C3 $ext.TrimStart('.').ToUpper() 30
}
$ui.SendList.Add_SelectionChanged({ Update-SendThumb })

# ---------- Fila salva ----------
$QueuePath = Join-Path $AppDir 'fila.json'
$script:queueDirty = $false
function Save-Queue {
    $script:queueDirty = $false
    if ($SelfTest -and -not $env:HARRY_QUEUETEST) { return }
    try {
        $itens = @($script:queue | Where-Object { $_.State -in @('pending', 'running') } | ForEach-Object {
            [ordered]@{ Url = $_.Url; Mode = $_.Mode; Quality = $_.Quality; Bitrate = $_.Bitrate; Playlist = $_.Playlist; Subs = $_.Subs
                        Items = $_.Items; ClipStart = $_.ClipStart; ClipEnd = $_.ClipEnd; Title = $_.Title; Archive = $_.Archive; Folder = $_.Folder; Thumb = $_.Thumb }
        })
        if ($itens.Count -eq 0) { Remove-Item -LiteralPath $QueuePath -Force -ErrorAction SilentlyContinue; return }
        New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
        [IO.File]::WriteAllText($QueuePath, (ConvertTo-Json -InputObject $itens -Depth 3), [Text.Encoding]::UTF8)
    } catch {}
}
function Restore-Queue {
    if (-not (Test-Path -LiteralPath $QueuePath)) { return 0 }
    $n = 0
    try {
        foreach ($x in @([IO.File]::ReadAllText($QueuePath, [Text.Encoding]::UTF8) | ConvertFrom-Json)) {
            if (-not $x -or -not $x.Url) { continue }
            $it = New-QItem "$($x.Url)" "$($x.Mode)" "$($x.Quality)" "$($x.Bitrate)" ([bool]$x.Playlist) ([bool]$x.Subs) $(if ($x.Items) { "$($x.Items)" } else { $null }) $(if ($x.ClipStart) { "$($x.ClipStart)" } else { $null }) $(if ($x.ClipEnd) { "$($x.ClipEnd)" } else { $null }) "$($x.Title)"
            if ($x.Archive) { $it.Archive = "$($x.Archive)" }
            if ($x.Folder) { $it.Folder = "$($x.Folder)" }
            if ($x.Thumb) { $it.Thumb = "$($x.Thumb)" }
            $it.Status = 'Retomado: aguardando'
            $script:queue.Add($it)
            $n++
        }
    } catch { Write-LogFile "Não consegui retomar a fila: $($_.Exception.Message)" }
    if ($n -gt 0) {
        $ui.QueueCard.Visibility = 'Visible'
        $ui.StatusText.Text = "↻  $n download(s) da última vez voltaram para a fila e vão continuar de onde pararam."
        Write-LogFile "Fila retomada: $n item(ns)."
    }
    return $n
}
$script:queue.Add_CollectionChanged({ $script:queueDirty = $true })
$queueSaveTimer = New-Object System.Windows.Threading.DispatcherTimer
$queueSaveTimer.Interval = [TimeSpan]::FromSeconds(2)
$queueSaveTimer.Add_Tick({ if ($script:queueDirty) { Save-Queue } })
$queueSaveTimer.Start()

# ---------- Perfis de um clique ----------
function Apply-Profile([string]$nome) {
    switch ($nome) {
        'carro' { $ui.OptMp3.IsChecked = $true; $ui.BitrateBox.SelectedIndex = 0; $txt = 'Música para o carro (MP3 320 kbps)' }
        'podcast' { $ui.OptMp3.IsChecked = $true; $ui.BitrateBox.SelectedIndex = 2; $txt = 'Podcast leve (MP3 128 kbps)' }
        'whats' { $ui.OptVideo.IsChecked = $true; $ui.QualityBox.SelectedIndex = 3; $txt = 'Vídeo para WhatsApp (MP4 480p)' }
        default { $ui.OptVideo.IsChecked = $true; $ui.QualityBox.SelectedIndex = 0; $txt = 'Melhor qualidade' }
    }
    $u = $ui.UrlBox.Text.Trim()
    if ($u -or $script:multi -or $script:pasted) {
        $ui.StatusText.Text = "Perfil: $txt"
        $ui.DownloadBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
    } else {
        $ui.StatusText.Text = "Perfil escolhido: $txt. Agora cole o link e clique em Baixar."
        $ui.UrlBox.Focus() | Out-Null
    }
}
$ui.ProfCarBtn.Add_Click({ Apply-Profile 'carro' })
$ui.ProfPodBtn.Add_Click({ Apply-Profile 'podcast' })
$ui.ProfWhatsBtn.Add_Click({ Apply-Profile 'whats' })
$ui.ProfBestBtn.Add_Click({ Apply-Profile 'melhor' })

# ---------- Painel do dono ----------
$JobOwnerStats = @'
try {
    $h = @{ 'Accept' = 'application/vnd.github+json'; 'User-Agent' = 'HarryDownloads' }
    $rels = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases?per_page=100" -Headers $h -TimeoutSec 30
    $lista = @()
    foreach ($r in @($rels)) {
        $zip = 0; $exe = 0
        foreach ($a in @($r.assets)) {
            if ($a.name -like '*.zip') { $zip += [int]$a.download_count }
            elseif ($a.name -like '*.exe') { $exe += [int]$a.download_count }
        }
        $lista += @{ Versao = "$($r.tag_name)"; Data = "$($r.published_at)"; Zip = $zip; Exe = $exe }
    }
    Send @{ T = 'own'; Ok = $true; Lista = $lista }
} catch { Send @{ T = 'own'; Ok = $false; Msg = $_.Exception.Message } }
'@
function Start-OwnerStats {
    $ui.OwnStatus.Text = 'Buscando os números no GitHub...'
    $ui.OwnRefreshBtn.IsEnabled = $false
    Start-Bg $JobOwnerStats @{ Repo = $script:Cfg.GhRepo }
}
function Handle-OwnerStats($m) {
    $ui.OwnRefreshBtn.IsEnabled = $true
    if (-not $m.Ok) { $ui.OwnStatus.Text = "⚠  Não consegui buscar os números: $($m.Msg)"; return }
    $script:ownLoaded = $true
    $l = @($m.Lista)
    $max = 1; foreach ($x in $l) { if ($x.Zip + $x.Exe -gt $max) { $max = $x.Zip + $x.Exe } }
    $rows = foreach ($x in $l) {
        $d = ''; try { $d = ([datetime]$x.Data).ToLocalTime().ToString('dd/MM/yyyy HH:mm') } catch {}
        [pscustomobject]@{ Versao = $x.Versao; Data = $d; Zip = $x.Zip; Exe = $x.Exe; Barra = "$([Math]::Max(2, [int](160 * ($x.Zip + $x.Exe) / $max)))" }
    }
    $ui.OwnList.ItemsSource = @($rows)
    $sumZip = ($l | ForEach-Object { $_.Zip } | Measure-Object -Sum).Sum
    $sumExe = ($l | ForEach-Object { $_.Exe } | Measure-Object -Sum).Sum
    # cada dispositivo baixa uma vez a atualização de cada versão: o pico por versão estima os dispositivos
    $pico = $l | Sort-Object { $_.Zip } -Descending | Select-Object -First 1
    $ui.OwnDevices.Text = if ($pico) { "$($pico.Zip)" } else { '0' }
    $ui.OwnDevicesInfo.Text = if ($pico) { "Maior número de atualizações numa versão ($($pico.Versao)). Versões novas levam até 3 horas para chegar a todos." } else { '' }
    $ui.OwnInstalls.Text = "$sumExe"
    $ui.OwnUpdates.Text = "$sumZip"
    $ui.OwnStatus.Text = "Atualizado às $((Get-Date).ToString('HH:mm')). $($l.Count) versões publicadas."
}
function Set-OwnerTab([bool]$on) {
    $script:Cfg.Owner = $on
    try { Save-Config } catch {}
    $ui.NavOwner.Visibility = if ($on) { 'Visible' } else { 'Collapsed' }
    if ($on) { $ui.NavOwner.IsChecked = $true } elseif ($ui.NavOwner.IsChecked) { $ui.NavDownload.IsChecked = $true }
}
$ui.OwnRefreshBtn.Add_Click({ Start-OwnerStats })
$ui.OwnHideBtn.Add_Click({ Set-OwnerTab $false; $ui.StatusText.Text = 'Painel do dono escondido. Para mostrar de novo: Ctrl+Shift+D.' })
$ui.NavOwner.Visibility = if ($script:Cfg.Owner) { 'Visible' } else { 'Collapsed' }
$win.Add_PreviewKeyDown({
    param($s, $e)
    $mods = [System.Windows.Input.Keyboard]::Modifiers
    if ($e.Key -eq 'D' -and ($mods -band [System.Windows.Input.ModifierKeys]::Control) -and ($mods -band [System.Windows.Input.ModifierKeys]::Shift)) {
        Set-OwnerTab (-not $script:Cfg.Owner)
        $e.Handled = $true
    }
})

# ---------- Primeira abertura guiada ----------
function New-Wizard {
    $c = if ($script:isDark) { @{ bg = '#14121C'; card = '#1F1B2C'; ink = '#ECEAF6'; sub = '#A9A4C0' } } else { @{ bg = '#F4F5FA'; card = '#FFFFFF'; ink = '#1B1730'; sub = '#6B6880' } }
    $c.acc = $(try { $acx = $Accents["$($script:Cfg.Accent)"]; if (-not $acx) { $acx = $Accents['roxo'] }; if ($script:isDark) { $acx.Text } else { $acx.Acc } } catch { '#6C4DF6' })
    [xml]$wx = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Bem-vindo ao Harry Downloads" Width="580" SizeToContent="Height" ResizeMode="NoResize" WindowStartupLocation="CenterOwner"
        Background="$($c.bg)" FontFamily="Segoe UI" FontSize="14" Foreground="$($c.ink)">
  <StackPanel Margin="26,22">
    <TextBlock x:Name="WzStep" Text="Passo 1 de 3" Foreground="$($c.sub)" FontSize="12"/>
    <Border Background="$($c.card)" CornerRadius="12" Padding="20,16" Margin="0,8,0,0" MinHeight="230">
      <Grid>
        <StackPanel x:Name="WzP1">
          <TextBlock FontSize="20" FontWeight="Bold"><Run Text="&#xE76E;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="$($c.acc)"/><Run Text="  Bem-vindo ao Harry Downloads!"/></TextBlock>
          <TextBlock TextWrapping="Wrap" Margin="0,10,0,0" Foreground="$($c.sub)" Text="Com ele você baixa vídeos e músicas de vários sites, encontra filmes livres e envia arquivos grandes por link. Antes de começar, escolha onde os downloads vão ficar."/>
          <TextBlock Text="Pasta dos downloads" FontWeight="SemiBold" Margin="0,18,0,4"/>
          <TextBlock x:Name="WzFolder" TextWrapping="Wrap" Foreground="$($c.sub)"/>
          <Button x:Name="WzFolderBtn" Content="Escolher outra pasta..." HorizontalAlignment="Left" Margin="0,10,0,0" Padding="14,6"/>
        </StackPanel>
        <StackPanel x:Name="WzP2" Visibility="Collapsed">
          <TextBlock FontSize="20" FontWeight="Bold"><Run Text="&#xE790;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="$($c.acc)"/><Run Text="  Do seu jeito"/></TextBlock>
          <TextBlock Text="Tema" FontWeight="SemiBold" Margin="0,16,0,6"/>
          <StackPanel Orientation="Horizontal">
            <RadioButton x:Name="WzAuto" Content="Igual ao Windows" Margin="0,0,16,0" Foreground="$($c.ink)" IsChecked="True"/>
            <RadioButton x:Name="WzLight" Content="Claro" Margin="0,0,16,0" Foreground="$($c.ink)"/>
            <RadioButton x:Name="WzDark" Content="Escuro" Foreground="$($c.ink)"/>
          </StackPanel>
          <TextBlock Text="Cor do programa" FontWeight="SemiBold" Margin="0,16,0,6"/>
          <WrapPanel x:Name="WzColors"/>
          <CheckBox x:Name="WzTray" Content="Continuar perto do relógio quando eu fechar a janela" Margin="0,16,0,0" Foreground="$($c.ink)" IsChecked="True"/>
        </StackPanel>
        <StackPanel x:Name="WzP3" Visibility="Collapsed">
          <TextBlock FontSize="20" FontWeight="Bold"><Run Text="&#xE8FB;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="$($c.acc)"/><Run Text="  Pronto! Como baixar"/></TextBlock>
          <TextBlock TextWrapping="Wrap" Margin="0,12,0,0" Text="1.  Copie o link do vídeo ou da música (no navegador ou no app)."/>
          <TextBlock TextWrapping="Wrap" Margin="0,6,0,0" Text="2.  Volte para o Harry Downloads: o link aparece sozinho (ou clique em Colar)."/>
          <TextBlock TextWrapping="Wrap" Margin="0,6,0,0" Text="3.  Escolha o formato, ou um dos botões de um clique, como Música para o carro."/>
          <TextBlock TextWrapping="Wrap" Margin="0,6,0,0" Text="4.  Clique em Baixar. Pronto!"/>
          <TextBlock TextWrapping="Wrap" Margin="0,14,0,0" Foreground="$($c.sub)" Text="Na seção Tutoriais tem vídeos curtos, com narração, de cada parte do programa."/>
          <CheckBox x:Name="WzTut" Content="Abrir o primeiro tutorial agora" Margin="0,12,0,0" Foreground="$($c.ink)"/>
        </StackPanel>
      </Grid>
    </Border>
    <Grid Margin="0,16,0,0">
      <Button x:Name="WzBack" Content="Voltar" HorizontalAlignment="Left" Padding="18,8" Visibility="Hidden"/>
      <Button x:Name="WzNext" Content="Próximo" HorizontalAlignment="Right" Padding="26,9" Background="$($script:AccHex)" Foreground="White" BorderThickness="0" FontWeight="SemiBold" IsDefault="True"/>
    </Grid>
  </StackPanel>
</Window>
"@
    $w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $wx))
    $script:wz = @{ Win = $w; Page = 1; OpenTut = $false }
    foreach ($n in @('WzStep', 'WzP1', 'WzP2', 'WzP3', 'WzFolder', 'WzFolderBtn', 'WzAuto', 'WzLight', 'WzDark', 'WzColors', 'WzTray', 'WzTut', 'WzBack', 'WzNext')) { $script:wz[$n] = $w.FindName($n) }
    $script:wz.WzFolder.Text = $script:Out
    $script:wz.WzTray.IsChecked = [bool]$script:Cfg.TrayClose
    switch ($script:Cfg.Theme) { 'light' { $script:wz.WzLight.IsChecked = $true } 'dark' { $script:wz.WzDark.IsChecked = $true } default { $script:wz.WzAuto.IsChecked = $true } }
    foreach ($k in $Accents.Keys) {
        $b = New-Object System.Windows.Controls.Button
        $b.Width = 34; $b.Height = 34; $b.Margin = '0,0,8,0'; $b.Cursor = 'Hand'; $b.Tag = $k
        $b.ToolTip = $k.Substring(0, 1).ToUpper() + $k.Substring(1)
        $b.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFromString($Accents[$k].Acc)
        $b.BorderThickness = if ($k -eq $script:Cfg.Accent) { '3' } else { '0' }
        $b.BorderBrush = 'White'
        $b.Add_Click({ param($s, $e) Set-WizardColor $s })
        [void]$script:wz.WzColors.Children.Add($b)
    }
    $script:wz.WzAuto.Add_Checked({ Set-WizardTheme 'auto' })
    $script:wz.WzLight.Add_Checked({ Set-WizardTheme 'light' })
    $script:wz.WzDark.Add_Checked({ Set-WizardTheme 'dark' })
    $script:wz.WzFolderBtn.Add_Click({
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Escolha onde salvar os downloads'
        $dlg.SelectedPath = $script:Out
        if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $script:Out = $dlg.SelectedPath; Save-Config; Update-FolderUi; $script:wz.WzFolder.Text = $script:Out }
    })
    $script:wz.WzBack.Add_Click({ if ($script:wz.Page -gt 1) { $script:wz.Page--; Show-WizardPage } })
    $script:wz.WzNext.Add_Click({
        if ($script:wz.Page -lt 3) { $script:wz.Page++; Show-WizardPage; return }
        $script:Cfg.TrayClose = [bool]$script:wz.WzTray.IsChecked
        try { $ui.TrayChk.IsChecked = $script:Cfg.TrayClose } catch {}
        $script:wz.OpenTut = [bool]$script:wz.WzTut.IsChecked
        try { $script:wz.Win.DialogResult = $true } catch { $script:wz.Win.Close() }
    })
    Show-WizardPage
    return $script:wz
}
function Set-WizardTheme([string]$t) { $script:Cfg.Theme = $t; Apply-Theme; try { Save-Config } catch {} }
function Set-WizardColor($btn) {
    $script:Cfg.Accent = "$($btn.Tag)"; Apply-Theme; try { Save-Config } catch {}
    foreach ($o in $script:wz.WzColors.Children) { $o.BorderThickness = if ([object]::ReferenceEquals($o, $btn)) { '3' } else { '0' } }
    $script:wz.WzNext.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFromString($script:AccHex)
}
function Show-WizardPage {
    $p = $script:wz.Page
    $script:wz.WzP1.Visibility = if ($p -eq 1) { 'Visible' } else { 'Collapsed' }
    $script:wz.WzP2.Visibility = if ($p -eq 2) { 'Visible' } else { 'Collapsed' }
    $script:wz.WzP3.Visibility = if ($p -eq 3) { 'Visible' } else { 'Collapsed' }
    $script:wz.WzStep.Text = "Passo $p de 3"
    $script:wz.WzBack.Visibility = if ($p -gt 1) { 'Visible' } else { 'Hidden' }
    $script:wz.WzNext.Content = if ($p -lt 3) { 'Próximo' } else { 'Começar' }
}
function Show-Wizard {
    $st = New-Wizard
    $st.Win.Owner = $win
    [void]$st.Win.ShowDialog()
    $script:Cfg.Wizard = $true
    try { Save-Config } catch {}
    try { $ui.AccentBox.SelectedIndex = [Math]::Max(0, [array]::IndexOf(@($Accents.Keys), "$($script:Cfg.Accent)")) } catch {}
    if ($st.OpenTut) { $ui.NavTutorials.IsChecked = $true }
}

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


# ---------- Converter arquivos ----------
$JobConv = @'
$i = 0
$res = @()
$n = @($Items).Count
foreach ($x in $Items) {
    $i++
    if ($Ctl.Cancel) { break }
    $nome = [IO.Path]::GetFileName($x.In)
    Send @{ T = 'convprog'; I = $i; N = $n; Path = $x.In; Pct = 0; Name = $nome }
    try {
        $cb = { param($p) Send @{ T = 'convprog'; I = $i; N = $n; Path = $x.In; Pct = $p; Name = $nome } }
        if ($Fmt -eq 'small') {
            $orig = (Get-Item -LiteralPath $x.In).Length
            if ($orig -le $Mb * 1024 * 1024) { $res += @{ In = $x.In; Ok = $true; Skip = $true }; continue }
            $tam = Compress-Video $x.In $x.Out $Mb $Ctl $cb
            $res += @{ In = $x.In; Out = $x.Out; Ok = $true; De = $orig; Para = $tam }
        } else {
            Convert-Media $x.In $x.Out $Fmt $Br $Ctl $cb
            $res += @{ In = $x.In; Out = $x.Out; Ok = $true }
        }
    } catch {
        $res += @{ In = $x.In; Ok = $false; Msg = "$($_.Exception.Message)" }
        if ($Ctl.Cancel) { break }
    }
}
Send @{ T = 'convdone'; Res = $res; Cancel = [bool]$Ctl.Cancel }
'@
$ConvExt = @('.mp4', '.mkv', '.mov', '.avi', '.webm', '.wmv', '.flv', '.m4v', '.mpg', '.mpeg', '.3gp', '.ts', '.mp3', '.m4a', '.wav', '.flac', '.ogg', '.opus', '.aac', '.wma', '.amr')
$ConvAudioExt = @('.mp3', '.m4a', '.wav', '.flac', '.ogg', '.opus', '.aac', '.wma', '.amr')
$script:convItems = New-Object System.Collections.ObjectModel.ObservableCollection[object]
$ui.ConvList.ItemsSource = $script:convItems
$script:convBusy = $false
$script:convCtl = $null
$script:convLast = $null

function New-ConvRow([string]$f, [string]$estado) {
    $ico = if ([IO.Path]::GetExtension($f).ToLower() -in $ConvAudioExt) { [string][char]0xEC4F } else { [string][char]0xE714 }
    $sz = try { (Get-Item -LiteralPath $f).Length } catch { 0 }
    return [pscustomobject]@{ Path = $f; Ico = $ico; Texto = "$([IO.Path]::GetFileName($f))   ($(Format-Size $sz))"; Estado = $estado }
}
function Set-ConvRowState([string]$f, [string]$estado) {
    for ($i = 0; $i -lt $script:convItems.Count; $i++) {
        $r = $script:convItems[$i]
        if ($r.Path -eq $f -and $r.Estado -ne $estado) { $n = New-ConvRow $f $estado; $n.Texto = $r.Texto; $script:convItems[$i] = $n }
    }
}
function Add-ConvFiles([string[]]$paths) {
    $ign = 0
    foreach ($f in $paths) {
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { continue }
        if ([IO.Path]::GetExtension($f).ToLower() -notin $ConvExt) { $ign++; continue }
        if (@($script:convItems | Where-Object { $_.Path -eq $f }).Count) { continue }
        $script:convItems.Add((New-ConvRow $f ''))
    }
    if ($ign -gt 0) { $ui.ConvStatus.Text = "$ign arquivo(s) ignorado(s): não são vídeo nem música." }
}
function Get-ConvFmt {
    if ($ui.ConvMp3.IsChecked) { return 'mp3' }
    if ($ui.ConvM4a.IsChecked) { return 'm4a' }
    if ($ui.ConvWav.IsChecked) { return 'wav' }
    if ($ui.ConvSmall.IsChecked) { return 'small' }
    return 'mp4'
}
function Update-ConvFmtUi {
    $f = Get-ConvFmt
    $ui.ConvBrRow.Visibility = if ($f -in @('mp3', 'm4a')) { 'Visible' } else { 'Collapsed' }
    $ui.ConvSizeRow.Visibility = if ($f -eq 'small') { 'Visible' } else { 'Collapsed' }
    $ui.ConvHint.Text = switch ($f) {
        'mp3' { 'MP3 toca em qualquer aparelho. De um vídeo, só o som é aproveitado. O arquivo novo fica na mesma pasta do original.' }
        'm4a' { 'M4A tem som um pouco melhor que o MP3 no mesmo tamanho, e toca no iPhone e no WhatsApp. O arquivo novo fica na mesma pasta do original.' }
        'wav' { 'WAV não tem compressão: ótimo para editar áudio, mas o arquivo fica bem grande. O arquivo novo fica na mesma pasta do original.' }
        'small' { 'O vídeo é comprimido para caber no tamanho escolhido (vídeos longos ficam com imagem menor). Sai uma cópia "(menor)" em MP4, na mesma pasta; o original não muda. Pode levar alguns minutos.' }
        default { 'MP4 funciona em qualquer celular, TV e computador. O arquivo novo fica na mesma pasta do original.' }
    }
}
foreach ($k in @('ConvMp4', 'ConvMp3', 'ConvM4a', 'ConvWav', 'ConvSmall')) { $ui[$k].Add_Checked({ Update-ConvFmtUi }) }
$ui.ConvSize.Add_SelectionChanged({
    $v = if ($ui.ConvSize.SelectedIndex -eq 4) { 'Visible' } else { 'Collapsed' }
    $ui.ConvSizeMB.Visibility = $v; $ui.ConvSizeMBLabel.Visibility = $v
})
function Get-ConvSizeMB {
    $i = [Math]::Max(0, $ui.ConvSize.SelectedIndex)
    if ($i -lt 4) { return @(16, 25, 50, 100)[$i] }
    $v = 0.0
    $t = $ui.ConvSizeMB.Text.Trim().Replace(',', '.')
    if (-not [double]::TryParse($t, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v) -or $v -lt 1 -or $v -gt 4000) { return 0 }
    return $v
}
function Set-ConvBusy([bool]$b) {
    $script:convBusy = $b
    $ui.ConvBtn.IsEnabled = -not $b
    $ui.ConvCancelBtn.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    $ui.ConvProgress.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    if ($b) { $ui.ConvOpenBtn.Visibility = 'Collapsed'; $ui.ConvProgress.Value = 0 }
}
function Start-Conversion {
    if ($script:convBusy) { return }
    if ($script:convItems.Count -eq 0) { [void](Show-Msg 'Adicione pelo menos um vídeo ou música.'); return }
    if (-not (Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe'))) { [void](Show-Msg 'O FFmpeg ainda está sendo baixado. Espere aparecer "Tudo pronto" no canto de baixo do menu e tente de novo.'); return }
    $fmt = Get-ConvFmt
    $br = @(320, 192, 128)[[Math]::Max(0, $ui.ConvBr.SelectedIndex)]
    $mb = 0
    if ($fmt -eq 'small') {
        $mb = Get-ConvSizeMB
        if (-not $mb) { [void](Show-Msg 'Digite o tamanho máximo em MB (um número, como 10).'); return }
        if (-not @($script:convItems | Where-Object { [IO.Path]::GetExtension($_.Path).ToLower() -notin $ConvAudioExt }).Count) { [void](Show-Msg 'Para diminuir, adicione vídeos (MP4, MKV, MOV...). Músicas não entram nessa opção.'); return }
    }
    $items = @()
    foreach ($r in @($script:convItems)) {
        $dir = [IO.Path]::GetDirectoryName($r.Path)
        $base = [IO.Path]::GetFileNameWithoutExtension($r.Path)
        if ($fmt -eq 'small') {
            if ([IO.Path]::GetExtension($r.Path).ToLower() -in $ConvAudioExt) { Set-ConvRowState $r.Path 'não é vídeo'; continue }
            $items += @{ In = $r.Path; Out = (Get-FreePath $dir "$base (menor)" '.mp4') }
        } else {
            if ([IO.Path]::GetExtension($r.Path).ToLower() -eq ".$fmt") { $base += ' (convertido)' }
            $items += @{ In = $r.Path; Out = (Get-FreePath $dir $base ".$fmt") }
        }
        Set-ConvRowState $r.Path 'na fila'
    }
    $script:convCtl = [hashtable]::Synchronized(@{ Cancel = $false; Proc = $null })
    Set-ConvBusy $true
    $ui.ConvStatus.Text = 'Começando...'
    Start-Bg $JobConv @{ Items = $items; Fmt = $fmt; Br = $br; Mb = $mb; Ctl = $script:convCtl } 'conv'
}
function Handle-ConvProg($m) {
    $ui.ConvProgress.Value = (([double]$m.I - 1) * 100 + [double]$m.Pct) / [Math]::Max(1, [double]$m.N)
    $ui.ConvStatus.Text = "Convertendo $($m.I) de $($m.N): $($m.Name) ($($m.Pct)%)"
    Set-ConvRowState $m.Path "$($m.Pct)%"
}
function Handle-ConvDone($m) {
    Set-ConvBusy $false
    $ok = @($m.Res | Where-Object { $_.Ok })
    $bad = @($m.Res | Where-Object { -not $_.Ok })
    foreach ($r in $ok) { Set-ConvRowState $r.In $(if ($r.Skip) { 'já cabia' } elseif ($r.Para) { "✔ $(Format-Size $r.De) → $(Format-Size $r.Para)" } else { '✔ pronto' }) }
    foreach ($r in $bad) { Set-ConvRowState $r.In $(if ($m.Cancel) { 'cancelado' } else { '⚠ erro' }) }
    $pulados = @($ok | Where-Object { $_.Skip }).Count
    $ok = @($ok | Where-Object { -not $_.Skip })
    $txt = if ($m.Cancel) { "Conversão cancelada. $($ok.Count) arquivo(s) ficaram prontos." } elseif ($bad.Count -eq 0) { "✔  Pronto! $($ok.Count) arquivo(s) convertido(s), na mesma pasta dos originais." } else { "$($ok.Count) arquivo(s) convertido(s), $($bad.Count) com erro." }
    if ($pulados -gt 0) { $txt += "`n$pulados vídeo(s) já cabiam no tamanho escolhido e ficaram como estavam." }
    if (-not $m.Cancel) { foreach ($r in $bad) { $txt += "`n⚠  $([IO.Path]::GetFileName($r.In)): $($r.Msg)" } }
    $ui.ConvStatus.Text = $txt
    if ($ok.Count -gt 0) { $script:convLast = $ok[-1].Out; $ui.ConvOpenBtn.Visibility = 'Visible' }
    if ($ok.Count -gt 0 -and -not $win.IsActive) { Show-Toast 'Conversão concluída' "$($ok.Count) arquivo(s) convertido(s)." }
}
$ui.ConvAddBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Escolha os vídeos ou músicas'
    $dlg.Multiselect = $true
    $dlg.Filter = 'Vídeos e músicas|' + (($ConvExt | ForEach-Object { "*$_" }) -join ';') + '|Todos os arquivos|*.*'
    if ($dlg.ShowDialog($win)) { Add-ConvFiles $dlg.FileNames }
})
$ui.ConvRemoveBtn.Add_Click({ $x = $ui.ConvList.SelectedItem; if ($x -and -not $script:convBusy) { [void]$script:convItems.Remove($x) } })
$ui.ConvClearBtn.Add_Click({ if (-not $script:convBusy) { $script:convItems.Clear(); $ui.ConvStatus.Text = ''; $ui.ConvOpenBtn.Visibility = 'Collapsed' } })
$ui.ConvBtn.Add_Click({ Start-Conversion })
$ui.ConvCancelBtn.Add_Click({ if ($script:convCtl) { $script:convCtl.Cancel = $true; try { $script:convCtl.Proc.Kill() } catch {} }; $ui.ConvStatus.Text = 'Cancelando...' })
$ui.ConvOpenBtn.Add_Click({ if ($script:convLast) { try { Start-Process -FilePath 'explorer.exe' -ArgumentList "/select,`"$($script:convLast)`"" } catch {} } })
$ui.ConvDrop.Add_DragOver({ param($s, $e) if ($e.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) { $e.Effects = 'Copy' } else { $e.Effects = 'None' }; $e.Handled = $true })
$ui.ConvDrop.Add_Drop({ param($s, $e) $f = [string[]]$e.Data.GetData([Windows.DataFormats]::FileDrop); if ($f -and -not $script:convBusy) { Add-ConvFiles $f } })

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

# ---------- Backup ----------
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
function Save-Backup([string]$file) {
    Save-Config; Save-History; Save-Channels
    if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force }
    $zip = [System.IO.Compression.ZipFile]::Open($file, 'Create')
    try {
        foreach ($n in @('config.json', 'historico.json', 'canais.json', 'enviados.json', 'fila.json')) {
            $f = Join-Path $AppDir $n
            if (Test-Path -LiteralPath $f) { [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f, $n) }
        }
        if (Test-Path -LiteralPath $ChanDir) {
            foreach ($f in Get-ChildItem -LiteralPath $ChanDir -Filter '*.txt' -File) { [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, "canais/$($f.Name)") }
        }
    } finally { $zip.Dispose() }
}
function Restore-Backup([string]$file) {
    $zip = [System.IO.Compression.ZipFile]::OpenRead($file)
    try {
        $ents = @($zip.Entries | Where-Object { $_.FullName -in @('config.json', 'historico.json', 'canais.json', 'enviados.json', 'fila.json') -or $_.FullName -match '^canais/[\w-]+\.txt$' })
        if (-not ($ents | Where-Object { $_.FullName -in @('config.json', 'historico.json') })) { throw 'Esse arquivo não é um backup do Harry Downloads.' }
        New-Item -ItemType Directory -Force -Path $ChanDir | Out-Null
        foreach ($e in $ents) {
            $dest = Join-Path $AppDir ($e.FullName -replace '/', '\')
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($e, $dest, $true)
        }
    } finally { $zip.Dispose() }
}
function Restart-App {
    $exe = Join-Path $AppDir 'Harry Downloads.exe'
    $ok = $false
    if (Test-Path -LiteralPath $exe) { try { Start-Process -FilePath $exe -ErrorAction Stop; $ok = $true } catch {} }
    if (-not $ok) {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File `"$(Join-Path $AppDir 'HarryDownloads.ps1')`""
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
        [void][System.Diagnostics.Process]::Start($psi)
    }
    Quit-App
}
$ui.BackupSaveBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.SaveFileDialog
    $dlg.Filter = 'Backup do Harry Downloads (*.zip)|*.zip'
    $dlg.FileName = 'Backup Harry Downloads {0:yyyy-MM-dd}.zip' -f (Get-Date)
    $dlg.InitialDirectory = [Environment]::GetFolderPath('MyDocuments')
    if (-not $dlg.ShowDialog($win)) { return }
    try { Save-Backup $dlg.FileName; [void](Show-Msg "Backup salvo em:`n$($dlg.FileName)") }
    catch { [void](Show-Msg "Não consegui salvar o backup: $($_.Exception.Message)" 'Warning') }
})
$ui.BackupLoadBtn.Add_Click({
    if (Is-Downloading) { [void](Show-Msg 'Espere os downloads terminarem antes de restaurar um backup.' 'Warning'); return }
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = 'Backup do Harry Downloads (*.zip)|*.zip'
    if (-not $dlg.ShowDialog($win)) { return }
    if ((Show-Msg "Restaurar o backup?`n`nO histórico, os canais seguidos e as preferências atuais serão trocados pelos do backup, e o programa vai abrir de novo." 'Question' 'YesNo') -ne 'Yes') { return }
    try { Restore-Backup $dlg.FileName } catch { [void](Show-Msg "Não consegui restaurar: $($_.Exception.Message)" 'Warning'); return }
    Restart-App
})

# ---------- Novidades ----------
function Show-Novidades([string]$since) {
    $sv = $null
    if ($since) { try { $sv = [version]$since } catch {} }
    $vers = @($Novidades.Keys | Where-Object { -not $sv -or [version]$_ -gt $sv } | Select-Object -First 4)
    if (-not $vers) { $vers = @($Novidades.Keys | Select-Object -First 1) }
    $c = if ($script:isDark) { @{ bg = '#14121C'; card = '#1F1B2C'; ink = '#ECEAF6'; sub = '#A9A4C0' } }
         else { @{ bg = '#F4F5FA'; card = '#FFFFFF'; ink = '#1B1730'; sub = '#6B6880' } }
    $c.acc = $(try { $acx = $Accents["$($script:Cfg.Accent)"]; if (-not $acx) { $acx = $Accents['roxo'] }; if ($script:isDark) { $acx.Text } else { $acx.Acc } } catch { '#6C4DF6' })
    [xml]$nx = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Novidades do Harry Downloads" Width="560" SizeToContent="Height" MaxHeight="640" ResizeMode="NoResize" WindowStartupLocation="CenterOwner"
        Background="$($c.bg)" FontFamily="Segoe UI" FontSize="14" Foreground="$($c.ink)">
  <StackPanel Margin="22">
    <TextBlock FontSize="22" FontWeight="Bold"><Run Text="&#xE734;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontWeight="Normal" Foreground="$($c.acc)"/><Run Text="  Novidades"/></TextBlock>
    <TextBlock Text="O Harry Downloads foi atualizado para a versão $AppVersion." Foreground="$($c.sub)" Margin="0,4,0,14"/>
    <Border Background="$($c.card)" CornerRadius="12" Padding="16,12">
      <ScrollViewer VerticalScrollBarVisibility="Auto" MaxHeight="400">
        <StackPanel x:Name="NwList"/>
      </ScrollViewer>
    </Border>
    <Button x:Name="NwOk" Content="Entendi" HorizontalAlignment="Right" Margin="0,16,0,0" Padding="26,9" Background="$($script:AccHex)" Foreground="White" BorderThickness="0" FontWeight="SemiBold" IsDefault="True"/>
  </StackPanel>
</Window>
"@
    $dlg = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $nx))
    $dlg.Owner = $win
    $list = $dlg.FindName('NwList')
    $first = $true
    foreach ($v in $vers) {
        $h = New-Object System.Windows.Controls.TextBlock
        $h.Text = "Versão $v"
        $h.FontWeight = 'Bold'
        $h.FontSize = 15
        $h.Margin = if ($first) { '0,0,0,6' } else { '0,14,0,6' }
        [void]$list.Children.Add($h)
        foreach ($line in $Novidades[$v]) {
            $t = New-Object System.Windows.Controls.TextBlock
            $t.Text = "•  $line"
            $t.TextWrapping = 'Wrap'
            $t.Margin = '0,2,0,2'
            [void]$list.Children.Add($t)
        }
        $first = $false
    }
    $dlg.FindName('NwOk').Add_Click({ $dlg.DialogResult = $true }.GetNewClosure())
    [void]$dlg.ShowDialog()
}
$ui.NewsBtn.Add_Click({ try { Show-Novidades '' } catch {} })

# Verificação semanal do motor de download (com o programa aberto)
$toolsTimer = New-Object System.Windows.Threading.DispatcherTimer
$toolsTimer.Interval = [TimeSpan]::FromHours(1)
$toolsTimer.Add_Tick({
    if ((Is-Downloading) -or -not $script:toolsReady) { return }
    $last = [datetime]::MinValue
    try { if ($script:Cfg.ToolsUpd) { $last = [datetime]::Parse($script:Cfg.ToolsUpd) } } catch {}
    if (((Get-Date) - $last).TotalDays -lt 7) { return }
    $script:toolsReady = $false
    Write-LogFile 'Atualizando as ferramentas (verificação semanal)...'
    Start-Bg $JobTools @{ Quiet = $true; Deno = $true } 'tools'
})
$toolsTimer.Start()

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

# ---------- Início ----------
$ui.UpdateText.Text = "Versão instalada: $AppVersion. O programa procura versões novas pela internet e se atualiza sozinho."
$script:updateChecked = $false
$win.Add_ContentRendered({
    if (-not $script:openMs) {
        $script:openMs = $script:t0.ElapsedMilliseconds
        Signal-Opened
        Write-LogFile "Janela aberta em $($script:openMs) ms (partes internas: $($script:typesFrom) em $($script:tTypes) ms; janela montada em $($script:tXaml) ms)."
    }
    if ($script:updateChecked) { return }
    $script:updateChecked = $true
    try { Ensure-Tutorials } catch {}
    try { Load-Tutorials } catch {}
    try { [void](Process-Inbox) } catch {}
    try { [void](Offer-Update) } catch {}
    try {
        if (-not $script:hadConfig -and -not $script:Cfg.Wizard -and -not $SelfTest -and -not $Tray) { Show-Wizard }
    } catch { Write-LogFile "Assistente: $($_.Exception.Message)" }
    try {
        if ($script:Cfg.LastSeen -ne $AppVersion) {
            $show = $script:hadConfig -and ((-not $script:Cfg.LastSeen) -or ([version]$script:Cfg.LastSeen -lt [version]$AppVersion))
            $prev = $script:Cfg.LastSeen
            $script:Cfg.LastSeen = $AppVersion
            Save-Config
            if ($show) { Show-Novidades $(if ($prev) { $prev } else { '1.5.7' }) }
        }
    } catch {}
})
$ui.AboutText.Text = "Harry Downloads $AppVersion`nBaixa vídeos e músicas do YouTube, Instagram, TikTok, Twitter/X, Facebook, SoundCloud, Twitch, Vimeo e Spotify, e filmes livres do Internet Archive e da Blender.`nThis product uses the TMDB API but is not endorsed or certified by TMDB. Disponibilidade em streaming: JustWatch.`nUse apenas para conteúdo que você tem o direito de baixar."
Update-FolderUi
Apply-Theme
$win.Add_SourceInitialized({ Set-TitleBarDark $script:isDark })
Load-History
$ui.OsKeyBox.Text = $script:Os.ApiKey
$ui.TmdbKeyBox.Text = $script:Tmdb
$ui.OsUserBox.Text = $script:Os.User
$ui.OsPassBox.Password = $script:Os.Pass
Update-UrlUi
Set-Busy $true
$ui.Progress.IsIndeterminate = $true
$ui.StatusText.Text = 'Preparando as ferramentas (na primeira vez pode levar alguns minutos)...'
$denoLast = [datetime]::MinValue
try { if ($script:Cfg.DenoUpd) { $denoLast = [datetime]::Parse($script:Cfg.DenoUpd) } } catch {}
if (-not $SelfTest) { Start-Bg $JobTools @{ Deno = (((Get-Date) - $denoLast).TotalDays -ge 7) } 'tools' }
Load-Channels
if (-not $SelfTest) { try { [void](Restore-Queue) } catch {} }
if ($script:Cfg.TrayClose -or $Tray) { try { Ensure-Tray } catch {} }
$timer.Start()
$ui.UrlBox.Focus() | Out-Null

if ($SelfTest) {
    # Teste automático (usado na publicação): abre a janela, usa cada parte e fecha
    $script:selfLog = New-Object System.Collections.Generic.List[string]
    $script:selfFail = 0
    function Self-Step([string]$name, [scriptblock]$code) {
        try {
            $ErrorActionPreference = 'Stop'
            & $code
            $script:selfLog.Add("OK    $name")
        } catch {
            $script:selfFail++
            $script:selfLog.Add("FALHA $name :: $($_.Exception.Message) :: linha $($_.InvocationInfo.ScriptLineNumber)")
        }
    }
    $selfTimer = New-Object System.Windows.Threading.DispatcherTimer
    $selfTimer.Interval = [TimeSpan]::FromSeconds(4)
    $selfTimer.Add_Tick({
        $selfTimer.Stop()
        Self-Step 'menu' { foreach ($n in @('NavBooks', 'NavConv', 'NavPdf', 'NavChannels', 'NavMovies', 'NavWatch', 'NavHistory', 'NavTutorials', 'NavSettings', 'NavDownload')) { $ui[$n].IsChecked = $true } }
        Self-Step 'cores e temas' { foreach ($t in @('light', 'dark')) { $script:Cfg.Theme = $t; foreach ($k in $Accents.Keys) { $script:Cfg.Accent = $k; Apply-Theme } }; $script:Cfg.Theme = 'auto'; $script:Cfg.Accent = 'roxo'; Apply-Theme }
        Self-Step 'caixa de cor' { if ($ui.AccentBox.Items.Count -ne 6) { throw 'faltam cores' }; if (-not $ui.AccentBox.Items[1].Cor) { throw 'cor sem valor' }; $ui.AccentBox.SelectedIndex = 2; $ui.AccentBox.SelectedIndex = 0 }
        Self-Step 'downloads ao mesmo tempo' { $ui.ParallelBox.SelectedIndex = 2; $ui.ParallelBox.SelectedIndex = 1 }
        Self-Step 'histórico' {
            $tmp = Join-Path $env:TEMP 'harry-teste.mp3'
            [IO.File]::WriteAllBytes($tmp, [byte[]](1..10))
            Add-History 'Música de teste' 'MP3 • 192 kbps' 'https://www.youtube.com/watch?v=dQw4w9WgXcQ' $tmp $env:TEMP 'mp3' '' '192'
            $ui.HistSearch.Text = 'teste'
            if (@([System.Windows.Data.CollectionViewSource]::GetDefaultView($script:hist)).Count -lt 1) { throw 'a busca escondeu o item' }
            $ui.HistSearch.Text = 'zzzz'
            if (@([System.Windows.Data.CollectionViewSource]::GetDefaultView($script:hist)).Count -ne 0) { throw 'a busca não filtrou' }
            $ui.HistSearch.Text = ''
            foreach ($i in 0..3) { $ui.HistFilter.SelectedIndex = $i }
            $ui.HistFilter.SelectedIndex = 0
        }
        Self-Step 'repetidos' {
            if (-not (Find-Dup 'https://youtu.be/dQw4w9WgXcQ' 'mp3')) { throw 'não achou o repetido' }
            if (Find-Dup 'https://youtu.be/dQw4w9WgXcQ' 'video') { throw 'achou repetido no formato errado' }
        }
        Self-Step 'fila' {
            $it = New-QItem 'https://vimeo.com/76979871' 'video' '720' '192' $false $false $null $null $null 'teste'
            $null = Get-ItemOut $it
            $script:queue.Add($it); $ui.QueueCard.Visibility = 'Visible'
            if (-not (In-Queue 'https://vimeo.com/76979871' 'video')) { throw 'In-Queue falhou' }
            [void]$script:queue.Remove($it)
            Update-QueueStatus; Set-Busy $false
        }
        Self-Step 'canais' {
            $c = [pscustomobject]@{ Url = 'https://www.youtube.com/@teste/videos'; Nome = 'Canal de teste'; Mode = 'video'; Formato = 'Vídeo'; Arquivo = 'teste.txt'; Ultima = ''; UltimaIso = ''; Baixados = 0; Adicionado = '' }
            $script:chans.Add($c); Save-Channels
            $null = Get-ChannelFolder $c
            if ((Normalize-ChannelUrl 'https://www.youtube.com/@abc') -ne 'https://www.youtube.com/@abc/videos') { throw 'Normalize-ChannelUrl' }
            Handle-Chan @{ T = 'chan'; Op = 'check'; Results = @(@{ Url = $c.Url; Ok = $true; New = @(); Name = 'x' }) }
            [void]$script:chans.Remove($c); Save-Channels
        }
        Self-Step 'backup' {
            $f = Join-Path $env:TEMP 'harry-backup-teste.zip'
            Save-Backup $f
            Restore-Backup $f
        }
        Self-Step 'player' {
            $ui.NavHistory.IsChecked = $true
            $ui.HPlayerCard.Visibility = 'Visible'; $ui.HVideoBox.Visibility = 'Visible'
            $ui.HPCloseBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
        }
        Self-Step 'relógio' { Ensure-Tray; Hide-ToTray; if ($win.IsVisible) { throw 'a janela não foi escondida' }; Show-Main }
        Self-Step 'baixar pelo relógio' {
            Quick-Download 'https://vimeo.com/76979871' 'video'
            $q = @($script:queue | Where-Object { $_.Url -eq 'https://vimeo.com/76979871' })
            if ($q.Count -ne 1) { throw 'o link não entrou na fila' }
            [void]$script:queue.Remove($q[0])
            $script:trayClip = 'x'; Set-Clipboard -Value 'https://www.tiktok.com/@a/video/1' -ErrorAction SilentlyContinue
        }
        Self-Step 'abrir com o Windows' { Set-Autostart $true; if (-not (Test-Path (Join-Path ([Environment]::GetFolderPath('Startup')) "$AppName.lnk"))) { throw 'atalho não criado' }; Set-Autostart $false }
        Self-Step 'enviar arquivos (tela)' {
            $ui.NavSend.IsChecked = $true
            $d = Join-Path $env:TEMP 'harry-envio-teste'
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            [IO.File]::WriteAllText((Join-Path $d 'a.txt'), 'teste A')
            [IO.File]::WriteAllText((Join-Path $d 'b.txt'), 'teste B')
            Add-SendPaths @((Join-Path $d 'a.txt'), $d)
            if ($script:sendFiles.Count -ne 2) { throw 'os itens não entraram na lista' }
            if ($ui.SendTotal.Text -notmatch '2 item') { throw "total errado: $($ui.SendTotal.Text)" }
            $ui.SendList.SelectedIndex = 0
            $ui.SendRemoveBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
            if ($script:sendFiles.Count -ne 1) { throw 'remover não funcionou' }
            Handle-XProg @{ T = 'xprog'; V = 40; Sent = 400; Total = 1000; Speed = 100; Eta = 6; S = 'Enviando...' }
            Handle-XDone @{ T = 'xdone'; Ok = $true; Link = 'https://exemplo.com/d/teste'; Name = 'teste.zip'; Size = 1234; Service = 'Gofile'; Time = '' }
            if ($ui.SendResult.Visibility -ne 'Visible') { throw 'o resultado não apareceu' }
            if ($script:sentList.Count -lt 1) { throw 'não entrou na lista de enviados' }
            $null = Get-SendShareText $script:lastSent
            [void]$script:sentList.Remove($script:lastSent); Save-Sent
            $ui.SendClearBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
        }
        Self-Step 'pdf: fotos em PDF, juntar, separar, editar e senha' {
            $ui.NavPdf.IsChecked = $true
            $d = Join-Path $env:TEMP 'harry-pdf-teste'
            if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            $imgs = @()
            foreach ($k in 1..3) {
                $w = if ($k -eq 2) { 800 } else { 600 }; $h = if ($k -eq 2) { 500 } else { 850 }
                $dv = New-Object System.Windows.Media.DrawingVisual
                $dc = $dv.RenderOpen()
                if ($k -ne 3) { $dc.DrawRectangle([System.Windows.Media.Brushes]::White, $null, (New-Object System.Windows.Rect(0, 0, $w, $h))) }
                $dc.DrawRectangle((New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.Color]::FromRgb(108, 77, 246))), $null, (New-Object System.Windows.Rect(40, 40, ($w - 80), ($h - 80))))
                $ft = New-Object System.Windows.Media.FormattedText("Página $k", [Globalization.CultureInfo]::InvariantCulture, [System.Windows.FlowDirection]::LeftToRight, (New-Object System.Windows.Media.Typeface 'Segoe UI'), 80, [System.Windows.Media.Brushes]::White)
                $dc.DrawText($ft, (New-Object System.Windows.Point(80, 120)))
                $dc.Close()
                $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $h, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
                $rtb.Render($dv)
                $enc = if ($k -eq 3) { New-Object System.Windows.Media.Imaging.PngBitmapEncoder } else { New-Object System.Windows.Media.Imaging.JpegBitmapEncoder }
                $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
                $f = Join-Path $d ("foto$k" + $(if ($k -eq 3) { '.png' } else { '.jpg' }))
                $fs = [IO.File]::Create($f); $enc.Save($fs); $fs.Dispose()
                $imgs += $f
            }
            $a = Join-Path $d 'a.pdf'
            [void](Invoke-PdfOp 'images' $imgs $a @{})
            if ((Get-PdfPageCount $a) -ne 3) { throw 'fotos em PDF não deu 3 páginas' }
            [void](Invoke-Qpdf @('--check', $a))
            $b = Join-Path $d 'b.pdf'
            [void](Invoke-PdfOp 'merge' @($a, $a) $b @{})
            if ((Get-PdfPageCount $b) -ne 6) { throw 'juntar não deu 6 páginas' }
            $sp = @(Invoke-PdfOp 'split' @($b) (Join-Path $d 'sep') @{ Mode = 'each' })
            if ($sp.Count -ne 6) { throw "separar deu $($sp.Count) arquivos" }
            $sp3 = @(Invoke-PdfOp 'split' @($b) (Join-Path $d 'sep3') @{ Mode = 'every'; Every = 4 })
            if ($sp3.Count -ne 2) { throw "dividir a cada 4 deu $($sp3.Count) arquivos" }
            $sp2 = @(Invoke-PdfOp 'split' @($b) (Join-Path $d 'sep2') @{ Mode = 'range'; Range = '2-3, 5' })
            if ($sp2.Count -ne 1 -or (Get-PdfPageCount $sp2[0]) -ne 3) { throw 'tirar páginas deu errado' }
            $e = Join-Path $d 'e.pdf'
            [void](Invoke-PdfOp 'pages' @($a) $e @{ Order = '3,1'; Rot = @('90:1') })
            if ((Get-PdfPageCount $e) -ne 2) { throw 'editar não deu 2 páginas' }
            $eth = Join-Path $d 'e-thumbs'
            [void](Save-PdfThumbs $e $eth 200 { param($i, $n, $png) })
            $rd = [IO.File]::OpenRead((Join-Path $eth 'p0001.png')); $fr = [System.Windows.Media.Imaging.BitmapFrame]::Create($rd, 'None', 'OnLoad'); $rd.Dispose()
            if ($fr.PixelWidth -le $fr.PixelHeight) { throw "a página girada não ficou deitada ($($fr.PixelWidth)x$($fr.PixelHeight))" }
            $l = Join-Path $d 'l.pdf'
            [void](Invoke-PdfOp 'lock' @($a) $l @{ Pw = 'abc123' })
            $bloq = $false; try { [void](Get-PdfPageCount $l) } catch { $bloq = $true }
            if (-not $bloq) { throw 'a senha não protegeu o PDF' }
            $aceitou = $true; try { [void](Invoke-PdfOp 'unlock' @($l) (Join-Path $d 'x.pdf') @{ Pw = 'errada' }) } catch { $aceitou = $false }
            if ($aceitou) { throw 'aceitou a senha errada' }
            $u = Join-Path $d 'u.pdf'
            [void](Invoke-PdfOp 'unlock' @($l) $u @{ Pw = 'abc123' })
            if ((Get-PdfPageCount $u) -ne 3) { throw 'tirar a senha falhou' }
            $mx = Join-Path $d 'mx.pdf'
            [void](Invoke-PdfOp 'merge' @($a, $imgs[2], $imgs[0]) $mx @{})
            if ((Get-PdfPageCount $mx) -ne 5) { throw 'juntar PDF com JPG e PNG não deu 5 páginas' }
            $ea = @(Invoke-PdfOp 'imageseach' $imgs $d @{})
            if ($ea.Count -ne 3 -or -not (Test-Path -LiteralPath (Join-Path $d 'foto3.pdf'))) { throw 'um PDF por imagem não funcionou' }
            foreach ($x in $ea) { if ((Get-PdfPageCount $x) -ne 1) { throw "PDF da imagem com páginas erradas: $x" } }
            $script:selfLog.Add("INFO  pdf: 3 fotos viraram $([math]::Round((Get-Item $a).Length / 1KB)) KB")
        }
        Self-Step 'pdf: miniaturas (leitor do Windows)' {
            $th = Join-Path $env:TEMP 'harry-pdf-teste\thumbs'
            $n = Save-PdfThumbs (Join-Path $env:TEMP 'harry-pdf-teste\b.pdf') $th 220 { param($i, $n, $png) }
            if ($n -ne 6 -or @(Get-ChildItem -LiteralPath $th -Filter *.png).Count -ne 6) { throw 'miniaturas incompletas' }
        }
        Self-Step 'pdf: tela de edição' {
            $clique = { param($b) $ui[$b].RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent))) }
            $ui.PdfModeEdit.IsChecked = $true
            $script:pdfEditSrc = Join-Path $env:TEMP 'harry-pdf-teste\b.pdf'; $ui.PdfEditFile.Text = $script:pdfEditSrc
            $script:pdfSeq++; $script:pdfThumbs = @{}
            Handle-Msg @{ T = 'pdfpages'; Seq = $script:pdfSeq; Ok = $true; Count = 6; Src = $script:pdfEditSrc }
            $th = Join-Path $env:TEMP 'harry-pdf-teste\thumbs'
            foreach ($i in 1..6) { $png = Join-Path $th ('p{0:D4}.png' -f $i); if (Test-Path -LiteralPath $png) { Handle-Msg @{ T = 'pdfthumb'; Seq = $script:pdfSeq; I = $i; File = $png } } }
            if ($script:pdfPages.Count -ne 6) { throw 'as páginas não apareceram' }
            $ui.PdfPages.SelectedIndex = 2
            & $clique 'PdfRotRBtn'
            if ($script:pdfPages[2].Rot -ne 90) { throw 'girar não funcionou' }
            & $clique 'PdfMoveLBtn'
            if ($script:pdfPages[1].N -ne 3) { throw 'mover não funcionou' }
            $o = Get-PdfEditOpt
            if ($o.Order -ne '1,3,2,4,5,6' -or @($o.Rot)[0] -ne '90:2') { throw "opções erradas: $($o.Order) / $($o.Rot)" }
            $ui.PdfPages.SelectedIndex = 5
            & $clique 'PdfDelBtn'
            if ($script:pdfPages.Count -ne 5) { throw 'apagar não funcionou' }
            & $clique 'PdfResetBtn'
            if ($script:pdfPages.Count -ne 6) { throw 'desfazer não funcionou' }
            $ui.PdfPages.SelectedIndex = 1
            Handle-PdfDone @{ T = 'pdfdone'; Ok = $true; Op = 'pages'; Out = (Join-Path $env:TEMP 'harry-pdf-teste\e.pdf'); Files = @() }
            foreach ($mo in @('PdfModeMerge', 'PdfModeSplit', 'PdfModeImg', 'PdfModeLock', 'PdfModeEdit')) { $ui[$mo].IsChecked = $true }
        }
        Self-Step 'visual: rolagem, chaves e barra de status' {
            if (-not $win.Resources.Contains([System.Windows.Controls.Primitives.ScrollBar])) { throw 'estilo da barra de rolagem não carregou' }
            $old = @($ui.Progress.IsIndeterminate, $script:busy)
            $ui.Progress.IsIndeterminate = $false; $script:busy = $false
            Update-StatusBar
            if ($ui.Progress.Visibility -ne 'Collapsed') { throw 'a barrinha não sumiu parada' }
            $ui.StatusText.Text = 'aviso de teste'; $script:statusAt = (Get-Date).AddSeconds(-30)
            Update-StatusBar
            if ($ui.StatusText.Text -ne 'Pronto.') { throw 'o aviso não sumiu sozinho' }
            $ui.Progress.IsIndeterminate = $old[0]; $script:busy = $old[1]
            Update-StatusBar
        }
        Self-Step 'agendar a fila' {
            $t = Get-SchedTime '7h30'; if (-not $t -or $t.ToString('HH:mm') -ne '07:30') { throw "7h30 virou $t" }
            if (Get-SchedTime '25:00') { throw 'aceitou 25:00' }
            if ((Get-SchedTime '7').ToString('HH:mm') -ne '07:00') { throw '7 não virou 07:00' }
            $ui.NavDownload.IsChecked = $true
            $ui.SchedTime.Text = '3:15'
            $ui.SchedChk.IsChecked = $true
            if (-not $script:schedAt -or $script:schedAt -le (Get-Date)) { throw 'não agendou' }
            if ($ui.SchedTime.Text -ne '03:15') { throw "horário não ficou 03:15: $($ui.SchedTime.Text)" }
            if ("$($ui.DownloadBtn.Content)" -ne 'Adicionar à fila') { throw "botão: $($ui.DownloadBtn.Content)" }
            $script:schedAt = (Get-Date).AddSeconds(-1)
            Test-ScheduleDue
            if ($script:schedAt -or $ui.SchedChk.IsChecked) { throw 'não começou na hora' }
            if ("$($ui.DownloadBtn.Content)" -ne 'Baixar agora') { throw "botão depois: $($ui.DownloadBtn.Content)" }
        }
        Self-Step 'conversor de vídeo e áudio' {
            if (-not (Test-Path -LiteralPath (Join-Path $Tools 'ffmpeg.exe'))) { Ensure-Tools }
            $d = Join-Path $env:TEMP 'harry-conv-teste'
            if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            $src = Join-Path $d 'vídeo de teste.mkv'
            $p = Start-Process -FilePath (Join-Path $Tools 'ffmpeg.exe') -ArgumentList @('-y', '-f', 'lavfi', '-i', 'testsrc=duration=3:size=320x240:rate=15', '-f', 'lavfi', '-i', 'sine=frequency=440:duration=3', '-shortest', '-c:v', 'libx264', '-c:a', 'aac', "`"$src`"") -WindowStyle Hidden -PassThru -Wait
            if (-not (Test-Path -LiteralPath $src)) { throw 'não consegui criar o vídeo de teste' }
            $pcts = New-Object System.Collections.Generic.List[int]
            foreach ($fmt in @('mp4', 'mp3', 'm4a', 'wav')) {
                $out = Join-Path $d "saida.$fmt"
                Convert-Media $src $out $fmt 192 $null { param($x) $pcts.Add($x) }
                if (-not (Test-Path -LiteralPath $out) -or (Get-Item -LiteralPath $out).Length -lt 1000) { throw "não converteu para $fmt" }
            }
            $sec = Get-MediaSeconds (Join-Path $d 'saida.mp3')
            if ($sec -lt 2 -or $sec -gt 4) { throw "duração do MP3 estranha: $sec" }
            $falhou = $false; try { Convert-Media (Join-Path $d 'saida.mp3') (Join-Path $d 'x.mp3') 'mp3' 192 @{ Cancel = $true; Proc = $null } $null } catch { $falhou = $true }
            if (-not $falhou) { throw 'cancelar não funcionou' }
            $script:selfLog.Add("INFO  conversor: $($pcts.Count) avisos de andamento")
            # Diminuir: vídeo "pesado" (com chuvisco) de ~3 MB para 1 MB
            $pesado = Join-Path $d 'pesado.mp4'
            [void](Start-Process -FilePath (Join-Path $Tools 'ffmpeg.exe') -ArgumentList @('-y', '-f', 'lavfi', '-i', 'testsrc2=size=1280x720:rate=30,noise=alls=60:allf=t', '-f', 'lavfi', '-i', 'sine=frequency=330:duration=8', '-t', '8', '-c:v', 'libx264', '-b:v', '4M', '-c:a', 'aac', "`"$pesado`"") -WindowStyle Hidden -PassThru -Wait)
            $antes = (Get-Item -LiteralPath $pesado).Length
            if ($antes -lt 2MB) { throw "vídeo de teste ficou pequeno demais ($antes)" }
            $menor = Join-Path $d 'pesado (menor).mp4'
            $pc2 = New-Object System.Collections.Generic.List[int]
            $tam = Compress-Video $pesado $menor 1 $null { param($x) $pc2.Add($x) }
            if ($tam -gt 1MB -or (Get-Item -LiteralPath $menor).Length -gt 1MB) { throw "não ficou abaixo de 1 MB: $tam" }
            if ($tam -lt 300KB) { throw "ficou pequeno demais: $tam" }
            if ((Get-MediaSeconds $menor) -lt 7) { throw 'o vídeo diminuído ficou curto' }
            if (($pc2 | Measure-Object -Maximum).Maximum -lt 60) { throw 'o andamento não passou da metade' }
            $longo = $false; try { [void](Compress-Video $pesado (Join-Path $d 'x.mp4') 0.05 $null $null) } catch { $longo = "$_" -match 'longo demais' }
            if (-not $longo) { throw 'não avisou que não cabe' }
            $script:selfLog.Add("INFO  diminuir: $([math]::Round($antes / 1KB)) KB -> $([math]::Round($tam / 1KB)) KB")
            $ui.NavConv.IsChecked = $true
            $txt = Join-Path $d 'nota.txt'; [IO.File]::WriteAllText($txt, 'x')
            Add-ConvFiles @($src, $txt, (Join-Path $d 'saida.mp3'))
            if ($script:convItems.Count -ne 2) { throw "lista do conversor com $($script:convItems.Count) itens" }
            $ui.ConvSmall.IsChecked = $true
            if ($ui.ConvSizeRow.Visibility -ne 'Visible') { throw 'tamanho máximo não apareceu' }
            $ui.ConvSize.SelectedIndex = 4; $ui.ConvSizeMB.Text = '7,5'
            if ((Get-ConvSizeMB) -ne 7.5) { throw "tamanho digitado: $(Get-ConvSizeMB)" }
            $ui.ConvSize.SelectedIndex = 1
            if ((Get-ConvSizeMB) -ne 25) { throw 'tamanho do Gmail errado' }
            $ui.ConvSize.SelectedIndex = 0
            $ui.ConvMp3.IsChecked = $true
            if ($ui.ConvBrRow.Visibility -ne 'Visible') { throw 'qualidade do MP3 não apareceu' }
            Set-ConvBusy $true
            Handle-Msg @{ T = 'convprog'; I = 1; N = 2; Path = $src; Pct = 50; Name = 'vídeo de teste.mkv' }
            if ([int]$ui.ConvProgress.Value -ne 25) { throw "andamento: $($ui.ConvProgress.Value)" }
            Handle-Msg @{ T = 'convdone'; Res = @(@{ In = $src; Out = (Join-Path $d 'saida.mp3'); Ok = $true }); Cancel = $false }
            if ($ui.ConvOpenBtn.Visibility -ne 'Visible') { throw 'botão de abrir não apareceu' }
            $ui.ConvMp4.IsChecked = $true
        }
        Self-Step 'pdf: numerar, marca d''água e PDF em imagens' {
            $d = Join-Path $env:TEMP 'harry-pdf-teste'
            $b = Join-Path $d 'b.pdf'
            $o = Join-Path $d 'numerado.pdf'
            [void](Invoke-PdfOp 'stamp' @($b) $o @{ Numbers = $true; Start = 2; Format = 'de'; Pos = 'center'; Mark = 'CONFIDENCIAL ÇÃO' })
            if ((Get-PdfPageCount $o) -ne 6) { throw 'número de páginas mudou' }
            [void](Invoke-Qpdf @('--check', $o))
            $t1 = Join-Path $d 'th-orig'; $t2 = Join-Path $d 'th-num'
            [void](Save-PdfThumbs $b $t1 120 { param($i, $n, $png) })
            [void](Save-PdfThumbs $o $t2 120 { param($i, $n, $png) })
            foreach ($i in 1..2) {
                $h1 = (Get-FileHash -LiteralPath (Join-Path $t1 ('p{0:D4}.png' -f $i))).Hash
                $h2 = (Get-FileHash -LiteralPath (Join-Path $t2 ('p{0:D4}.png' -f $i))).Hash
                if ($h1 -eq $h2) { throw "a página $i ficou igual (nada foi desenhado)" }
            }
            $o2 = Join-Path $d 'so-numero.pdf'
            [void](Invoke-PdfOp 'stamp' @($b) $o2 @{ Numbers = $true; Start = 1; Format = 'num'; Pos = 'topright'; Mark = $null })
            if ((Get-PdfPageCount $o2) -ne 6) { throw 'só número: páginas erradas' }
            $im = @(Invoke-PdfOp 'toimages' @($b) (Join-Path $d 'imgs-jpg') @{ Fmt = 'jpg'; Dpi = 150 })
            if ($im.Count -ne 6 -or -not ($im[0] -like '*.jpg')) { throw "PDF em JPG deu $($im.Count)" }
            $rd = [IO.File]::OpenRead($im[0]); $fr = [System.Windows.Media.Imaging.BitmapFrame]::Create($rd, 'None', 'OnLoad'); $rd.Dispose()
            if ($fr.PixelWidth -lt 1100 -or $fr.PixelWidth -gt 1350) { throw "150 DPI deu largura $($fr.PixelWidth)" }
            $im2 = @(Invoke-PdfOp 'toimages' @($b) (Join-Path $d 'imgs-png') @{ Fmt = 'png'; Dpi = 96 })
            if ($im2.Count -ne 6 -or -not ($im2[5] -like '*.png')) { throw 'PDF em PNG falhou' }
            $ui.NavPdf.IsChecked = $true; $ui.PdfModeStamp.IsChecked = $true; Set-StampFile $b
            $ui.PdfMarkChk.IsChecked = $true
            $op = Get-StampOpt
            if (-not $op.Numbers -or $op.Mark -ne 'CONFIDENCIAL') { throw 'opções da tela erradas' }
            $ui.PdfMarkChk.IsChecked = $false
        }
        Self-Step 'livros grátis (tela)' {
            $ui.NavBooks.IsChecked = $true
            $script:bookSeq++
            Handle-Msg @{ T = 'books'; Seq = $script:bookSeq; Ok = $true; Errs = @(); Items = @(
                @{ Src = 'Project Gutenberg'; Id = '55752'; Title = 'Dom Casmurro'; Author = 'Machado de Assis'; Year = ''; Lang = 'pt'; Cover = ''; Epub = 'https://exemplo/x.epub'; Txt = 'https://exemplo/x.txt'; Pdf = ''; Page = 'https://www.gutenberg.org/ebooks/55752' },
                @{ Src = 'Internet Archive'; Id = 'teste'; Ia = @('teste'); Title = 'Livro de teste'; Author = 'Autor'; Year = '1900'; Lang = 'por'; Cover = ''; Epub = ''; Txt = ''; Pdf = ''; Page = 'https://openlibrary.org/works/OL1W'; Checked = $true }) }
            if ($script:bookItems.Count -ne 2) { throw 'os resultados não apareceram' }
            $ui.BookList.SelectedIndex = 0
            if ($ui.BookEpubBtn.Visibility -ne 'Visible' -or $ui.BookPdfBtn.Visibility -ne 'Collapsed') { throw 'botões do livro errados' }
            $ui.BookList.SelectedIndex = 1
            Handle-Msg @{ T = 'bookfiles'; Key = 'teste'; Files = @{ Id = 'teste'; Pdf = 'https://exemplo/x.pdf'; Epub = ''; Txt = '' } }
            if ($ui.BookPdfBtn.Visibility -ne 'Visible' -or $ui.BookEpubBtn.Visibility -ne 'Collapsed') { throw 'formatos do Internet Archive não apareceram' }
            $ui.BookList.SelectedIndex = 0
        }
        if ($env:HARRY_NETTEST -ne '1') {
            Self-Step 'livros grátis (busca de verdade)' {
                $r = Find-Books 'machado de assis' $true
                $g = @($r.Items | Where-Object { $_.Src -eq 'Project Gutenberg' -and $_.Epub })
                $a = @($r.Items | Where-Object { $_.Src -eq 'Internet Archive' })
                $script:selfLog.Add("INFO  livros: Gutenberg $($g.Count), Internet Archive $($a.Count), avisos: $(@($r.Errs) -join ' | ')")
                $env:HARRY_NO_GUTENDEX = '1'
                try { $rb = Find-Books 'dom casmurro' $true } finally { Remove-Item Env:HARRY_NO_GUTENDEX -ErrorAction SilentlyContinue }
                $gb = @($rb.Items | Where-Object { $_.Src -eq 'Project Gutenberg' })
                $script:selfLog.Add("INFO  livros (plano B do Gutenberg): $($gb.Count) resultado(s); primeiro: $(if ($gb) { "$($gb[0].Title) / $($gb[0].Author) / $($gb[0].Id)" }); avisos: $(@($rb.Errs) -join ' | ')")
                if ($g.Count + $a.Count -lt 1) { throw "a busca não achou nada ($(@($r.Errs) -join ' | '))" }
                $d = Join-Path $env:TEMP 'harry-livros-teste'
                New-Item -ItemType Directory -Force -Path $d | Out-Null
                if ($g.Count -gt 0) {
                    $dest = Join-Path $d 'livro.epub'
                    $recusou = $false
                    try { Save-Book $g[0].Epub $dest }
                    catch {
                        # O Project Gutenberg costuma recusar computadores de servidores (como o do teste); em casa funciona
                        if ("$($_.Exception.Message)" -match '\((403|429|503)\)') { $recusou = $true; $script:selfLog.Add("INFO  livros: o Gutenberg recusou o computador de teste ($($_.Exception.Message))") } else { throw }
                    }
                    if (-not $recusou) {
                        $bytes = [IO.File]::ReadAllBytes($dest)
                        if ($bytes.Length -lt 10000 -or $bytes[0] -ne 0x50 -or $bytes[1] -ne 0x4B) { throw "o EPUB não veio certo ($($bytes.Length) bytes)" }
                        $script:selfLog.Add("INFO  livros: baixou do Gutenberg '$($g[0].Title)' ($([math]::Round($bytes.Length / 1KB)) KB)")
                    }
                }
                if ($a.Count -gt 0) {
                    $f = $null
                    foreach ($x in ($a | Select-Object -First 4)) { $f = Get-IaBookFiles $x.Ia; if ($f) { break } }
                    if (-not $f) { throw 'nenhum dos livros do Internet Archive tinha arquivo liberado' }
                    $script:selfLog.Add("INFO  livros: Internet Archive: PDF=$([bool]$f.Pdf) EPUB=$([bool]$f.Epub) TXT=$([bool]$f.Txt)")
                    if ($f.Txt) {
                        $dt = Join-Path $d 'livro.txt'
                        try {
                            Save-Book $f.Txt $dt
                            $script:selfLog.Add("INFO  livros: baixou do Internet Archive o texto ($([math]::Round((Get-Item $dt).Length / 1KB)) KB)")
                        } catch {
                            if ("$($_.Exception.Message)" -match '\((403|429|503)\)') { $script:selfLog.Add("INFO  livros: o Internet Archive recusou agora ($($_.Exception.Message))") } else { throw }
                        }
                    }
                }
            }
        }
        Self-Step 'Word em PDF' {
            $d = Join-Path $env:TEMP 'harry-word-teste'
            if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            # Um .docx de verdade, montado à mão (duas páginas, com acentos)
            Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
            $docx = Join-Path $d 'Relatório de teste.docx'
            $z = [IO.Compression.ZipFile]::Open($docx, 'Create')
            $put = { param($n, $t) $e = $z.CreateEntry($n); $sw = New-Object IO.StreamWriter($e.Open(), (New-Object Text.UTF8Encoding $false)); $sw.Write($t); $sw.Dispose() }
            & $put '[Content_Types].xml' '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>'
            & $put '_rels/.rels' '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>'
            & $put 'word/document.xml' '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body><w:p><w:r><w:rPr><w:b/><w:sz w:val="40"/></w:rPr><w:t>Relatório de teste</w:t></w:r></w:p><w:p><w:r><w:t>Olá! Acentuação: ação, coração, pão.</w:t></w:r></w:p><w:p><w:r><w:br w:type="page"/></w:r></w:p><w:p><w:r><w:t>Segunda página.</w:t></w:r></w:p></w:body></w:document>'
            $z.Dispose()
            $ui.NavPdf.IsChecked = $true; $ui.PdfModeWord.IsChecked = $true
            [void](Add-PdfListFiles $script:pdfDocs @($docx, (Join-Path $env:TEMP 'harry-pdf-teste\a.pdf')) $PdfDocExt)
            if ($script:pdfDocs.Count -ne 1) { throw 'a lista aceitou o que não é documento' }
            $eng = Get-WordEngine
            if (-not $eng) {
                if ($ui.PdfWordGetLoBtn.Visibility -ne 'Visible') { throw 'não ofereceu baixar o LibreOffice' }
                $script:selfLog.Add('INFO  Word em PDF: sem Word nem LibreOffice neste computador (teste da conversão pulado)')
            } else {
                $out = @(Invoke-PdfOp 'word' @($docx) $d @{})
                if ($out.Count -ne 1 -or -not (Test-Path -LiteralPath $out[0])) { throw 'não criou o PDF' }
                $np = Get-PdfPageCount $out[0]
                if ($np -ne 2) { throw "o PDF saiu com $np página(s), esperava 2" }
                $out2 = @(Invoke-PdfOp 'word' @($docx) $d @{})
                if ([IO.Path]::GetFileName($out2[0]) -ne 'Relatório de teste (2).pdf') { throw "não evitou sobrescrever: $($out2[0])" }
                $script:selfLog.Add("INFO  Word em PDF com $($eng.Name): $np páginas, $([math]::Round((Get-Item $out[0]).Length / 1KB)) KB")
            }
            $script:pdfDocs.Clear()
        }
        Self-Step 'menu do botão direito e pedidos' {
            Set-ContextMenu $true
            $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes\SystemFileAssociations\.pdf\shell\HarryDownloads')
            if (-not $k -or $k.GetValue('ExtendedSubCommandsKey') -ne 'HarryDownloads.Menu.pdf') { throw 'menu do PDF não foi criado' }
            $k.Close()
            $c = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes\HarryDownloads.Menu.media\shell\01_converter\command')
            if (-not $c -or "$($c.GetValue(''))" -notmatch '-Acao converter -Arquivo "%1"') { throw "comando errado: $(if ($c) { $c.GetValue('') })" }
            $c.Close()
            $d = Join-Path $env:TEMP 'harry-pdf-teste'
            $script:pdfMerge.Clear(); $script:convItems.Clear()
            New-Item -ItemType Directory -Force -Path $InboxDir | Out-Null
            $k2 = 0
            foreach ($par in @(@('pdf-juntar', (Join-Path $d 'a.pdf')), @('pdf-juntar', (Join-Path $d 'b.pdf')), @('converter', (Join-Path $env:TEMP 'harry-conv-teste\saida.mp3')))) {
                $k2++; [IO.File]::WriteAllLines((Join-Path $InboxDir "teste$k2.txt"), [string[]]$par, (New-Object Text.UTF8Encoding $false))
            }
            if (-not (Process-Inbox)) { throw 'não leu os pedidos' }
            if ($script:pdfMerge.Count -ne 2) { throw "juntar recebeu $($script:pdfMerge.Count)" }
            if ($script:convItems.Count -ne 1 -or -not $ui.NavConv.IsChecked) { throw 'converter não recebeu o arquivo' }
            if (@(Get-ChildItem -LiteralPath $InboxDir -Filter *.txt).Count) { throw 'os pedidos não foram apagados' }
            Set-ContextMenu $false
            if ([Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes\SystemFileAssociations\.pdf\shell\HarryDownloads')) { throw 'o menu não saiu' }
            $script:pdfMerge.Clear(); $script:convItems.Clear()
        }
        Self-Step 'busca rápida (Ctrl+K)' {
            Show-Palette
            if ($ui.Palette.Visibility -ne 'Visible') { throw 'não abriu' }
            $ui.PaletteBox.Text = 'juntar pdf'
            if (@($ui.PaletteList.ItemsSource)[0].Nome -ne 'Juntar PDFs') { throw "primeiro resultado: $(@($ui.PaletteList.ItemsSource)[0].Nome)" }
            $ui.PaletteBox.Text = 'marca dagua'
            if (@($ui.PaletteList.ItemsSource).Count -lt 1) { throw 'não achou marca d''água sem acento' }
            $ui.PaletteBox.Text = 'mp3'
            if (-not (@($ui.PaletteList.ItemsSource) | Where-Object { $_.Nome -eq 'Extrair o áudio em MP3' })) { throw 'não achou MP3' }
            $ui.PaletteBox.Text = 'xyzxyz'
            if ($ui.PaletteEmpty.Visibility -ne 'Visible') { throw 'não avisou que não achou' }
            $ui.PaletteBox.Text = 'juntar'
            Invoke-PaletteItem $ui.PaletteList.SelectedItem
            if ($ui.Palette.Visibility -ne 'Collapsed' -or -not $ui.NavPdf.IsChecked -or -not $ui.PdfModeMerge.IsChecked) { throw 'não abriu Juntar PDFs' }
            foreach ($it in $PaletteItems) { if (-not $it.A) { throw "item sem ação: $($it.Nome)" } }
        }
        Self-Step 'canva' {
            $f = Join-Path $env:TEMP 'harry-canva-teste.mp3'
            [IO.File]::WriteAllBytes($f, [byte[]](1..20))
            $script:Cfg.CanvaTip = $true
            $h = [pscustomobject]@{ Arquivo = $f; Titulo = 't' }
            $script:canvaOpened = $null
            function Open-InCanva([string]$x) { $script:canvaOpened = $x }
            Use-InCanva $h
            if ($script:canvaOpened -ne $f) { throw 'não abriu o Canva para MP3' }
            Remove-Item Function:\Open-InCanva
        }
        Self-Step 'prévia do envio' {
            $ui.NavSend.IsChecked = $true
            $img = Join-Path $env:TEMP 'harry-previa-teste.png'
            $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap(60, 40, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
            $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
            $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
            $fs = [IO.File]::Create($img); $enc.Save($fs); $fs.Dispose()
            Add-SendPaths @($img)
            $ui.SendList.SelectedIndex = 0
            if (-not $ui.SendThumb.Source) { throw 'a prévia da imagem não apareceu' }
            $script:sendFiles.Clear(); Update-SendTotal
        }
        Self-Step 'relato no GitHub' {
            $u = Get-GitHubReportUrl
            if ($u -notmatch '^https://github\.com/.+/issues/new\?title=') { throw "endereço errado: $u" }
            if ($env:USERNAME -and $u.Contains([Uri]::EscapeDataString($env:USERNAME))) { throw 'o nome do usuário apareceu no relato' }
        }
        Self-Step 'perfis de um clique' {
            $ui.NavDownload.IsChecked = $true
            $ui.UrlBox.Text = ''
            Apply-Profile 'carro'
            if (-not $ui.OptMp3.IsChecked -or $ui.BitrateBox.SelectedIndex -ne 0) { throw 'perfil carro errado' }
            Apply-Profile 'whats'
            if (-not $ui.OptVideo.IsChecked -or $ui.QualityBox.SelectedIndex -ne 3) { throw 'perfil WhatsApp errado' }
            Apply-Profile 'melhor'
        }
        Self-Step 'fila salva' {
            $env:HARRY_QUEUETEST = '1'
            $it = New-QItem 'https://vimeo.com/76979871' 'mp3' '' '192' $false $false $null $null $null 'fila teste'
            $script:queue.Add($it)
            Save-Queue
            if (-not (Test-Path -LiteralPath $QueuePath)) { throw 'fila.json não foi criado' }
            [void]$script:queue.Remove($it)
            $n = Restore-Queue
            if ($n -ne 1) { throw "retomou $n itens" }
            $volta = @($script:queue | Where-Object { $_.Url -eq 'https://vimeo.com/76979871' })
            foreach ($v in $volta) { [void]$script:queue.Remove($v) }
            Save-Queue
            if (Test-Path -LiteralPath $QueuePath) { throw 'fila.json não foi apagado com a fila vazia' }
            $env:HARRY_QUEUETEST = ''
        }
        Self-Step 'assistente' {
            $st = New-Wizard
            $st.WzNext.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
            if ($st.Page -ne 2) { throw 'não foi para o passo 2' }
            $st.WzColors.Children[1].RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
            if ($script:Cfg.Accent -ne 'azul') { throw 'a cor não mudou' }
            $st.WzNext.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
            if ($st.Page -ne 3) { throw 'não foi para o passo 3' }
            $st.Win.Close()
            $script:Cfg.Accent = 'roxo'; Apply-Theme
        }
        Self-Step 'painel do dono' {
            Set-OwnerTab $true
            Handle-OwnerStats @{ T = 'own'; Ok = $true; Lista = @(@{ Versao = 'v1.0.0'; Data = '2026-12-01T10:00:00Z'; Zip = 7; Exe = 3 }, @{ Versao = 'v0.9.0'; Data = '2026-11-30T10:00:00Z'; Zip = 5; Exe = 2 }) }
            if ($ui.OwnDevices.Text -ne '7' -or $ui.OwnInstalls.Text -ne '5' -or $ui.OwnUpdates.Text -ne '12') { throw "números errados: $($ui.OwnDevices.Text)/$($ui.OwnInstalls.Text)/$($ui.OwnUpdates.Text)" }
            Set-OwnerTab $false
        }
        Self-Step 'tempo de abertura' { $script:selfLog.Add("INFO  janela aberta em $($script:openMs) ms (partes internas: $($script:typesFrom) em $($script:tTypes) ms; janela montada em $($script:tXaml) ms)") }
        Self-Step 'fotos da tela' {
            $dir = Join-Path $env:TEMP 'harry-capturas'
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            $paineis = @(@('NavDownload', '1-baixar'), @('NavMovies', '2-filmes'), @('NavChannels', '3-canais'), @('NavSend', '4-enviar'), @('NavBooks', '2b-livros'), @('NavPdf', '4b-pdf'), @('NavConv', '4c-converter'), @('NavWatch', '5-onde-assistir'), @('NavHistory', '6-historico'), @('NavTutorials', '7-tutoriais'), @('NavSettings', '8-configuracoes'), @('NavOwner', '9-painel-do-dono'))
            $ui.NavOwner.Visibility = 'Visible'
            Handle-OwnerStats @{ T = 'own'; Ok = $true; Lista = @(@{ Versao = 'v1.10.0'; Data = '2026-12-01T10:00:00Z'; Zip = 14; Exe = 6 }, @{ Versao = 'v1.9.0'; Data = '2026-12-01T09:00:00Z'; Zip = 22; Exe = 9 }, @{ Versao = 'v1.8.5'; Data = '2026-11-30T10:00:00Z'; Zip = 19; Exe = 4 }) }
            try { $ui.OwnList.SelectedIndex = 1 } catch {}
            try { $ui.TutList.SelectedIndex = 2 } catch {}
            try { $ui.HistList.SelectedIndex = 0 } catch {}
            # Fila com dois cartões para a foto
            $thumbFoto = Join-Path $env:TEMP 'harry-pdf-teste\thumbs\p0002.png'
            $qa = New-QItem 'https://www.youtube.com/watch?v=foto1' 'video' '1080' '192' $false $false $null $null $null 'Vídeo de exemplo: como fazer pão caseiro'
            $qa.State = 'done'; $qa.Status = 'Concluído'; $qa.Percent = 100; if (Test-Path -LiteralPath $thumbFoto) { $qa.Thumb = $thumbFoto }
            $qb = New-QItem 'https://www.youtube.com/watch?v=foto2' 'mp3' '' '320' $false $false $null $null $null 'Podcast semanal: episódio 42'
            $qb.Status = 'Agendado para 02:00'; $qb.Percent = 0
            $script:queue.Add($qa); $script:queue.Add($qb); $ui.QueueCard.Visibility = 'Visible'
            $ui.Progress.IsIndeterminate = $false; $script:busy = $false; $ui.StatusText.Text = 'Pronto.'; Update-StatusBar
            foreach ($tema in @('light', 'dark')) {
                $script:Cfg.Theme = $tema; Apply-Theme
                foreach ($pn in $paineis) {
                    $ui[$pn[0]].IsChecked = $true
                    $win.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::ApplicationIdle)
                    $el = $win.Content
                    $w = [int]$el.ActualWidth; $hh = [int]$el.ActualHeight
                    $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $hh, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
                    $dv = New-Object System.Windows.Media.DrawingVisual
                    $dc = $dv.RenderOpen()
                    $ret = New-Object System.Windows.Rect(0, 0, $w, $hh)
                    $dc.DrawRectangle($win.Background, $null, $ret)
                    $dc.DrawRectangle((New-Object System.Windows.Media.VisualBrush($el)), $null, $ret)
                    $dc.Close()
                    $rtb.Render($dv)
                    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
                    $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
                    $fs = [IO.File]::Create((Join-Path $dir "$($pn[1])-$tema.png")); $enc.Save($fs); $fs.Dispose()
                }
            }
            # Busca rápida aberta e a fila em cartões (tema escuro)
            $script:Cfg.Theme = 'dark'; Apply-Theme
            $ui.NavDownload.IsChecked = $true
            $fotoExtra = {
                param([string]$nome)
                $win.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::ApplicationIdle)
                $el = $win.Content
                $w = [int]$el.ActualWidth; $hh = [int]$el.ActualHeight
                $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $hh, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
                $dv = New-Object System.Windows.Media.DrawingVisual
                $dc = $dv.RenderOpen()
                $ret = New-Object System.Windows.Rect(0, 0, $w, $hh)
                $dc.DrawRectangle($win.Background, $null, $ret)
                $dc.DrawRectangle((New-Object System.Windows.Media.VisualBrush($el)), $null, $ret)
                $dc.Close()
                $rtb.Render($dv)
                $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
                $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
                $fs = [IO.File]::Create((Join-Path $dir $nome)); $enc.Save($fs); $fs.Dispose()
            }
            $ui.SchedChk.IsChecked = $true
            $ui.PanelDownload.ScrollToVerticalOffset(330)
            & $fotoExtra '1b-fila-dark.png'
            $ui.SchedChk.IsChecked = $false
            $ui.PanelDownload.ScrollToVerticalOffset(0)
            Show-Palette; $ui.PaletteBox.Text = 'pdf'
            $win.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::ApplicationIdle)
            $el = $win.Content
            $w = [int]$el.ActualWidth; $hh = [int]$el.ActualHeight
            $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $hh, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
            $dv = New-Object System.Windows.Media.DrawingVisual
            $dc = $dv.RenderOpen()
            $ret = New-Object System.Windows.Rect(0, 0, $w, $hh)
            $dc.DrawRectangle($win.Background, $null, $ret)
            $dc.DrawRectangle((New-Object System.Windows.Media.VisualBrush($el)), $null, $ret)
            $dc.Close()
            $rtb.Render($dv)
            $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
            $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
            $fs = [IO.File]::Create((Join-Path $dir '0-busca-dark.png')); $enc.Save($fs); $fs.Dispose()
            Hide-Palette
            [void]$script:queue.Remove($qa); [void]$script:queue.Remove($qb)
            $script:Cfg.Theme = 'auto'; Apply-Theme; $ui.NavDownload.IsChecked = $true; $ui.NavOwner.Visibility = 'Collapsed'
            $script:selfLog.Add("INFO  fotos da tela: $((Get-ChildItem $dir -Filter *.png).Count)")
        }
        Self-Step 'novidades (montagem)' { if (@($Novidades.Keys)[0] -ne $AppVersion) { throw "a primeira versão em Novidades não é $AppVersion" } }
        Self-Step 'status' { Handle-Msg @{ T = 'prog'; S = 'teste'; V = 50 }; Handle-Msg @{ T = 'log'; V = 'teste' } }
        $out = Join-Path $env:TEMP 'harry-selftest.txt'
        if ($env:HARRY_NETTEST -eq '1') {
            # Teste de download de verdade: 3 itens na fila, 3 ao mesmo tempo
            $script:Out = Join-Path $env:TEMP 'harry-downloads-teste'
            $script:netOut = $out
            $script:Cfg.Parallel = 3; $script:Cfg.Organize = $true
            Start-Bg $JobTools @{ Deno = $false } 'tools'
            foreach ($t in @(@('https://download.samplelib.com/mp4/sample-5s.mp4', 'video'), @('https://download.samplelib.com/mp4/sample-5s.mp4', 'mp3'), @('https://download.samplelib.com/mp4/sample-10s.mp4', 'm4a'))) {
                Add-QueueItem (New-QItem $t[0] $t[1] '720' '192' $false $false $null $null $null "teste $($t[1])")
            }
            $script:netStart = Get-Date
            $script:netTimer = New-Object System.Windows.Threading.DispatcherTimer
            $script:netTimer.Interval = [TimeSpan]::FromSeconds(3)
            $script:netTimer.Add_Tick({
                $left = @($script:queue | Where-Object { $_.State -in @('pending', 'running') }).Count
                if ($left -gt 0 -and ((Get-Date) - $script:netStart).TotalMinutes -lt 8) { return }
                # depois dos downloads: envia o MP3 baixado pelos dois serviços de envio
                if (-not $script:ownTried) { $script:ownTried = $true; Start-OwnerStats }
                if (-not $script:netX) { $script:netX = @(@('gofile', '', ''), @('gofile', '', 'deno-nome'), @('gofile', '', 'bloq'), @('gofile', '', 'bloq2')); $script:netXi = 0 }
                if ($script:sending -and ((Get-Date) - $script:netStart).TotalMinutes -lt 12) { return }
                if ($script:netXi -gt 0) { $script:selfLog.Add("ENVIO $($script:netX[$script:netXi - 1][0]) $($script:netX[$script:netXi - 1][2]): $($ui.SendStatus.Text) | link: $(if ($ui.SendResult.Visibility -eq 'Visible') { $ui.SendLink.Text } else { '-' })") }
                if ($script:netXi -lt $script:netX.Count) {
                    $mp3 = Get-ChildItem -LiteralPath $script:Out -Recurse -Filter '*.mp3' -File | Select-Object -First 1
                    if ($mp3) {
                        $o = $script:netX[$script:netXi]; $script:netXi++
                        $ui.SendResult.Visibility = 'Collapsed'
                        $env:HARRY_FORCE_DENO = if ($o[2] -like 'deno*') { '1' } else { '' }
                        $env:HARRY_FAIL_HOSTS = switch ($o[2]) { 'bloq' { 'upload.gofile.io' } 'bloq2' { 'upload.gofile.io,temp.sh' } default { '' } }
                        $arq = $mp3.FullName
                        if ($o[2] -eq 'deno-nome') { $d = Join-Path $env:TEMP 'Músicas, ção'; New-Item -ItemType Directory -Force -Path $d | Out-Null; $arq = Join-Path $d 'Olá, canção (teste) ção.mp3'; Copy-Item -LiteralPath $mp3.FullName -Destination $arq -Force }
                        Start-Transfer @($arq) $o[0] $o[1] 'teste'
                        return
                    }
                }
                $script:netTimer.Stop()
                $script:selfLog.Add("PAINEL DO DONO: dispositivos=$($ui.OwnDevices.Text) instalador=$($ui.OwnInstalls.Text) atualizacoes=$($ui.OwnUpdates.Text) | $($ui.OwnStatus.Text)")
                foreach ($q in $script:queue) { $script:selfLog.Add("DOWNLOAD $($q.State) | $($q.Kind) | $($q.Title) | $($q.Status)") }
                if (Test-Path -LiteralPath $script:Out) { Get-ChildItem -LiteralPath $script:Out -Recurse -File | ForEach-Object { $script:selfLog.Add("ARQUIVO $($_.FullName.Substring($script:Out.Length)) ($($_.Length) bytes)") } }
                $script:selfLog.Add('--- detalhes ---')
                foreach ($l in ($ui.LogBox.Text -split "`r?`n" | Select-Object -Last 60)) { $script:selfLog.Add($l) }
                $script:selfLog.Add("TOTAL_FALHAS=$($script:selfFail)")
                [IO.File]::WriteAllLines($script:netOut, $script:selfLog, [Text.Encoding]::UTF8)
                Quit-App
            })
            $script:netTimer.Start()
            $guard.Stop()
            return
        }
        $script:selfLog.Add("TOTAL_FALHAS=$($script:selfFail)")
        [IO.File]::WriteAllLines($out, $script:selfLog, [Text.Encoding]::UTF8)
        Quit-App
    })
    $win.Add_ContentRendered({
        if ($env:HARRY_OPENTIME -eq '1') { [IO.File]::WriteAllText((Join-Path $env:TEMP 'harry-abertura.txt'), "$($script:openMs)"); Quit-App; return }
        $selfTimer.Start()
    })
    $guard = New-Object System.Windows.Threading.DispatcherTimer
    $guard.Interval = [TimeSpan]::FromSeconds(90)
    $guard.Add_Tick({ $guard.Stop(); [IO.File]::AppendAllText((Join-Path $env:TEMP 'harry-selftest.txt'), "TEMPO ESGOTADO`r`n"); Quit-App })
    $guard.Start()
}

# Rede de segurança: um erro em algum botão não fecha o programa, só fica registrado
$win.Dispatcher.Add_UnhandledException({
    param($s, $e)
    $ex = $e.Exception
    $txt = "$($ex.Message)"
    try { if ($ex.ErrorRecord) { $txt += " (linha $($ex.ErrorRecord.InvocationInfo.ScriptLineNumber))" } } catch {}
    Write-LogFile "Erro inesperado: $txt"
    try { Add-Log "Erro inesperado: $txt" } catch {}
    $e.Handled = $true
})
if ($Tray -and -not $SelfTest) { Write-LogFile 'Aberto junto com o Windows (perto do relógio).' }
else { $win.Show() }
[System.Windows.Threading.Dispatcher]::Run()
