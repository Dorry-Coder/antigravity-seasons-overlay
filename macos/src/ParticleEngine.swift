import AppKit
import CoreGraphics
import Foundation

struct Particle {
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var size: Double
    var depth: Double
    var angle: Double
    var angularVel: Double
    var phase: Double
    var flutterSpeed: Double
    var colorIdx: Int
    var shapeKind: Int
    var baseAlpha: Double
}

final class ParticleEngine {
    private(set) var particles: [Particle] = []
    private(set) var activeSeason: String = "winter"
    private var targetCount: Int = 64
    private var masterOpacity: Double = 0.75
    private var bottomFrost: Bool = true
    private var globalTime: Double = 0.0

    private let colorSpace = CGColorSpaceCreateDeviceRGB()

    // Winter Snow resources
    private let snowCrystalPath: CGPath
    private let snowStarPath: CGPath
    private let snowCrystalStrokeColor: CGColor
    private let snowStarStrokeColor: CGColor
    private let snowCrystalFillGradient: CGGradient
    private let snowAuraGradient: CGGradient
    private let snowDropGradients: [CGGradient]
    private let snowDustColor: CGColor
    private let frostBandGradient: CGGradient

    // Spring Sakura resources
    private let sakuraPathA: CGPath
    private let sakuraPathB: CGPath
    private let sakuraGradients: [CGGradient]
    private let sakuraEdgeColor: CGColor
    private let sakuraMoteGradient: CGGradient

    // Summer Firefly resources
    private let fireflyHaloGradients: [CGGradient]
    private let fireflyCoreGradient: CGGradient

    // Autumn Leaf resources
    private let mapleLeafPath: CGPath
    private let ginkgoLeafPath: CGPath
    private let leafGradients: [CGGradient]
    private let leafEdgeColor: CGColor

