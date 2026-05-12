using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Threading;

namespace NginxWidget;

public partial class MainWindow : Window
{
    // ----- Paths (match run.bat) -----
    private const string NginxHome = @"C:\Project\nginx-1.30.0";
    private static readonly string NginxExe  = Path.Combine(NginxHome, "nginx.exe");
    private static readonly string NginxConf = Path.Combine(NginxHome, "conf", "nginx.conf");

    // ----- Palette (matches run.bat color levels) -----
    private static readonly Color C_DIM   = Color.FromRgb(0x6B, 0x72, 0x80);
    private static readonly Color C_INFO  = Color.FromRgb(0x06, 0xB6, 0xD4);
    private static readonly Color C_OK    = Color.FromRgb(0x10, 0xB9, 0x81);
    private static readonly Color C_WARN  = Color.FromRgb(0xF5, 0x9E, 0x0B);
    private static readonly Color C_ERR   = Color.FromRgb(0xEF, 0x44, 0x44);
    private static readonly Color C_STEP  = Color.FromRgb(0xA8, 0x55, 0xF7);

    private readonly DispatcherTimer _statusTimer;

    private bool _isCompact;
    private double _savedWidth, _savedHeight;
    private double _savedLeft, _savedTop;

    public MainWindow()
    {
        InitializeComponent();
        FooterPath.Text = $"conf: {NginxConf}";

        _statusTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(2) };
        _statusTimer.Tick += (_, _) => RefreshStatus();
        _statusTimer.Start();

