using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Text;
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
                return RunSelfTest(selfTestLog);
            }

            string smokeDir = GetArgValue(args, "--render-smoke=");
            if (!string.IsNullOrEmpty(smokeDir))
            {
                return RunRenderSmoke(smokeDir);
            }

            string launchAgyPath = GetArgValue(args, "--launch-agy=");
            bool launchedWithAgy = !string.IsNullOrEmpty(launchAgyPath);
            if (launchedWithAgy)
            {
                if (!File.Exists(launchAgyPath))
                {
                    string fallback = Path.Combine(
                        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                        @"Programs\antigravity\Antigravity.exe");
                    if (File.Exists(fallback)) launchAgyPath = fallback;
                }

                if (File.Exists(launchAgyPath))
                {
                    try
                    {
                        string extraArgs = CollectExtraArgs(args);
                        ProcessStartInfo psi = new ProcessStartInfo();
                        psi.FileName = launchAgyPath;
                        psi.WorkingDirectory = Path.GetDirectoryName(launchAgyPath);
                        psi.UseShellExecute = true;
                        if (!string.IsNullOrEmpty(extraArgs)) psi.Arguments = extraArgs;
                        using (Process started = Process.Start(psi))
                        {
                            // Dispose managed Process wrapper handle immediately
                        }
                    }
                    catch (Exception ex)
                    {
                        MessageBox.Show("启动 Antigravity 失败: " + ex.Message, "AGY 四季特效", MessageBoxButton.OK, MessageBoxImage.Warning);
                    }
                }
                else
                {
                    MessageBox.Show("未找到 Antigravity.exe:\n" + launchAgyPath, "AGY 四季特效", MessageBoxButton.OK, MessageBoxImage.Warning);
                }
            }

            bool silentStartup = launchedWithAgy;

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
                using (TrayController tray = new TrayController(config, configPath, overlay, silentStartup))
                {
                    overlay.StartTracking();
                    app.Run();
                }
            }
            return 0;
        }

        private static string CollectExtraArgs(string[] args)
        {
            if (args == null || args.Length == 0) return "";
            List<string> passthrough = new List<string>();
            for (int i = 0; i < args.Length; i++)
            {
                string a = args[i];
                if (string.IsNullOrEmpty(a)) continue;
                if (a.StartsWith("--launch-agy=", StringComparison.OrdinalIgnoreCase))
                {
                    continue;
                }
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

        private static int RunSelfTest(string logPath)
        {
            List<string> lines = new List<string>();
            string tempFile = Path.Combine(Path.GetTempPath(), "agy-seasons-test-" + Guid.NewGuid().ToString("N") + ".json");
            try
            {
                // 1. Default, Normalize & Config save/load round-trip
                AppConfig defCfg = new AppConfig();
                if (defCfg.Season != "auto" || defCfg.Density != "high" || !defCfg.AutoExitWithAgy)
                {
                    throw new Exception("Expected defaults Season=auto, Density=high, AutoExitWithAgy=true");
                }

                AppConfig badCfg = new AppConfig();
                badCfg.Season = "invalid";
                badCfg.Density = "bad";
                badCfg.Normalize();
                if (badCfg.Season != "auto" || badCfg.Density != "high")
                {
                    throw new Exception("Normalize did not fall back to Season=auto and Density=high");
                }

                AppConfig cfg = new AppConfig();
                cfg.Season = "spring";
                cfg.Density = "high";
                cfg.Opacity = "low";
                cfg.CoverageMode = "full";
                cfg.BottomFrost = false;
                cfg.Paused = true;
                cfg.AutoExitWithAgy = false;
                cfg.CustomProcessName = "Antigravity";
                cfg.Save(tempFile);

                AppConfig loaded = AppConfig.Load(tempFile);
                if (loaded.Season != "spring" || loaded.Density != "high" || loaded.Opacity != "low" ||
                    loaded.CoverageMode != "full" || loaded.BottomFrost != false || loaded.Paused != true ||
                    loaded.AutoExitWithAgy != false || loaded.CustomProcessName != "Antigravity")
                {
                    throw new Exception("Config round-trip mismatch");
                }
                lines.Add("[PASS] AppConfig defaults, Normalize (auto/high) & Save/Load round-trip");

                // 2. Particle simulation across all 4 seasons + auto at full high density
                int testCount = defCfg.GetParticleCount();
                string[] seasons = new string[] { "winter", "spring", "summer", "autumn", "auto" };
                for (int s = 0; s < seasons.Length; s++)
                {
                    cfg.Season = seasons[s];
                    string resolved = cfg.ResolveSeason();
                    SeasonCanvas canvas = new SeasonCanvas();
                    canvas.Configure(resolved, testCount, 0.75, true);
                    for (int frame = 0; frame < 30; frame++)
                    {
                        canvas.Step(0.016, 1000.0, 700.0);
                    }
                    if (canvas.ParticleCount != testCount)
                    {
                        throw new Exception("Unexpected particle count for " + resolved);
                    }
                    for (int idx = 0; idx < canvas.ParticleCount; idx++)
                    {
                        Particle p = canvas.GetParticleSnapshot(idx);
                        if (double.IsNaN(p.X) || double.IsInfinity(p.X) || double.IsNaN(p.Y) || double.IsInfinity(p.Y) || p.Transform == null)
                        {
                            throw new Exception("Invalid particle state in " + resolved);
                        }
                    }
                    lines.Add(string.Format("[PASS] Particle simulation: {0} -> {1} ({2} particles, 30 frames)", seasons[s], resolved, testCount));
                }

                // 3. Win32 window search interop sanity check
                TargetWindowInfo dummy;
                bool found = Win32.FindTargetWindow("", Process.GetCurrentProcess().Id, out dummy);
                lines.Add("[PASS] Win32.FindTargetWindow executed without exception (found=" + found + ")");

                // 4. OverlayWindow StartTracking verification
                OverlayWindow testOverlay = new OverlayWindow(new AppConfig(), false);
                testOverlay.StartTracking();
                if (!testOverlay.IsTrackingStarted || testOverlay.TrackTickCount < 1)
                {
                    throw new Exception("OverlayWindow.StartTracking did not run UpdateTracking");
                }
                testOverlay.ShutdownCleanly();
                lines.Add("[PASS] OverlayWindow.StartTracking verified (ticks=" + testOverlay.TrackTickCount + ")");

                bool agyRunning = Win32.IsProcessRunning("Antigravity");
                lines.Add("[PASS] Win32.IsProcessRunning checked (Antigravity=" + agyRunning + ")");

                string dir = Path.GetDirectoryName(logPath);
                if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir)) Directory.CreateDirectory(dir);
                File.WriteAllLines(logPath, lines.ToArray(), Encoding.UTF8);
                return 0;
            }
            catch (Exception ex)
            {
                lines.Add("[FAIL] " + ex.ToString());
                try
                {
                    File.WriteAllLines(logPath, lines.ToArray(), Encoding.UTF8);
                }
                catch { }
                return 1;
            }
            finally
            {
                try
                {
                    if (File.Exists(tempFile)) File.Delete(tempFile);
                }
                catch { }
            }
        }

        private static int RunRenderSmoke(string outDir)
        {
            try
            {
                if (!Directory.Exists(outDir)) Directory.CreateDirectory(outDir);
                string[] seasons = new string[] { "winter", "spring", "summer", "autumn" };
                List<string> log = new List<string>();
                for (int i = 0; i < seasons.Length; i++)
                {
                    string outPng = Path.Combine(outDir, seasons[i] + ".png");
                    SeasonCanvas.RenderPreviewPng(seasons[i], outPng, 720, 440);
                    long bytes = new FileInfo(outPng).Length;
                    log.Add(string.Format("[PASS] Rendered {0}.png ({1} bytes)", seasons[i], bytes));
                }
                File.WriteAllLines(Path.Combine(outDir, "smoke.log"), log.ToArray(), Encoding.UTF8);
                return 0;
            }
            catch (Exception ex)
            {
                try
                {
                    File.WriteAllText(Path.Combine(outDir, "smoke.log"), "[FAIL] " + ex.ToString(), Encoding.UTF8);
                }
                catch { }
                return 1;
            }
        }
    }
}
