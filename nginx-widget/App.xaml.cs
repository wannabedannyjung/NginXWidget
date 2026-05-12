using System;
using System.IO;
using System.Reflection;
using System.Windows;

namespace NginxWidget;

public partial class App : Application
{
    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);
        EnsureRunBat();
    }

    private static void EnsureRunBat()
    {
        try
        {
            string target = Path.Combine(AppContext.BaseDirectory, "run.bat");
            if (File.Exists(target)) return;

            using var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("run.bat");
            if (stream == null) return;

            using var fs = File.Create(target);
            stream.CopyTo(fs);
        }
        catch
        {
            // Best-effort; never fail startup on this.
        }
    }
}
