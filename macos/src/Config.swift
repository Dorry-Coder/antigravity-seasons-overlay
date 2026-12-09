import Foundation

struct AppConfig: Codable {
    var Season: String
    var Density: String
    var Opacity: String
    var CoverageMode: String
    var BottomFrost: Bool
    var Paused: Bool
    var AutoExitWithAgy: Bool
    var CustomProcessName: String

    enum CodingKeys: String, CodingKey {
        case Season
        case Density
        case Opacity
        case CoverageMode
        case BottomFrost
        case Paused
        case AutoExitWithAgy
        case CustomProcessName
    }

    init() {
        self.Season = "auto"
        self.Density = "high"
        self.Opacity = "medium"
        self.CoverageMode = "chat"
        self.BottomFrost = true
        self.Paused = false
        self.AutoExitWithAgy = true
        self.CustomProcessName = ""
    }

    init(from decoder: Decoder) throws {
        let defaults = AppConfig()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.Season = try c.decodeIfPresent(String.self, forKey: .Season) ?? defaults.Season
        self.Density = try c.decodeIfPresent(String.self, forKey: .Density) ?? defaults.Density
        self.Opacity = try c.decodeIfPresent(String.self, forKey: .Opacity) ?? defaults.Opacity
        self.CoverageMode = try c.decodeIfPresent(String.self, forKey: .CoverageMode) ?? defaults.CoverageMode
        self.BottomFrost = try c.decodeIfPresent(Bool.self, forKey: .BottomFrost) ?? defaults.BottomFrost
        self.Paused = try c.decodeIfPresent(Bool.self, forKey: .Paused) ?? defaults.Paused
        self.AutoExitWithAgy = try c.decodeIfPresent(Bool.self, forKey: .AutoExitWithAgy) ?? defaults.AutoExitWithAgy
        self.CustomProcessName = try c.decodeIfPresent(String.self, forKey: .CustomProcessName) ?? defaults.CustomProcessName
        normalize()
    }

    static func defaultPath() -> URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return appSupport
            .appendingPathComponent("AgySeasonsOverlay", isDirectory: true)
            .appendingPathComponent("config.json", isDirectory: false)
    }

    mutating func normalize() {
        let s = Season.lowercased()
        Season = ["winter", "spring", "summer", "autumn", "auto"].contains(s) ? s : "auto"
        let d = Density.lowercased()
        Density = ["low", "medium", "high"].contains(d) ? d : "high"
        let o = Opacity.lowercased()
        Opacity = ["low", "medium", "high"].contains(o) ? o : "medium"
        let cov = CoverageMode.lowercased()
        CoverageMode = ["chat", "full", "desktop"].contains(cov) ? cov : "chat"
    }

    func resolveSeason(date: Date = Date()) -> String {
        switch Season.lowercased() {
        case "auto":
            let month = Calendar.current.component(.month, from: date)
            if month >= 3 && month <= 5 { return "spring" }
            if month >= 6 && month <= 8 { return "summer" }
            if month >= 9 && month <= 11 { return "autumn" }
            return "winter"
        case "spring":
            return "spring"
        case "summer":
            return "summer"
        case "autumn":
            return "autumn"
        default:
            return "winter"
        }
    }

    func getParticleCount() -> Int {
        switch Density.lowercased() {
        case "low": return 34
        case "high": return 108
        default: return 64
        }
    }

    func getOpacityValue() -> Double {
        switch Opacity.lowercased() {
        case "low": return 0.55
        case "high": return 0.95
        default: return 0.75
        }
    }

    static func load(from url: URL) -> AppConfig {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return AppConfig()
        }
        do {
            let data = try Data(contentsOf: url)
            var loaded = try JSONDecoder().decode(AppConfig.self, from: data)
            loaded.normalize()
            return loaded
        } catch {
            return AppConfig()
        }
    }

    func save(to url: URL) {
        var copy = self
        copy.normalize()
        do {
            let dir = url.deletingLastPathComponent()
            if !FileManager.default.fileExists(atPath: dir.path) {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted]
            let data = try encoder.encode(copy)
            try data.write(to: url, options: .atomic)
        } catch {
            // Ignore transient write failures
        }
    }
}