    init() {
        // --- Winter Snow ---
        snowCrystalPath = ParticleEngine.buildDendriticSnowflakePath(radius: 8.5)
        snowStarPath = ParticleEngine.buildStarburstSnowflakePath(radius: 7.2)

        snowCrystalStrokeColor = ParticleEngine.rgba(245, 252, 255, 228)
        snowStarStrokeColor = ParticleEngine.rgba(255, 255, 255, 120)

        snowCrystalFillGradient = ParticleEngine.makeRadialGradient(
            space: colorSpace,
            stops: [
                (0.0, ParticleEngine.rgba(255, 255, 255, 245)),
                (0.48, ParticleEngine.rgba(220, 242, 255, 200)),
                (1.0, ParticleEngine.rgba(184, 224, 255, 120))
            ]
        )

        snowAuraGradient = ParticleEngine.makeRadialGradient(
            space: colorSpace,
            stops: [
                (0.0, ParticleEngine.rgba(232, 246, 255, 110)),
                (0.48, ParticleEngine.rgba(200, 232, 255, 45)),
                (1.0, ParticleEngine.rgba(200, 232, 255, 0))
            ]
        )

        snowDropGradients = [
            ParticleEngine.makeRadialGradient(
                space: colorSpace,
                stops: [
                    (0.0, ParticleEngine.rgba(255, 255, 255, 245)),
                    (0.50, ParticleEngine.rgba(234, 248, 255, 215)),
                    (0.78, ParticleEngine.rgba(196, 228, 255, 64)),
                    (1.0, ParticleEngine.rgba(196, 228, 255, 0))
                ]
            ),
            ParticleEngine.makeRadialGradient(
                space: colorSpace,
                stops: [
                    (0.0, ParticleEngine.rgba(245, 250, 255, 225)),
                    (0.50, ParticleEngine.rgba(214, 238, 255, 180)),
                    (0.78, ParticleEngine.rgba(184, 222, 252, 45)),
                    (1.0, ParticleEngine.rgba(184, 222, 252, 0))
                ]
            )
        ]

        snowDustColor = ParticleEngine.rgba(242, 250, 255, 220)
        frostBandGradient = ParticleEngine.makeLinearGradient(
            space: colorSpace,
            c1: ParticleEngine.rgba(228, 244, 255, 0),
            c2: ParticleEngine.rgba(228, 244, 255, 22)
        )

        // --- Spring Sakura ---
        sakuraPathA = ParticleEngine.buildSakuraPathA()
        sakuraPathB = ParticleEngine.buildSakuraPathB()
        sakuraGradients = [
            ParticleEngine.makeLinearGradient(space: colorSpace, c1: ParticleEngine.rgba(255, 236, 244, 238), c2: ParticleEngine.rgba(255, 178, 208, 210)),
            ParticleEngine.makeLinearGradient(space: colorSpace, c1: ParticleEngine.rgba(255, 246, 250, 235), c2: ParticleEngine.rgba(255, 198, 222, 204)),
            ParticleEngine.makeLinearGradient(space: colorSpace, c1: ParticleEngine.rgba(255, 214, 230, 228), c2: ParticleEngine.rgba(238, 146, 182, 196))
        ]
        sakuraEdgeColor = ParticleEngine.rgba(255, 247, 250, 80)
        sakuraMoteGradient = ParticleEngine.makeRadialGradient(
            space: colorSpace,
            stops: [
                (0.0, ParticleEngine.rgba(255, 240, 248, 235)),
                (0.48, ParticleEngine.rgba(255, 192, 218, 140)),
                (1.0, ParticleEngine.rgba(255, 192, 218, 0))
            ]
        )

        // --- Summer Fireflies ---
        fireflyHaloGradients = [
            ParticleEngine.makeRadialGradient(
                space: colorSpace,
                stops: [
                    (0.0, ParticleEngine.rgba(224, 255, 145, 170)),
                    (0.48, ParticleEngine.rgba(186, 255, 108, 80)),
                    (1.0, ParticleEngine.rgba(160, 255, 85, 0))
                ]
            ),
            ParticleEngine.makeRadialGradient(
                space: colorSpace,
                stops: [
                    (0.0, ParticleEngine.rgba(255, 230, 130, 170)),
                    (0.48, ParticleEngine.rgba(255, 204, 90, 80)),
                    (1.0, ParticleEngine.rgba(255, 184, 58, 0))
                ]
            )
        ]
        fireflyCoreGradient = ParticleEngine.makeRadialGradient(
            space: colorSpace,
            stops: [
                (0.0, ParticleEngine.rgba(255, 255, 244, 255)),
                (0.48, ParticleEngine.rgba(255, 248, 200, 224)),
                (1.0, ParticleEngine.rgba(255, 232, 144, 0))
            ]
        )

        // --- Autumn Leaves ---
        mapleLeafPath = ParticleEngine.buildMapleLeafPath()
        ginkgoLeafPath = ParticleEngine.buildGinkgoLeafPath()
        leafGradients = [
            ParticleEngine.makeLinearGradient(space: colorSpace, c1: ParticleEngine.rgba(238, 92, 62, 232), c2: ParticleEngine.rgba(178, 44, 36, 204)),
            ParticleEngine.makeLinearGradient(space: colorSpace, c1: ParticleEngine.rgba(248, 152, 68, 232), c2: ParticleEngine.rgba(208, 96, 32, 204)),
            ParticleEngine.makeLinearGradient(space: colorSpace, c1: ParticleEngine.rgba(248, 204, 74, 232), c2: ParticleEngine.rgba(216, 152, 30, 204)),
            ParticleEngine.makeLinearGradient(space: colorSpace, c1: ParticleEngine.rgba(212, 104, 58, 224), c2: ParticleEngine.rgba(144, 56, 32, 196))
        ]
        leafEdgeColor = ParticleEngine.rgba(255, 232, 196, 64)
    }

