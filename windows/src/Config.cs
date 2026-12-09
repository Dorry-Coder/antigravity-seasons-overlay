using System;
using System.IO;
using System.Text;
using System.Web.Script.Serialization;

namespace AgySeasonsOverlay
{
    public class AppConfig
    {
        public string Season { get; set; }
        public string Density { get; set; }
        public string Opacity { get; set; }
        public string CoverageMode { get; set; }
        public bool BottomFrost { get; set; }
        public bool Paused { get; set; }
        public bool AutoExitWithAgy { get; set; }
        public string CustomProcessName { get; set; }

        public AppConfig()
        {
            Season = "auto";
            Density = "high";
            Opacity = "medium";
            CoverageMode = "chat";
            BottomFrost = true;
            Paused = false;
            AutoExitWithAgy = true;
            CustomProcessName = "";
        }

        public static string GetDefaultPath()
        {
            string localAppData = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            return Path.Combine(localAppData, "AgySeasonsOverlay", "config.json");
        }

        public string ResolveSeason()
        {
            if (string.Equals(Season, "auto", StringComparison.OrdinalIgnoreCase))
            {
                int month = DateTime.Now.Month;
                if (month >= 3 && month <= 5) return "spring";
                if (month >= 6 && month <= 8) return "summer";
                if (month >= 9 && month <= 11) return "autumn";
                return "winter";
            }
            if (string.Equals(Season, "spring", StringComparison.OrdinalIgnoreCase)) return "spring";
            if (string.Equals(Season, "summer", StringComparison.OrdinalIgnoreCase)) return "summer";
            if (string.Equals(Season, "autumn", StringComparison.OrdinalIgnoreCase)) return "autumn";
            return "winter";
        }

        public int GetParticleCount()
        {
            if (string.Equals(Density, "low", StringComparison.OrdinalIgnoreCase)) return 34;
            if (string.Equals(Density, "high", StringComparison.OrdinalIgnoreCase)) return 108;
            return 64;
        }

        public double GetOpacityValue()
        {
            if (string.Equals(Opacity, "low", StringComparison.OrdinalIgnoreCase)) return 0.55;
            if (string.Equals(Opacity, "high", StringComparison.OrdinalIgnoreCase)) return 0.95;
            return 0.75;
        }

        public static AppConfig Load(string path)
        {
            try
            {
                if (!File.Exists(path))
                {
                    return new AppConfig();
                }
                string json = File.ReadAllText(path, Encoding.UTF8);
                JavaScriptSerializer serializer = new JavaScriptSerializer();
                AppConfig loaded = serializer.Deserialize<AppConfig>(json);
                if (loaded == null) return new AppConfig();
                loaded.Normalize();
                return loaded;
            }
            catch
            {
                return new AppConfig();
            }
        }

        public void Save(string path)
        {
            try
            {
                Normalize();
                string dir = Path.GetDirectoryName(path);
                if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir))
                {
                    Directory.CreateDirectory(dir);
                }
                JavaScriptSerializer serializer = new JavaScriptSerializer();
                string json = serializer.Serialize(this);
                File.WriteAllText(path, json, Encoding.UTF8);
            }
            catch
            {
                // Ignore transient write failures
            }
        }

        public void Normalize()
        {
            if (Season != "winter" && Season != "spring" && Season != "summer" && Season != "autumn" && Season != "auto")
            {
                Season = "auto";
            }
            if (Density != "low" && Density != "medium" && Density != "high")
            {
                Density = "high";
            }
            if (Opacity != "low" && Opacity != "medium" && Opacity != "high")
            {
                Opacity = "medium";
            }
            if (CoverageMode != "chat" && CoverageMode != "full" && CoverageMode != "desktop")
            {
                CoverageMode = "chat";
            }
            if (CustomProcessName == null)
            {
                CustomProcessName = "";
            }
        }
    }
}
