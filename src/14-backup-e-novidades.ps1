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

