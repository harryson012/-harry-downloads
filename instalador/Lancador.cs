// Harry Downloads.exe: abre o programa sem janela do PowerShell.
// Mostra na hora uma telinha "Abrindo..." até a janela do programa aparecer.
// Compilado no GitHub (igual para todos) e, como plano B, na própria máquina durante a instalação.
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
