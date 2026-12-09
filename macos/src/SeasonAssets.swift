import CoreGraphics
import Foundation

final class SeasonAssets {
    static let deviceRGB = CGColorSpaceCreateDeviceRGB()
    private let colorSpace = SeasonAssets.deviceRGB

    // Winter Snow resources
    let snowCrystalPath: CGPath
    let snowStarPath: CGPath
    let snowCrystalStrokeColor: CGColor
    let snowStarStrokeColor: CGColor
    let snowCrystalFillGradient: CGGradient
    let snowAuraGradient: CGGradient
    let snowDropGradients: [CGGradient]
    let snowDustColor: CGColor
    let frostBandGradient: CGGradient

    // Spring Sakura resources
    let sakuraPathA: CGPath
    let sakuraPathB: CGPath
    let sakuraBoundsA: CGRect
    let sakuraBoundsB: CGRect
    let sakuraGradients: [CGGradient]
    let sakuraEdgeColor: CGColor
    let sakuraMoteGradient: CGGradient

    // Summer Firefly resources
    let fireflyHaloGradients: [CGGradient]
    let fireflyCoreGradient: CGGradient

    // Autumn Leaf resources
    let mapleLeafPath: CGPath
    let ginkgoLeafPath: CGPath
    let mapleLeafBounds: CGRect
    let ginkgoLeafBounds: CGRect
    let leafGradients: [CGGradient]
    let leafEdgeColor: CGColor