    func configure(season: String, count: Int, opacity: Double, bottomFrost: Bool, bounds: CGSize) {
        let seasonChanged = activeSeason.caseInsensitiveCompare(season) != .orderedSame
        activeSeason = season
        targetCount = max(4, count)
        masterOpacity = max(0.1, min(1.0, opacity))
        self.bottomFrost = bottomFrost

        let w = bounds.width > 20 ? Double(bounds.width) : 900.0
        let h = bounds.height > 20 ? Double(bounds.height) : 650.0

        if seasonChanged {
            particles.removeAll(keepingCapacity: true)
        }
        while particles.count < targetCount {
            particles.append(spawnParticle(w: w, h: h, randomY: true))
        }
        if particles.count > targetCount {
            particles.removeSubrange(targetCount..<particles.count)
        }
    }

    func remapParticles(oldSize: CGSize, newSize: CGSize) {
        guard oldSize.width > 20, oldSize.height > 20, newSize.width > 20, newSize.height > 20 else { return }
        let rx = abs(newSize.width - oldSize.width) / oldSize.width
        let ry = abs(newSize.height - oldSize.height) / oldSize.height
        if rx > 0.12 || ry > 0.12 {
            let sx = Double(newSize.width / oldSize.width)
            let sy = Double(newSize.height / oldSize.height)
            for i in particles.indices {
                particles[i].x *= sx
                particles[i].y *= sy
            }
        }
    }

    private func spawnParticle(w: Double, h: Double, randomY: Bool) -> Particle {
        let depth = Double.random(in: 0.45...1.25)
        var p = Particle(
            x: Double.random(in: 0...w),
            y: randomY ? Double.random(in: 0...h) : (-16.0 - Double.random(in: 0...26.0)),
            vx: 0,
            vy: 0,
            size: 1,
            depth: depth,
            angle: Double.random(in: 0...360.0),
            angularVel: 0,
            phase: Double.random(in: 0...(Double.pi * 2.0)),
            flutterSpeed: 1.0,
            colorIdx: 0,
            shapeKind: 0,
            baseAlpha: 0.8
        )

        if activeSeason == "winter" {
            let roll = Double.random(in: 0..<1)
            if roll < 0.17 {
                p.shapeKind = 0
                p.size = Double.random(in: 0.68...1.10)
                p.vx = (Double.random(in: 0..<1) - 0.35) * 12.0
                p.vy = Double.random(in: 24.0...42.0)
                p.angularVel = (Bool.random() ? 1.0 : -1.0) * Double.random(in: 14.0...32.0)
                p.flutterSpeed = Double.random(in: 1.1...2.0)
                p.baseAlpha = Double.random(in: 0.72...0.96)
            } else if roll < 0.31 {
                p.shapeKind = 1
                p.size = Double.random(in: 0.60...0.98)
                p.vx = (Double.random(in: 0..<1) - 0.35) * 12.0
                p.vy = Double.random(in: 21.0...37.0)
                p.angularVel = (Bool.random() ? 1.0 : -1.0) * Double.random(in: 16.0...36.0)
                p.flutterSpeed = Double.random(in: 1.2...2.1)
                p.baseAlpha = Double.random(in: 0.68...0.92)
            } else if roll < 0.68 {
                p.shapeKind = 2
                p.size = Double.random(in: 1.7...3.1)
                p.vx = (Double.random(in: 0..<1) - 0.35) * 14.0
                p.vy = Double.random(in: 18.0...38.0) * depth
                p.flutterSpeed = Double.random(in: 0.9...2.0)
                p.colorIdx = Int.random(in: 0..<snowDropGradients.count)
                p.baseAlpha = min(1.0, 0.55 + depth * 0.32)
            } else {
                p.shapeKind = 3
                p.size = Double.random(in: 0.8...1.5)
                p.vx = (Double.random(in: 0..<1) - 0.35) * 10.0
                p.vy = Double.random(in: 12.0...26.0)
                p.flutterSpeed = Double.random(in: 1.6...3.0)
                p.baseAlpha = Double.random(in: 0.38...0.72)
            }
        } else if activeSeason == "spring" {
            let roll = Double.random(in: 0..<1)
            if roll < 0.80 {
                p.shapeKind = roll < 0.45 ? 0 : 1
                p.size = Double.random(in: 0.74...1.26) * depth
                p.vx = Double.random(in: 8.0...26.0)
                p.vy = Double.random(in: 22.0...42.0) * depth
                p.angularVel = Double.random(in: -32.5...32.5)
                p.flutterSpeed = Double.random(in: 1.8...3.3)
                p.colorIdx = Int.random(in: 0..<sakuraGradients.count)
                p.baseAlpha = min(1.0, 0.58 + depth * 0.30)
            } else {
                p.shapeKind = 2
                p.size = Double.random(in: 1.2...2.2)
                p.vx = Double.random(in: 5.0...15.0)
                p.vy = Double.random(in: 13.0...25.0)
                p.flutterSpeed = Double.random(in: 1.5...2.7)
                p.baseAlpha = Double.random(in: 0.45...0.75)
            }
        } else if activeSeason == "summer" {
            p.y = Double.random(in: 0...h)
            p.shapeKind = 0
            p.size = Double.random(in: 3.4...7.6) * depth
            p.vx = Double.random(in: -8.0...8.0)
            p.vy = -Double.random(in: 6.0...18.0)
            p.flutterSpeed = Double.random(in: 0.95...2.25)
            p.colorIdx = Int.random(in: 0..<fireflyHaloGradients.count)
            p.baseAlpha = Double.random(in: 0.72...0.96)
        } else {
            p.shapeKind = Double.random(in: 0..<1) < 0.62 ? 0 : 1
            p.size = Double.random(in: 0.78...1.30) * depth
            p.vx = (Double.random(in: 0..<1) - 0.35) * 16.0
            p.vy = Double.random(in: 22.0...44.0) * depth
            p.angularVel = Double.random(in: -27.5...27.5)
            p.flutterSpeed = Double.random(in: 1.35...2.55)
            p.colorIdx = p.shapeKind == 1 ? 2 : Int.random(in: 0..<leafGradients.count)
            p.baseAlpha = min(1.0, 0.60 + depth * 0.28)
        }

        return p
    }

