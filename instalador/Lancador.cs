// Harry Downloads.exe: abre o programa sem janela do PowerShell.
// Compilado no GitHub (igual para todos) e, como plano B, na própria máquina durante a instalação.
using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

static class HarryLauncher {
    [STAThread]
    static void Main(string[] args) {
        try {
            string dir = AppDomain.CurrentDomain.BaseDirectory;
            string script = Path.Combine(dir, "HarryDownloads.ps1");
            string ps = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe");
            string extra = ""; foreach (string a in args) { extra += " " + ((a.Length == 0 || a.IndexOfAny(new char[] { ' ', '"', '\t' }) >= 0) ? "\"" + a.Replace("\"", "\\\"") + "\"" : a); }
            ProcessStartInfo psi = new ProcessStartInfo(ps, "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File \"" + script + "\"" + extra);
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.WorkingDirectory = dir;
            Process.Start(psi);
        } catch (Exception ex) {
            MessageBox.Show("Nao foi possivel abrir o Harry Downloads:\n" + ex.Message, "Harry Downloads");
        }
    }
}
