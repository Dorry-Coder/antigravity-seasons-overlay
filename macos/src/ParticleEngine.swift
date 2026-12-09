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
    private let assets = SeasonAssets()

    private var targetCount: Int = 64
    private var masterOpacity: Double = 0.75
    private var bottomFrost: Bool = true
    private var globalTime: Double = 0.0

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
                p.colorIdx = Int.random(in: 0..<assets.snowDropGradients.count)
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
                p.colorIdx = Int.random(in: 0..<assets.sakuraGradients.count)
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
            p.colorIdx = Int.random(in: 0..<assets.fireflyHaloGradients.count)
            p.baseAlpha = Double.random(in: 0.72...0.96)
        } else {
            p.shapeKind = Double.random(in: 0..<1) < 0.62 ? 0 : 1
            p.size = Double.random(in: 0.78...1.30) * depth
            p.vx = (Double.random(in: 0..<1) - 0.35) * 16.0
            p.vy = Double.random(in: 22.0...44.0) * depth
            p.angularVel = Double.random(in: -27.5...27.5)
            p.flutterSpeed = Double.random(in: 1.35...2.55)
            p.colorIdx = p.shapeKind == 1 ? 2 : Int.random(in: 0..<assets.leafGradients.count)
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
                assets.frostBandGradient,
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
                    ctx.drawRadialGradient(assets.snowAuraGradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 9.5, options: [])
                    ctx.addPath(assets.snowCrystalPath)
                    ctx.setStrokeColor(assets.snowCrystalStrokeColor)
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
                    ctx.drawRadialGradient(assets.snowAuraGradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 8.2, options: [])
                    ctx.saveGState()
                    ctx.addPath(assets.snowStarPath)
                    ctx.clip()
                    ctx.drawRadialGradient(assets.snowCrystalFillGradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 7.4, options: [])
                    ctx.restoreGState()
                    ctx.addPath(assets.snowStarPath)
                    ctx.setStrokeColor(assets.snowStarStrokeColor)
                    ctx.setLineWidth(0.45)
                    ctx.setLineJoin(.round)
                    ctx.strokePath()
                    ctx.restoreGState()
                } else if p.shapeKind == 2 {
                    ctx.saveGState()
                    ctx.setAlpha(CGFloat(p.baseAlpha * masterOpacity))
                    let center = CGPoint(x: p.x, y: p.y)
                    ctx.drawRadialGradient(assets.snowDropGradients[p.colorIdx], startCenter: center, startRadius: 0, endCenter: center, endRadius: CGFloat(p.size), options: [])
                    ctx.restoreGState()
                } else {
                    let twinkle = 0.55 + 0.45 * sin(p.phase * 2.1)
                    ctx.saveGState()
                    ctx.setAlpha(CGFloat(p.baseAlpha * twinkle * masterOpacity))
                    ctx.setFillColor(assets.snowDustColor)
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
                ctx.drawRadialGradient(assets.fireflyCoreGradient, startCenter: t1, startRadius: 0, endCenter: t1, endRadius: coreR * 0.85, options: [])
                ctx.restoreGState()

                ctx.saveGState()
                ctx.setAlpha(CGFloat(alpha * 0.14))
                let t2 = CGPoint(x: p.x - p.vx * 0.28, y: p.y - p.vy * 0.28)
                ctx.drawRadialGradient(assets.fireflyCoreGradient, startCenter: t2, startRadius: 0, endCenter: t2, endRadius: coreR * 0.65, options: [])
                ctx.restoreGState()

                ctx.saveGState()
                ctx.setAlpha(CGFloat(alpha))
                let center = CGPoint(x: p.x, y: p.y)
                ctx.drawRadialGradient(assets.fireflyHaloGradients[p.colorIdx], startCenter: center, startRadius: 0, endCenter: center, endRadius: haloR, options: [])
                ctx.drawRadialGradient(assets.fireflyCoreGradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: coreR, options: [])
                ctx.restoreGState()
            } else if activeSeason == "spring" {
                if p.shapeKind == 2 {
                    let twinkle = 0.55 + 0.45 * sin(p.phase * 1.8)
                    ctx.saveGState()
                    ctx.setAlpha(CGFloat(p.baseAlpha * twinkle * masterOpacity))
                    let center = CGPoint(x: p.x, y: p.y)
                    ctx.drawRadialGradient(assets.sakuraMoteGradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: CGFloat(p.size * 1.5), options: [])
                    ctx.restoreGState()
                } else {
                    let flutterScaleY = 0.40 + 0.60 * abs(cos(p.phase * 1.15))
                    let isB = p.shapeKind == 1
                    let path = isB ? assets.sakuraPathB : assets.sakuraPathA
                    let box = isB ? assets.sakuraBoundsB : assets.sakuraBoundsA
                    drawGradientShape(in: ctx, p: p, path: path, bounds: box, gradient: assets.sakuraGradients[p.colorIdx], edgeColor: assets.sakuraEdgeColor, edgeWidth: 0.55, scaleY: p.size * flutterScaleY)
                }
            } else {
                let flutterScaleY = 0.52 + 0.48 * abs(cos(p.phase))
                let isGinkgo = p.shapeKind == 1
                let path = isGinkgo ? assets.ginkgoLeafPath : assets.mapleLeafPath
                let box = isGinkgo ? assets.ginkgoLeafBounds : assets.mapleLeafBounds
                drawGradientShape(in: ctx, p: p, path: path, bounds: box, gradient: assets.leafGradients[p.colorIdx], edgeColor: assets.leafEdgeColor, edgeWidth: 0.5, scaleY: p.size * flutterScaleY)
            }
        }
    }

    private func drawGradientShape(
        in ctx: CGContext,
        p: Particle,
        path: CGPath,
        bounds box: CGRect,
        gradient: CGGradient,
        edgeColor: CGColor,
        edgeWidth: CGFloat,
        scaleY: Double
    ) {
        ctx.saveGState()
        ctx.setAlpha(CGFloat(p.baseAlpha * masterOpacity))
        ctx.translateBy(x: CGFloat(p.x), y: CGFloat(p.y))
        ctx.rotate(by: CGFloat(p.angle * Double.pi / 180.0))
        ctx.scaleBy(x: CGFloat(p.size), y: CGFloat(scaleY))

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: box.minX, y: box.minY),
            end: CGPoint(x: box.maxX, y: box.maxY),
            options: []
        )
        ctx.restoreGState()

        ctx.addPath(path)
        ctx.setStrokeColor(edgeColor)
        ctx.setLineWidth(edgeWidth)
        ctx.strokePath()
        ctx.restoreGState()
    }
}