    func step(dt rawDt: Double, size: CGSize) {
        let dt = min(0.05, max(0.0, rawDt))
        guard dt > 0 else { return }

        globalTime += dt
        let gust = sin(globalTime * 0.42) * 9.0 + sin(globalTime * 0.17) * 4.5
        let w = size.width > 20 ? Double(size.width) : 900.0
        let h = size.height > 20 ? Double(size.height) : 650.0

        for i in particles.indices {
            particles[i].phase += dt * particles[i].flutterSpeed
            let phase = particles[i].phase
            let depth = particles[i].depth

            if activeSeason == "winter" {
                let breeze = gust * (0.45 + depth * 0.5) + sin(phase) * 11.0 * depth
                particles[i].x += (particles[i].vx + breeze) * dt
                particles[i].y += particles[i].vy * dt
                particles[i].angle += particles[i].angularVel * dt
            } else if activeSeason == "spring" {
                let sway = gust * 0.65 + sin(phase) * 20.0 * depth
                particles[i].x += (particles[i].vx + sway) * dt
                particles[i].y += particles[i].vy * dt
                particles[i].angle += particles[i].angularVel * dt
            } else if activeSeason == "summer" {
                let wanderX = sin(phase * 0.9) * 14.0
                let wanderY = cos(phase * 0.7) * 9.0
                particles[i].x += (particles[i].vx + wanderX) * dt
                particles[i].y += (particles[i].vy + wanderY) * dt
                if particles[i].y < -14.0 { particles[i].y = h + 12.0 }
                if particles[i].y > h + 14.0 { particles[i].y = -12.0 }
            } else {
                let pendulum = gust * 0.55 + sin(phase) * 26.0 * depth
                particles[i].x += (particles[i].vx + pendulum) * dt
                particles[i].y += particles[i].vy * dt
                particles[i].angle = sin(phase) * 34.0 + phase * 12.0
            }

            if activeSeason != "summer" && particles[i].y > h + 18.0 {
                particles[i].y = -16.0
                particles[i].x = Double.random(in: 0...w)
            }
            if particles[i].x < -24.0 { particles[i].x = w + 18.0 }
            if particles[i].x > w + 24.0 { particles[i].x = -18.0 }
        }
    }

