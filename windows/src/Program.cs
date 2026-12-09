using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Threading;
using System.Windows;

namespace AgySeasonsOverlay
{
    public static class Program
    {
        [STAThread]
        public static int Main(string[] args)
        {
            Win32.EnableDpiAwareness();

            string selfTestLog = GetArgValue(args, "--self-test=");
            if (!string.IsNullOrEmpty(selfTestLog))
            {
                return Diagnostics.RunSelfTest(selfTestLog);
            }

            string smokeDir = GetArgValue(args, "--render-smoke=");
            if (!string.IsNullOrEmpty(smokeDir))
            {
                return Diagnostics.RunRenderSmoke(smokeDir);
            }

            string launchAgyPath = GetArgValue(args, "--launch-agy=");
            bool launchedWithAgy = !string.IsNullOrEmpty(launchAgyPath);
            if (launchedWithAgy)
            {
                LaunchAntigravity(launchAgyPath, CollectExtraArgs(args));
            }

            bool createdNew;
            using (Mutex mutex = new Mutex(true, "Local\\AgySeasonsOverlaySingleInstance", out createdNew))
            {
                if (!createdNew)
                {
                    return 0;
                }

                string configPath = AppConfig.GetDefaultPath();
                AppConfig config = AppConfig.Load(configPath);
                config.Save(configPath);

                Application app = new Application();
                app.ShutdownMode = ShutdownMode.OnExplicitShutdown;

                OverlayWindow overlay = new OverlayWindow(config, launchedWithAgy);
                using (TrayController tray = new TrayController(config, configPath, overlay, launchedWithAgy))
                {
                    overlay.StartTracking();
                    app.Run();
                }
            }
            return 0;
        }

        private static void LaunchAntigravity(string launchAgyPath, string extraArgs)
        {
            if (!File.Exists(launchAgyPath))
            {
                string fallback = Path.Combine(
                    Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                    @"Programs\antigravity\Antigravity.exe");
                if (File.Exists(fallback)) launchAgyPath = fallback;
            }

            if (!File.Exists(launchAgyPath))
            {
                MessageBox.Show("未找到 Antigravity.exe:\n" + launchAgyPath, "AGY 四季特效", MessageBoxButton.OK, MessageBoxImage.Warning);
                return;
            }

            try
            {
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = launchAgyPath;
                psi.WorkingDirectory = Path.GetDirectoryName(launchAgyPath);
                psi.UseShellExecute = true;
                if (!string.IsNullOrEmpty(extraArgs)) psi.Arguments = extraArgs;
                using (Process started = Process.Start(psi))
                {
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("启动 Antigravity 失败: " + ex.Message, "AGY 四季特效", MessageBoxButton.OK, MessageBoxImage.Warning);
            }
        }

        private static string CollectExtraArgs(string[] args)
        {
            if (args == null || args.Length == 0) return "";
            List<string> passthrough = new List<string>();
            for (int i = 0; i < args.Length; i++)
            {
                string a = args[i];
                if (string.IsNullOrEmpty(a)) continue;
                if (a.StartsWith("--launch-agy=", StringComparison.OrdinalIgnoreCase)) continue;
                passthrough.Add(a.Contains(" ") ? ("\"" + a + "\"") : a);
            }
            return string.Join(" ", passthrough.ToArray());
        }

        private static string GetArgValue(string[] args, string prefix)
        {
            if (args == null) return null;
            for (int i = 0; i < args.Length; i++)
            {
                if (args[i] != null && args[i].StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
                {
                    return args[i].Substring(prefix.Length).Trim('"');
                }
            }
            return null;
        }
    }
}