        Loaded += async (_, _) =>
        {
            await ShowVersionAsync();
            RefreshStatus();
            Log("INFO", "Widget ready.");
        };
    }

    protected override void OnSourceInitialized(EventArgs e)
    {
        base.OnSourceInitialized(e);
        // Pin to top-right of working area
        var wa = SystemParameters.WorkArea;
        Left = wa.Right  - Width  - 20;
        Top  = wa.Top    + 20;
    }

    // ============================================================
    // Button handlers
    // ============================================================
    private async void OnStart   (object sender, RoutedEventArgs e) => await RunFresh("Start");
    private async void OnReload  (object sender, RoutedEventArgs e) => await RunFresh("Reload");
    private async void OnRestart (object sender, RoutedEventArgs e) => await RunFresh("Restart");

    private async void OnStop(object sender, RoutedEventArgs e)
    {
        SetButtons(false);
        Log("STEP", "Stop requested.");
        await KillNginxAsync();
        RefreshStatus();
        SetButtons(true);
    }

    private async void OnCheck(object sender, RoutedEventArgs e)
    {
        SetButtons(false);
        Log("STEP", "Checking config...");
        await NginxTestAsync();
        SetButtons(true);
    }

    private void OnClearLog(object sender, RoutedEventArgs e)
    {
        LogBox.Document.Blocks.Clear();
    }

    private void OnHeaderMouseDown(object sender, MouseButtonEventArgs e)
    {
        if (e.ChangedButton != MouseButton.Left) return;
        if (e.ClickCount == 2)
        {
            ToggleCompactMode();
            return;
        }
        DragMove();
    }

    private void OnClose(object sender, RoutedEventArgs e) => Close();

    private void ToggleCompactMode()
    {
        if (!_isCompact)
        {
            _savedWidth  = Width;
            _savedHeight = Height;
            _savedLeft   = Left;
            _savedTop    = Top;

            ReloadBtn.Visibility    = Visibility.Collapsed;
            CheckBtn.Visibility     = Visibility.Collapsed;
            LogBorder.Visibility    = Visibility.Collapsed;
            FooterBorder.Visibility = Visibility.Collapsed;

            StartBtn.Content   = "▶";
            StopBtn.Content    = "■";
            RestartBtn.Content = "⟲";

            StartBtn.Padding   = new Thickness(6, 4, 6, 4);
            StopBtn.Padding    = new Thickness(6, 4, 6, 4);
            RestartBtn.Padding = new Thickness(6, 4, 6, 4);
            StartBtn.FontSize   = 14;
            StopBtn.FontSize    = 14;
            RestartBtn.FontSize = 14;

            Grid.SetColumn(RestartBtn, 0);
            Grid.SetColumnSpan(RestartBtn, 2);

            LogRow.Height = new GridLength(0);

            MinWidth = 0; MinHeight = 0;
            SizeToContent = SizeToContent.WidthAndHeight;

            double oldRight = _savedLeft + _savedWidth;
            Dispatcher.BeginInvoke(new Action(() =>
            {
                Left = oldRight - ActualWidth;
            }), DispatcherPriority.Loaded);

            _isCompact = true;
        }
        else
        {
            SizeToContent = SizeToContent.Manual;

            ReloadBtn.Visibility    = Visibility.Visible;
            CheckBtn.Visibility     = Visibility.Visible;
            LogBorder.Visibility    = Visibility.Visible;
            FooterBorder.Visibility = Visibility.Visible;

            StartBtn.Content   = "▶  Start";
            StopBtn.Content    = "■  Stop";
            RestartBtn.Content = "⟲  Restart";

            StartBtn.ClearValue(Button.PaddingProperty);
            StopBtn.ClearValue(Button.PaddingProperty);
            RestartBtn.ClearValue(Button.PaddingProperty);
            StartBtn.ClearValue(Button.FontSizeProperty);
            StopBtn.ClearValue(Button.FontSizeProperty);
            RestartBtn.ClearValue(Button.FontSizeProperty);

            Grid.SetColumn(RestartBtn, 1);
            Grid.SetColumnSpan(RestartBtn, 1);

            LogRow.Height = new GridLength(1, GridUnitType.Star);

            Width  = _savedWidth;
            Height = _savedHeight;
            Left   = _savedLeft;
            Top    = _savedTop;

            _isCompact = false;
        }
    }

    // ============================================================
    // Core operations (mirror run.bat :runFresh / :killNginx / :nginxTest)
    // ============================================================
    private async Task RunFresh(string label)
    {
        SetButtons(false);
        try
        {
            Log("STEP", $"{label}: checking config...");
            int rc = await NginxTestAsync();
            if (rc != 0)
            {
                Log("ERR", $"{label} canceled: config test failed.");
                return;
            }
            await KillNginxAsync();
            Log("OK", "Starting Nginx with fresh config...");
            try
            {
                var psi = new ProcessStartInfo
                {
                    FileName         = NginxExe,
                    Arguments        = $"-c \"{NginxConf}\"",
                    WorkingDirectory = NginxHome,
                    UseShellExecute  = false,
                    CreateNoWindow   = true,
                };
                Process.Start(psi);
            }
            catch (Exception ex)
            {
                Log("ERR", $"Failed to launch nginx.exe: {ex.Message}");
                return;
            }

            await Task.Delay(900);
            int running = Process.GetProcessesByName("nginx").Length;
            if (running > 0) Log("OK",  $"{label} done. nginx.exe running ({running} process).");
            else             Log("ERR", $"{label} failed. nginx did not start. Check logs/error.log.");
        }
        finally
        {
            RefreshStatus();
            SetButtons(true);
        }
    }

    private async Task<int> NginxTestAsync()
    {
        var (so, se, code) = await RunProcessAsync(NginxExe, $"-t -c \"{NginxConf}\"", NginxHome);
        string combined = ((so ?? "") + (se ?? "")).TrimEnd();
        string level = code == 0 ? "INFO" : "ERR";
        foreach (var raw in combined.Split('\n'))
        {
            string line = raw.TrimEnd('\r');
            if (line.Length == 0) continue;
            Log(level, line);
        }
        return code;
    }

    private async Task KillNginxAsync()
    {
        var procs = Process.GetProcessesByName("nginx");
        if (procs.Length == 0)
        {
            Log("DIM", "No running Nginx process.");
            return;
        }
        Log("WARN", $"Existing Nginx process detected ({procs.Length}). Hard-resetting...");
        foreach (var p in procs)
        {
            try { p.Kill(entireProcessTree: true); }
            catch (Exception ex) { Log("ERR", $"Kill PID {p.Id} failed: {ex.Message}"); }
        }
        await Task.Delay(700);
        int remaining = Process.GetProcessesByName("nginx").Length;
        if (remaining > 0) Log("ERR", $"{remaining} nginx.exe still alive after hard-reset.");
        else               Log("OK",  "Nginx hard-reset complete.");
    }

    // ============================================================
    // Helpers
    // ============================================================
    private async Task ShowVersionAsync()
    {
        try
        {
            var (so, se, _) = await RunProcessAsync(NginxExe, "-v", NginxHome);
            string line = ((so ?? "") + (se ?? "")).Trim();
            // "nginx version: nginx/1.30.0" -> third token
            var parts = line.Split(' ', StringSplitOptions.RemoveEmptyEntries);
            VersionText.Text = parts.Length >= 3 ? parts[2] : (line.Length > 0 ? line : "(unknown)");
        }
        catch (Exception ex)
        {
            VersionText.Text = "(version unavailable)";
            Log("ERR", $"nginx -v failed: {ex.Message}");
        }
    }

    private void RefreshStatus()
    {
        int n = Process.GetProcessesByName("nginx").Length;
        if (n > 0)
        {
            StatusDot.Fill  = new SolidColorBrush(C_OK);
            StatusText.Text = $"status: running  ({n} process)";
        }
        else
        {
            StatusDot.Fill  = new SolidColorBrush(C_DIM);
            StatusText.Text = "status: stopped";
        }
    }

    private void SetButtons(bool enabled)
    {
        StartBtn.IsEnabled   = enabled;
        StopBtn.IsEnabled    = enabled;
        ReloadBtn.IsEnabled  = enabled;
        RestartBtn.IsEnabled = enabled;
        CheckBtn.IsEnabled   = enabled;
    }

    private static async Task<(string stdout, string stderr, int code)> RunProcessAsync(string file, string args, string cwd)
    {
        var psi = new ProcessStartInfo
        {
            FileName               = file,
            Arguments              = args,
            WorkingDirectory       = cwd,
            UseShellExecute        = false,
            CreateNoWindow         = true,
            RedirectStandardOutput = true,
            RedirectStandardError  = true,
            StandardOutputEncoding = System.Text.Encoding.UTF8,
            StandardErrorEncoding  = System.Text.Encoding.UTF8,
        };
        using var p = Process.Start(psi)!;
        string outTask = await p.StandardOutput.ReadToEndAsync();
        string errTask = await p.StandardError.ReadToEndAsync();
        await p.WaitForExitAsync();
        return (outTask, errTask, p.ExitCode);
    }

    // ============================================================
    // Logging — mirrors run.bat :log format
    //   [yyyy-MM-dd HH:mm:ss] [ TAG ] colored message
    // ============================================================
    private void Log(string level, string message)
    {
        if (!Dispatcher.CheckAccess())
        {
            Dispatcher.Invoke(() => Log(level, message));
            return;
        }

        (string tag, Color color) = level switch
        {
            "OK"   => ("[  OK  ]", C_OK),
            "INFO" => ("[ INFO ]", C_INFO),
            "WARN" => ("[ WARN ]", C_WARN),
            "ERR"  => ("[ FAIL ]", C_ERR),
            "STEP" => ("[ STEP ]", C_STEP),
            "DIM"  => ("[ SKIP ]", C_DIM),
            _      => ("[ ---- ]", C_DIM),
        };

        var ts   = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss");
        var dim  = new SolidColorBrush(C_DIM);
        var hue  = new SolidColorBrush(color);

        var para = new Paragraph { Margin = new Thickness(0, 0, 0, 0), LineHeight = 16, LineStackingStrategy = LineStackingStrategy.BlockLineHeight };
        para.Inlines.Add(new Run($"[{ts}] ") { Foreground = dim });
        para.Inlines.Add(new Run($"{tag} ")  { Foreground = hue, FontWeight = FontWeights.Bold });
        para.Inlines.Add(new Run(message)    { Foreground = hue });
        LogBox.Document.Blocks.Add(para);
        LogBox.ScrollToEnd();
    }
}
