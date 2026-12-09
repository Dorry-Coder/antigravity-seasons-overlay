import AppKit
import Darwin
import Foundation

func argValue(args: [String], prefix: String) -> String? {
    for a in args {
        if a.lowercased().hasPrefix(prefix.lowercased()) {
            let start = a.index(a.startIndex, offsetBy: prefix.count)
            return String(a[start...]).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
        }
    }
    return nil
}

func runSelfTest(logPath: String) -> Int32 {
    var lines: [String] = []
    let tempUrl = FileManager.default.temporaryDirectory.appendingPathComponent("agy-seasons-test-\(UUID().uuidString).json")
    defer { try? FileManager.default.removeItem(at: tempUrl) }

    do {
        var defCfg = AppConfig()
        guard defCfg.Season == "auto", defCfg.Density == "high", defCfg.AutoExitWithAgy else {
            throw NSError(domain: "SelfTest", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unexpected defaults"])
        }

        var badCfg = AppConfig()
        badCfg.Season = "invalid"
        badCfg.Density = "bad"
        badCfg.normalize()
        guard badCfg.Season == "auto", badCfg.Density == "high" else {
            throw NSError(domain: "SelfTest", code: 2, userInfo: [NSLocalizedDescriptionKey: "Normalize failed"])
        }

        var cfg = AppConfig()
        cfg.Season = "spring"
        cfg.Density = "high"
        cfg.Opacity = "low"
        cfg.CoverageMode = "full"
        cfg.BottomFrost = false
        cfg.Paused = true
        cfg.AutoExitWithAgy = false
        cfg.CustomProcessName = "Antigravity"
        cfg.save(to: tempUrl)

        let loaded = AppConfig.load(from: tempUrl)
        guard loaded.Season == "spring", loaded.Density == "high", loaded.Opacity == "low",
              loaded.CoverageMode == "full", loaded.BottomFrost == false, loaded.Paused == true,
              loaded.AutoExitWithAgy == false, loaded.CustomProcessName == "Antigravity" else {
            throw NSError(domain: "SelfTest", code: 3, userInfo: [NSLocalizedDescriptionKey: "Config round-trip mismatch"])
        }
        lines.append("[PASS] AppConfig defaults, normalize (auto/high) & Save/Load round-trip")

        let count = defCfg.getParticleCount()
        let engine = ParticleEngine()
        for season in ["winter", "spring", "summer", "autumn", "auto"] {
            cfg.Season = season
            let resolved = cfg.resolveSeason()
            engine.configure(season: resolved, count: count, opacity: 0.75, bottomFrost: true, bounds: CGSize(width: 1000, height: 700))
            for _ in 0..<30 {
                engine.step(dt: 0.016, size: CGSize(width: 1000, height: 700))
            }
            guard engine.particles.count == count else {
                throw NSError(domain: "SelfTest", code: 4, userInfo: [NSLocalizedDescriptionKey: "Unexpected particle count"])
            }
            for p in engine.particles {
                if p.x.isNaN || p.x.isInfinite || p.y.isNaN || p.y.isInfinite {
                    throw NSError(domain: "SelfTest", code: 5, userInfo: [NSLocalizedDescriptionKey: "NaN/Inf coordinate"])
                }
            }
            lines.append("[PASS] Particle simulation: \(season) -> \(resolved) (\(count) particles, 30 frames)")
        }

        let running = WindowTracker.isProcessRunning(customName: "")
        let found = WindowTracker.findTargetWindow(customName: "", selfPid: ProcessInfo.processInfo.processIdentifier) != nil
        lines.append("[PASS] WindowTracker executed cleanly (running=\(running), found=\(found))")

        let outUrl = URL(fileURLWithPath: logPath)
        let dir = outUrl.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        try lines.joined(separator: "\n").write(to: outUrl, atomically: true, encoding: .utf8)
        return 0
    } catch {
        lines.append("[FAIL] \(error)")
        try? lines.joined(separator: "\n").write(to: URL(fileURLWithPath: logPath), atomically: true, encoding: .utf8)
        return 1
    }
}

func runRenderSmoke(outDir: String) -> Int32 {
    let dirUrl = URL(fileURLWithPath: outDir, isDirectory: true)
    var lines: [String] = []
    do {
        if !FileManager.default.fileExists(atPath: dirUrl.path) {
            try FileManager.default.createDirectory(at: dirUrl, withIntermediateDirectories: true)
        }
        for season in ["winter", "spring", "summer", "autumn"] {
            let pngUrl = dirUrl.appendingPathComponent("\(season).png")
            try ParticleEngine.renderPreviewPng(season: season, outUrl: pngUrl, width: 720, height: 440)
            let attrs = try FileManager.default.attributesOfItem(atPath: pngUrl.path)
            let bytes = (attrs[.size] as? NSNumber)?.intValue ?? 0
            lines.append("[PASS] Rendered \(season).png (\(bytes) bytes)")
        }
        try lines.joined(separator: "\n").write(to: dirUrl.appendingPathComponent("smoke.log"), atomically: true, encoding: .utf8)
        return 0
    } catch {
        try? "[FAIL] \(error)".write(to: dirUrl.appendingPathComponent("smoke.log"), atomically: true, encoding: .utf8)
        return 1
    }
}

func launchAgyApp(requestedPath: String) {
    var target = requestedPath
    if !FileManager.default.fileExists(atPath: target) {
        let candidates = [
            "/Applications/Antigravity.app",
            "\(NSHomeDirectory())/Applications/Antigravity.app"
        ]
        if let found = candidates.first(where: { FileManager.default.fileExists(atPath: $0) }) {
            target = found
        }
    }

    guard FileManager.default.fileExists(atPath: target) else {
        return
    }

    let proc = Process()
    proc.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    proc.arguments = [target]
    try? proc.run()
}

func acquireInstanceLock(configUrl: URL) -> Int32? {
    let dir = configUrl.deletingLastPathComponent()
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let lockPath = dir.appendingPathComponent("instance.lock").path
    let fd = open(lockPath, O_CREAT | O_RDWR, 0o644)
    if fd < 0 { return nil }
    if flock(fd, LOCK_EX | LOCK_NB) != 0 {
        close(fd)
        return nil
    }
    return fd
}

// MARK: - Entry Point

let args = Array(CommandLine.arguments.dropFirst())

if let testLog = argValue(args: args, prefix: "--self-test=") {
    exit(runSelfTest(logPath: testLog))
}

if let smokeDir = argValue(args: args, prefix: "--render-smoke=") {
    exit(runRenderSmoke(outDir: smokeDir))
}

var launchedWithAgy = false
if let agyPath = argValue(args: args, prefix: "--launch-agy=") {
    launchedWithAgy = true
    launchAgyApp(requestedPath: agyPath)
}

let configUrl = AppConfig.defaultPath()
guard let lockFd = acquireInstanceLock(configUrl: configUrl) else {
    exit(0)
}

var config = AppConfig.load(from: configUrl)
config.save(to: configUrl)

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let overlay = OverlayController(config: config, launchedWithAgy: launchedWithAgy)
let statusBar = StatusBarController(config: config, configUrl: configUrl, overlay: overlay)
_ = statusBar

overlay.startTracking()
app.run()

flock(lockFd, LOCK_UN)
close(lockFd)
