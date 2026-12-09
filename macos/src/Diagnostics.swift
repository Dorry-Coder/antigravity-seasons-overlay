import AppKit
import CoreGraphics
import Foundation

enum Diagnostics {
    static func runSelfTest(logPath: String) -> Int32 {
        var lines: [String] = []
        let tempUrl = FileManager.default.temporaryDirectory.appendingPathComponent("agy-seasons-test-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempUrl) }

        do {
            let defCfg = AppConfig()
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

    static func runRenderSmoke(outDir: String) -> Int32 {
        let dirUrl = URL(fileURLWithPath: outDir, isDirectory: true)
        var lines: [String] = []
        do {
            if !FileManager.default.fileExists(atPath: dirUrl.path) {
                try FileManager.default.createDirectory(at: dirUrl, withIntermediateDirectories: true)
            }
            for season in ["winter", "spring", "summer", "autumn"] {
                let pngUrl = dirUrl.appendingPathComponent("\(season).png")
                try renderPreviewPng(season: season, outUrl: pngUrl, width: 720, height: 440)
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

    static func renderPreviewPng(season: String, outUrl: URL, width: Int, height: Int) throws {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            throw NSError(domain: "AgySeasonsOverlay", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to allocate NSBitmapImageRep"])
        }

        let size = CGSize(width: width, height: height)
        let engine = ParticleEngine()
        engine.configure(season: season, count: 64, opacity: 0.85, bottomFrost: true, bounds: size)
        for _ in 0..<45 {
            engine.step(dt: 0.033, size: size)
        }

        guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else {
            throw NSError(domain: "AgySeasonsOverlay", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to create NSGraphicsContext"])
        }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx
        let ctx = nsCtx.cgContext

        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)

        let bgGrad = SeasonAssets.makeLinearGradient(
            space: CGColorSpaceCreateDeviceRGB(),
            c1: SeasonAssets.rgba(18, 21, 31, 255),
            c2: SeasonAssets.rgba(12, 14, 22, 255)
        )
        ctx.drawLinearGradient(bgGrad, start: .zero, end: CGPoint(x: 0, y: CGFloat(height)), options: [])

        ctx.setFillColor(SeasonAssets.rgba(255, 255, 255, 38))
        let b1 = CGPath(roundedRect: CGRect(x: 36, y: 44, width: Double(width) * 0.52, height: 52), cornerWidth: 12, cornerHeight: 12, transform: nil)
        let b2 = CGPath(roundedRect: CGRect(x: 36, y: 114, width: Double(width) * 0.70, height: 82), cornerWidth: 12, cornerHeight: 12, transform: nil)
        ctx.addPath(b1)
        ctx.addPath(b2)
        ctx.fillPath()

        engine.render(in: ctx, size: size)
        NSGraphicsContext.restoreGraphicsState()

        guard let pngData = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "AgySeasonsOverlay", code: 3, userInfo: [NSLocalizedDescriptionKey: "PNG encoding failed"])
        }
        let dir = outUrl.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        try pngData.write(to: outUrl, options: .atomic)
    }
}
