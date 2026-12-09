using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace AgySeasonsOverlay
{
    internal static class Diagnostics
    {
        public static int RunSelfTest(string logPath)
        {
            List<string> lines = new List<string>();
            string tempFile = Path.Combine(Path.GetTempPath(), "agy-seasons-test-" + Guid.NewGuid().ToString("N") + ".json");
            try
            {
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

                AppConfig caseCfg = new AppConfig();
                caseCfg.Season = "Spring";
                caseCfg.Density = "MEDIUM";
                caseCfg.Opacity = "High";
                caseCfg.CoverageMode = "FULL";
                caseCfg.Normalize();
                if (caseCfg.Season != "spring" || caseCfg.Density != "medium" || caseCfg.Opacity != "high" || caseCfg.CoverageMode != "full")
                {
                    throw new Exception("Normalize did not lowercase valid enum values");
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

                string partialFile = Path.Combine(Path.GetTempPath(), "agy-seasons-partial-" + Guid.NewGuid().ToString("N") + ".json");
                try
                {
                    File.WriteAllText(partialFile, "{\"Season\":\"autumn\"}", Encoding.UTF8);
                    AppConfig partialLoaded = AppConfig.Load(partialFile);
                    if (partialLoaded.Season != "autumn" || partialLoaded.Density != "high" || !partialLoaded.AutoExitWithAgy)
                    {
                        throw new Exception("Partial JSON config load did not preserve defaults");
                    }
                    lines.Add("[PASS] AppConfig partial JSON compatibility verified");
                }
                finally
                {
                    try
                    {
                        if (File.Exists(partialFile)) File.Delete(partialFile);
                    }
                    catch { }
                }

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

                TargetWindowInfo dummy;
                bool found = Win32.FindTargetWindow("", System.Diagnostics.Process.GetCurrentProcess().Id, out dummy);
                lines.Add("[PASS] Win32.FindTargetWindow executed without exception (found=" + found + ")");

                OverlayWindow testOverlay = new OverlayWindow(new AppConfig(), false);
                testOverlay.StartTracking();
                if (!testOverlay.IsTrackingStarted || testOverlay.TrackTickCount < 1)
                {
                    throw new Exception("OverlayWindow.StartTracking did not run UpdateTracking");
                }
                testOverlay.ShutdownCleanly();
                lines.Add("[PASS] OverlayWindow.StartTracking verified (ticks=" + testOverlay.TrackTickCount + ")");

                bool agyRunning = Win32.IsTargetProcessRunning("", "");
                lines.Add("[PASS] Win32.IsTargetProcessRunning checked (Antigravity=" + agyRunning + ")");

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

        public static int RunRenderSmoke(string outDir)
        {
            try
            {
                if (!Directory.Exists(outDir)) Directory.CreateDirectory(outDir);
                string[] seasons = new string[] { "winter", "spring", "summer", "autumn" };
                List<string> log = new List<string>();
                for (int i = 0; i < seasons.Length; i++)
                {
                    string outPng = Path.Combine(outDir, seasons[i] + ".png");
                    RenderPreviewPng(seasons[i], outPng, 720, 440);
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

        public static void RenderPreviewPng(string season, string outPngPath, int width, int height)
        {
            SeasonCanvas canvas = new SeasonCanvas();
            canvas.Configure(season, 64, 0.85, true);
            canvas.Measure(new Size(width, height));
            canvas.Arrange(new Rect(0, 0, width, height));
            for (int f = 0; f < 45; f++)
            {
                canvas.Step(0.033, width, height);
            }

            DrawingVisual dv = new DrawingVisual();
            using (DrawingContext dc = dv.RenderOpen())
            {
                LinearGradientBrush bg = new LinearGradientBrush(
                    Color.FromRgb(18, 21, 31),
                    Color.FromRgb(12, 14, 22),
                    new Point(0, 0),
                    new Point(0, 1));
                dc.DrawRectangle(bg, null, new Rect(0, 0, width, height));

                SolidColorBrush bubble = new SolidColorBrush(Color.FromArgb(38, 255, 255, 255));
                dc.DrawRoundedRectangle(bubble, null, new Rect(36, 44, width * 0.52, 52), 12, 12);
                dc.DrawRoundedRectangle(bubble, null, new Rect(36, 114, width * 0.70, 82), 12, 12);
            }

            RenderTargetBitmap rtb = new RenderTargetBitmap(width, height, 96, 96, PixelFormats.Pbgra32);
            rtb.Render(dv);
            rtb.Render(canvas);

            string dir = Path.GetDirectoryName(outPngPath);
            if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir))
            {
                Directory.CreateDirectory(dir);
            }

            PngBitmapEncoder encoder = new PngBitmapEncoder();
            encoder.Frames.Add(BitmapFrame.Create(rtb));
            using (FileStream fs = File.Create(outPngPath))
            {
                encoder.Save(fs);
            }
        }
    }
}
