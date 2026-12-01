// Instalador do Harry Downloads: um único .exe para repassar.
// Contém o pacote (HarryDownloads.zip) dentro dele; extrai numa pasta temporária
// e roda a instalação normal (HarryDownloads.ps1 -Install), sem pedir administrador.
using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Text;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("Instalador do Harry Downloads")]
[assembly: AssemblyProduct("Harry Downloads")]
[assembly: AssemblyDescription("Instala o Harry Downloads no seu usuário do Windows")]

static class Instalador {
    [STAThread]
    static int Main() {
        Application.EnableVisualStyles();
        Form f = new Form();
        f.Text = "Harry Downloads";
        f.FormBorderStyle = FormBorderStyle.FixedDialog;
        f.MaximizeBox = false; f.MinimizeBox = false;
        f.StartPosition = FormStartPosition.CenterScreen;
        f.ClientSize = new Size(420, 130);
        f.BackColor = Color.White;
        try { f.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }
        Label l = new Label();
        l.Text = "Instalando o Harry Downloads...\nIsso leva só alguns segundos.";
        l.Font = new Font("Segoe UI", 11f);
        l.SetBounds(24, 20, 380, 50);
        ProgressBar p = new ProgressBar();
        p.Style = ProgressBarStyle.Marquee;
        p.SetBounds(24, 80, 372, 18);
        f.Controls.Add(l); f.Controls.Add(p);

        string erro = null;
        int code = -1;
        Thread t = new Thread(delegate () {
            try { code = Instalar(); }
            catch (Exception ex) { erro = ex.Message; }
            try { f.BeginInvoke(new MethodInvoker(f.Close)); } catch { }
        });
        f.Shown += delegate { t.Start(); };
        Application.Run(f);
        t.Join();

        if (erro != null || code != 0) {
            MessageBox.Show("Não foi possível instalar o Harry Downloads.\n\n" +
                (erro ?? ("Código de saída: " + code)) +
                "\n\nTente de novo. Se continuar, extraia o HarryDownloads.zip e execute \"Instalar Harry Downloads.bat\".",
                "Harry Downloads", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return 1;
        }
        return 0;
    }

    static int Instalar() {
        string dir = Path.Combine(Path.GetTempPath(), "HarryDownloadsInstalador");
        if (Directory.Exists(dir)) { try { Directory.Delete(dir, true); } catch { } }
        Directory.CreateDirectory(dir);
        string zip = Path.Combine(dir, "pacote.zip");
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("pacote.zip"))
        using (FileStream fs = File.Create(zip)) { s.CopyTo(fs); }
        string pasta = Path.Combine(dir, "arquivos");
        ZipFile.ExtractToDirectory(zip, pasta);
        string script = Path.Combine(pasta, "HarryDownloads.ps1");
        if (!File.Exists(script)) throw new Exception("O pacote está incompleto (falta HarryDownloads.ps1).");

        // Fecha o Harry Downloads se estiver aberto e roda a instalação
        string cmd =
            "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | " +
            "Where-Object { $_.CommandLine -like '*HarryDownloads.ps1*' -and $_.ProcessId -ne $PID } | " +
            "ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; " +
            "& '" + script.Replace("'", "''") + "' -Install; exit 0";
        string b64 = Convert.ToBase64String(Encoding.Unicode.GetBytes(cmd));
        string ps = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe");
        ProcessStartInfo psi = new ProcessStartInfo(ps, "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -EncodedCommand " + b64);
        psi.UseShellExecute = false;
        psi.CreateNoWindow = true;
        psi.WorkingDirectory = pasta;
        using (Process pr = Process.Start(psi)) {
            if (!pr.WaitForExit(10 * 60 * 1000)) { try { pr.Kill(); } catch { } throw new Exception("A instalação demorou demais."); }
            return pr.ExitCode;
        }
    }
}
