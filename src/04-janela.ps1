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