    func render(in ctx: CGContext, size: CGSize) {
        let w = Double(size.width)
        let h = Double(size.height)
        guard w > 4, h > 4 else { return }

        if activeSeason == "winter" && bottomFrost {
            let bandH = min(18.0, h * 0.045)
            ctx.saveGState()
            ctx.setAlpha(CGFloat(masterOpacity))
            ctx.clip(to: CGRect(x: 0, y: h - bandH, width: w, height: bandH))
            ctx.drawLinearGradient(
                frostBandGradient,
                start: CGPoint(x: 0, y: h - bandH),
                end: CGPoint(x: 0, y: h),
                options: []
            )
            ctx.restoreGState()
        }

        for p in particles {
            if activeSeason == "winter" {
                if p.shapeKind == 0 {
                    let shimmer = 0.78 + 0.22 * sin(p.phase * 1.4)
                    ctx.saveGState()
                    ctx.setAlpha(CGFloat(p.baseAlpha * shimmer * masterOpacity))
                    ctx.translateBy(x: CGFloat(p.x), y: CGFloat(p.y))
                    ctx.rotate(by: CGFloat(p.angle * Double.pi / 180.0))
                    ctx.scaleBy(x: CGFloat(p.size), y: CGFloat(p.size))
                    ctx.drawRadialGradient(snowAuraGradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 9.5, options: [])
                    ctx.addPath(snowCrystalPath)
                    ctx.setStrokeColor(snowCrystalStrokeColor)
                    ctx.setLineWidth(0.95)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.round)
                    ctx.strokePath()
                    ctx.restoreGState()
                } else if p.shapeKind == 1 {
                    let shimmer = 0.78 + 0.22 * cos(p.phase * 1.5)
                    ctx.saveGState()
                    ctx.setAlpha(CGFloat(p.baseAlpha * shimmer * masterOpacity))
                    ctx.translateBy(x: CGFloat(p.x), y: CGFloat(p.y))
                    ctx.rotate(by: CGFloat(p.angle * Double.pi / 180.0))
                    ctx.scaleBy(x: CGFloat(p.size), y: CGFloat(p.size))
                    ctx.drawRadialGradient(snowAuraGradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 8.2, options: [])
                    ctx.saveGState()
                    ctx.addPath(snowStarPath)
                    ctx.clip()
                    ctx.drawRadialGradient(snowCrystalFillGradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 7.4, options: [])
                    ctx.restoreGState()
                    ctx.addPath(snowStarPath)
                    ctx.setStrokeColor(snowStarStrokeColor)
                    ctx.setLineWidth(0.45)
                    ctx.setLineJoin(.round)
                    ctx.strokePath()
                    ctx.restoreGState()
                } else if p.shapeKind == 2 {
                    ctx.saveGState()
                    ctx.setAlpha(CGFloat(p.baseAlpha * masterOpacity))
                    let center = CGPoint(x: p.x, y: p.y)
                    ctx.drawRadialGradient(snowDropGradients[p.colorIdx], startCenter: center, startRadius: 0, endCenter: center, endRadius: CGFloat(p.size), options: [])
                    ctx.restoreGState()
                } else {
                    let twinkle = 0.55 + 0.45 * sin(p.phase * 2.1)
                    ctx.saveGState()
                    ctx.setAlpha(CGFloat(p.baseAlpha * twinkle * masterOpacity))
                    ctx.setFillColor(snowDustColor)
                    ctx.fillEllipse(in: CGRect(x: p.x - p.size, y: p.y - p.size, width: p.size * 2, height: p.size * 2))
                    ctx.restoreGState()
                }
            } else if activeSeason == "summer" {
                let pulse = 0.16 + 0.84 * pow(sin(p.phase), 2.0)
                let alpha = p.baseAlpha * pulse * masterOpacity
                let haloR = CGFloat(p.size * 2.1)
                let coreR = CGFloat(p.size * 0.42)

                ctx.saveGState()
                ctx.setAlpha(CGFloat(alpha * 0.28))
                let t1 = CGPoint(x: p.x - p.vx * 0.14, y: p.y - p.vy * 0.14)
                ctx.drawRadialGradient(fireflyCoreGradient, startCenter: t1, startRadius: 0, endCenter: t1, endRadius: coreR * 0.85, options: [])
                ctx.restoreGState()

                ctx.saveGState()
                ctx.setAlpha(CGFloat(alpha * 0.14))
                let t2 = CGPoint(x: p.x - p.vx * 0.28, y: p.y - p.vy * 0.28)
                ctx.drawRadialGradient(fireflyCoreGradient, startCenter: t2, startRadius: 0, endCenter: t2, endRadius: coreR * 0.65, options: [])
                ctx.restoreGState()

                ctx.saveGState()
                ctx.setAlpha(CGFloat(alpha))
                let center = CGPoint(x: p.x, y: p.y)
                ctx.drawRadialGradient(fireflyHaloGradients[p.colorIdx], startCenter: center, startRadius: 0, endCenter: center, endRadius: haloR, options: [])
                ctx.drawRadialGradient(fireflyCoreGradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: coreR, options: [])
                ctx.restoreGState()
            } else if activeSeason == "spring" {
                if p.shapeKind == 2 {
                    let twinkle = 0.55 + 0.45 * sin(p.phase * 1.8)
                    ctx.saveGState()
                    ctx.setAlpha(CGFloat(p.baseAlpha * twinkle * masterOpacity))
                    let center = CGPoint(x: p.x, y: p.y)
                    ctx.drawRadialGradient(sakuraMoteGradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: CGFloat(p.size * 1.5), options: [])
                    ctx.restoreGState()
                } else {
                    let flutterScaleY = 0.40 + 0.60 * abs(cos(p.phase * 1.15))
                    let path = p.shapeKind == 1 ? sakuraPathB : sakuraPathA
                    let box = path.boundingBoxOfPath
                    ctx.saveGState()
                    ctx.setAlpha(CGFloat(p.baseAlpha * masterOpacity))
                    ctx.translateBy(x: CGFloat(p.x), y: CGFloat(p.y))
                    ctx.rotate(by: CGFloat(p.angle * Double.pi / 180.0))
                    ctx.scaleBy(x: CGFloat(p.size), y: CGFloat(p.size * flutterScaleY))

                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.clip()
                    ctx.drawLinearGradient(
                        sakuraGradients[p.colorIdx],
                        start: CGPoint(x: box.minX, y: box.minY),
                        end: CGPoint(x: box.maxX, y: box.maxY),
                        options: []
                    )
                    ctx.restoreGState()

                    ctx.addPath(path)
                    ctx.setStrokeColor(sakuraEdgeColor)
                    ctx.setLineWidth(0.55)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
            } else {
                let flutterScaleY = 0.52 + 0.48 * abs(cos(p.phase))
                let path = p.shapeKind == 1 ? ginkgoLeafPath : mapleLeafPath
                let box = path.boundingBoxOfPath
                ctx.saveGState()
                ctx.setAlpha(CGFloat(p.baseAlpha * masterOpacity))
                ctx.translateBy(x: CGFloat(p.x), y: CGFloat(p.y))
                ctx.rotate(by: CGFloat(p.angle * Double.pi / 180.0))
                ctx.scaleBy(x: CGFloat(p.size), y: CGFloat(p.size * flutterScaleY))

                ctx.saveGState()
                ctx.addPath(path)
                ctx.clip()
                ctx.drawLinearGradient(
                    leafGradients[p.colorIdx],
                    start: CGPoint(x: box.minX, y: box.minY),
                    end: CGPoint(x: box.maxX, y: box.maxY),
                    options: []
                )
                ctx.restoreGState()

                ctx.addPath(path)
                ctx.setStrokeColor(leafEdgeColor)
                ctx.setLineWidth(0.5)
                ctx.strokePath()
                ctx.restoreGState()
            }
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

        // Flip to top-left origin to match SeasonView
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)

        let bgGrad = makeLinearGradient(space: CGColorSpaceCreateDeviceRGB(), c1: rgba(18, 21, 31, 255), c2: rgba(12, 14, 22, 255))
        ctx.drawLinearGradient(bgGrad, start: .zero, end: CGPoint(x: 0, y: CGFloat(height)), options: [])

        ctx.setFillColor(rgba(255, 255, 255, 38))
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

    // MARK: - Path & Gradient Helpers

    private static func rgba(_ r: UInt8, _ g: UInt8, _ b: UInt8, _ a: UInt8) -> CGColor {
        return CGColor(
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            components: [CGFloat(r) / 255.0, CGFloat(g) / 255.0, CGFloat(b) / 255.0, CGFloat(a) / 255.0]
        )!
    }

    private static func makeRadialGradient(space: CGColorSpace, stops: [(CGFloat, CGColor)]) -> CGGradient {
        let colors = stops.map { $0.1 } as CFArray
        var locs = stops.map { $0.0 }
        return CGGradient(colorsSpace: space, colors: colors, locations: &locs)!
    }

    private static func makeLinearGradient(space: CGColorSpace, c1: CGColor, c2: CGColor) -> CGGradient {
        var locs: [CGFloat] = [0.0, 1.0]
        return CGGradient(colorsSpace: space, colors: [c1, c2] as CFArray, locations: &locs)!
    }

    private static func buildDendriticSnowflakePath(radius: Double) -> CGPath {
        let p = CGMutablePath()
        for k in 0..<6 {
            let a = Double(k) * Double.pi / 3.0
            let c = cos(a)
            let s = sin(a)
            p.move(to: .zero)
            p.addLine(to: CGPoint(x: c * radius, y: s * radius))

            let stations = [0.46, 0.74]
            let twigLens = [radius * 0.34, radius * 0.24]
            for idx in 0..<stations.count {
                let bx = c * (radius * stations[idx])
                let by = s * (radius * stations[idx])
                let a1 = a + Double.pi * 0.28
                let a2 = a - Double.pi * 0.28
                p.move(to: CGPoint(x: bx, y: by))
                p.addLine(to: CGPoint(x: bx + cos(a1) * twigLens[idx], y: by + sin(a1) * twigLens[idx]))
                p.move(to: CGPoint(x: bx, y: by))
                p.addLine(to: CGPoint(x: bx + cos(a2) * twigLens[idx], y: by + sin(a2) * twigLens[idx]))
            }
        }
        let hexR = radius * 0.24
        p.move(to: CGPoint(x: hexR, y: 0))
        for k in 1..<6 {
            let a = Double(k) * Double.pi / 3.0
            p.addLine(to: CGPoint(x: cos(a) * hexR, y: sin(a) * hexR))
        }
        p.closeSubpath()
        return p
    }

    private static func buildStarburstSnowflakePath(radius: Double) -> CGPath {
        let p = CGMutablePath()
        let innerR = radius * 0.22
        p.move(to: CGPoint(x: radius, y: 0))
        for i in 1..<12 {
            let a = Double(i) * Double.pi / 6.0
            let r = (i % 2 == 0) ? radius : innerR
            p.addLine(to: CGPoint(x: cos(a) * r, y: sin(a) * r))
        }
        p.closeSubpath()
        return p
    }

    private static func buildSakuraPathA() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -5.8, y: 0.2))
        p.addCurve(to: CGPoint(x: 6.0, y: -1.6), control1: CGPoint(x: -3.6, y: -4.6), control2: CGPoint(x: 2.2, y: -4.8))
        p.addLine(to: CGPoint(x: 3.8, y: 0.0))
        p.addLine(to: CGPoint(x: 6.0, y: 1.6))
        p.addCurve(to: CGPoint(x: -5.8, y: 0.2), control1: CGPoint(x: 2.2, y: 4.8), control2: CGPoint(x: -3.6, y: 4.6))
        p.closeSubpath()
        return p
    }

    private static func buildSakuraPathB() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -5.5, y: 0.4))
        p.addCurve(to: CGPoint(x: 5.6, y: -0.6), control1: CGPoint(x: -2.2, y: -3.2), control2: CGPoint(x: 3.0, y: -3.0))
        p.addLine(to: CGPoint(x: 4.0, y: 0.3))
        p.addCurve(to: CGPoint(x: -5.5, y: 0.4), control1: CGPoint(x: 2.0, y: 2.4), control2: CGPoint(x: -2.6, y: 2.5))
        p.closeSubpath()
        return p
    }

    private static func buildMapleLeafPath() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0.0, y: 7.6))
        p.addLine(to: CGPoint(x: 0.6, y: 4.4))
        p.addLine(to: CGPoint(x: 4.6, y: 5.0))
        p.addLine(to: CGPoint(x: 3.8, y: 2.2))
        p.addLine(to: CGPoint(x: 7.4, y: 0.2))
        p.addLine(to: CGPoint(x: 4.4, y: -1.2))
        p.addLine(to: CGPoint(x: 5.6, y: -4.4))
        p.addLine(to: CGPoint(x: 2.2, y: -3.4))
        p.addLine(to: CGPoint(x: 0.0, y: -7.8))
        p.addLine(to: CGPoint(x: -2.2, y: -3.4))
        p.addLine(to: CGPoint(x: -5.6, y: -4.4))
        p.addLine(to: CGPoint(x: -4.4, y: -1.2))
        p.addLine(to: CGPoint(x: -7.4, y: 0.2))
        p.addLine(to: CGPoint(x: -3.8, y: 2.2))
        p.addLine(to: CGPoint(x: -4.6, y: 5.0))
        p.addLine(to: CGPoint(x: -0.6, y: 4.4))
        p.closeSubpath()
        return p
    }

    private static func buildGinkgoLeafPath() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0.0, y: 6.2))
        p.addLine(to: CGPoint(x: 0.5, y: 2.8))
        p.addCurve(to: CGPoint(x: 5.8, y: -4.6), control1: CGPoint(x: 3.8, y: 1.4), control2: CGPoint(x: 6.6, y: -1.8))
        p.addCurve(to: CGPoint(x: 0.3, y: -3.2), control1: CGPoint(x: 3.6, y: -6.2), control2: CGPoint(x: 1.2, y: -5.6))
        p.addLine(to: CGPoint(x: 0.0, y: -4.4))
        p.addLine(to: CGPoint(x: -0.3, y: -3.2))
        p.addCurve(to: CGPoint(x: -5.8, y: -4.6), control1: CGPoint(x: -1.2, y: -5.6), control2: CGPoint(x: -3.6, y: -6.2))
        p.addCurve(to: CGPoint(x: -0.5, y: 2.8), control1: CGPoint(x: -6.6, y: -1.8), control2: CGPoint(x: -3.8, y: 1.4))
        p.closeSubpath()
        return p
    }
}