    init() {
        snowCrystalPath = SeasonAssets.buildDendriticSnowflakePath(radius: 8.5)
        snowStarPath = SeasonAssets.buildStarburstSnowflakePath(radius: 7.2)
        snowCrystalStrokeColor = SeasonAssets.rgba(245, 252, 255, 228)
        snowStarStrokeColor = SeasonAssets.rgba(255, 255, 255, 120)

        snowCrystalFillGradient = SeasonAssets.makeRadialGradient(
            space: colorSpace,
            stops: [
                (0.0, SeasonAssets.rgba(255, 255, 255, 245)),
                (0.48, SeasonAssets.rgba(220, 242, 255, 200)),
                (1.0, SeasonAssets.rgba(184, 224, 255, 120))
            ]
        )

        snowAuraGradient = SeasonAssets.makeRadialGradient(
            space: colorSpace,
            stops: [
                (0.0, SeasonAssets.rgba(232, 246, 255, 110)),
                (0.48, SeasonAssets.rgba(200, 232, 255, 45)),
                (1.0, SeasonAssets.rgba(200, 232, 255, 0))
            ]
        )

        snowDropGradients = [
            SeasonAssets.makeRadialGradient(
                space: colorSpace,
                stops: [
                    (0.0, SeasonAssets.rgba(255, 255, 255, 245)),
                    (0.50, SeasonAssets.rgba(234, 248, 255, 215)),
                    (0.78, SeasonAssets.rgba(196, 228, 255, 64)),
                    (1.0, SeasonAssets.rgba(196, 228, 255, 0))
                ]
            ),
            SeasonAssets.makeRadialGradient(
                space: colorSpace,
                stops: [
                    (0.0, SeasonAssets.rgba(245, 250, 255, 225)),
                    (0.50, SeasonAssets.rgba(214, 238, 255, 180)),
                    (0.78, SeasonAssets.rgba(184, 222, 252, 45)),
                    (1.0, SeasonAssets.rgba(184, 222, 252, 0))
                ]
            )
        ]

        snowDustColor = SeasonAssets.rgba(242, 250, 255, 220)
        frostBandGradient = SeasonAssets.makeLinearGradient(
            space: colorSpace,
            c1: SeasonAssets.rgba(228, 244, 255, 0),
            c2: SeasonAssets.rgba(228, 244, 255, 22)
        )

        sakuraPathA = SeasonAssets.buildSakuraPathA()
        sakuraPathB = SeasonAssets.buildSakuraPathB()
        sakuraBoundsA = sakuraPathA.boundingBoxOfPath
        sakuraBoundsB = sakuraPathB.boundingBoxOfPath
        sakuraGradients = [
            SeasonAssets.makeLinearGradient(space: colorSpace, c1: SeasonAssets.rgba(255, 236, 244, 238), c2: SeasonAssets.rgba(255, 178, 208, 210)),
            SeasonAssets.makeLinearGradient(space: colorSpace, c1: SeasonAssets.rgba(255, 246, 250, 235), c2: SeasonAssets.rgba(255, 198, 222, 204)),
            SeasonAssets.makeLinearGradient(space: colorSpace, c1: SeasonAssets.rgba(255, 214, 230, 228), c2: SeasonAssets.rgba(238, 146, 182, 196))
        ]
        sakuraEdgeColor = SeasonAssets.rgba(255, 247, 250, 80)
        sakuraMoteGradient = SeasonAssets.makeRadialGradient(
            space: colorSpace,
            stops: [
                (0.0, SeasonAssets.rgba(255, 240, 248, 235)),
                (0.48, SeasonAssets.rgba(255, 192, 218, 140)),
                (1.0, SeasonAssets.rgba(255, 192, 218, 0))
            ]
        )

        fireflyHaloGradients = [
            SeasonAssets.makeRadialGradient(
                space: colorSpace,
                stops: [
                    (0.0, SeasonAssets.rgba(224, 255, 145, 170)),
                    (0.48, SeasonAssets.rgba(186, 255, 108, 80)),
                    (1.0, SeasonAssets.rgba(160, 255, 85, 0))
                ]
            ),
            SeasonAssets.makeRadialGradient(
                space: colorSpace,
                stops: [
                    (0.0, SeasonAssets.rgba(255, 230, 130, 170)),
                    (0.48, SeasonAssets.rgba(255, 204, 90, 80)),
                    (1.0, SeasonAssets.rgba(255, 184, 58, 0))
                ]
            )
        ]
        fireflyCoreGradient = SeasonAssets.makeRadialGradient(
            space: colorSpace,
            stops: [
                (0.0, SeasonAssets.rgba(255, 255, 244, 255)),
                (0.48, SeasonAssets.rgba(255, 248, 200, 224)),
                (1.0, SeasonAssets.rgba(255, 232, 144, 0))
            ]
        )

        mapleLeafPath = SeasonAssets.buildMapleLeafPath()
        ginkgoLeafPath = SeasonAssets.buildGinkgoLeafPath()
        mapleLeafBounds = mapleLeafPath.boundingBoxOfPath
        ginkgoLeafBounds = ginkgoLeafPath.boundingBoxOfPath
        leafGradients = [
            SeasonAssets.makeLinearGradient(space: colorSpace, c1: SeasonAssets.rgba(238, 92, 62, 232), c2: SeasonAssets.rgba(178, 44, 36, 204)),
            SeasonAssets.makeLinearGradient(space: colorSpace, c1: SeasonAssets.rgba(248, 152, 68, 232), c2: SeasonAssets.rgba(208, 96, 32, 204)),
            SeasonAssets.makeLinearGradient(space: colorSpace, c1: SeasonAssets.rgba(248, 204, 74, 232), c2: SeasonAssets.rgba(216, 152, 30, 204)),
            SeasonAssets.makeLinearGradient(space: colorSpace, c1: SeasonAssets.rgba(212, 104, 58, 224), c2: SeasonAssets.rgba(144, 56, 32, 196))
        ]
        leafEdgeColor = SeasonAssets.rgba(255, 232, 196, 64)
    }

    static func rgba(_ r: UInt8, _ g: UInt8, _ b: UInt8, _ a: UInt8) -> CGColor {
        return CGColor(
            colorSpace: SeasonAssets.deviceRGB,
            components: [CGFloat(r) / 255.0, CGFloat(g) / 255.0, CGFloat(b) / 255.0, CGFloat(a) / 255.0]
        )!
    }

    static func makeRadialGradient(space: CGColorSpace, stops: [(CGFloat, CGColor)]) -> CGGradient {
        let colors = stops.map { $0.1 } as CFArray
        var locs = stops.map { $0.0 }
        return CGGradient(colorsSpace: space, colors: colors, locations: &locs)!
    }

    static func makeLinearGradient(space: CGColorSpace, c1: CGColor, c2: CGColor) -> CGGradient {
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
