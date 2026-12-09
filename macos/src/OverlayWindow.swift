import AppKit
import Foundation

final class SeasonView: NSView {
    let engine: ParticleEngine
    private var lastBoundsSize: CGSize = .zero

    init(engine: ParticleEngine) {
        self.engine = engine
        super.init(frame: .zero)
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool {
        return true
    }

    override func setFrameSize(_ newSize: NSSize) {
        let old = lastBoundsSize
        super.setFrameSize(newSize)
        if old.width > 20 && old.height > 20 {
            engine.remapParticles(oldSize: old, newSize: newSize)
        }
        if newSize.width > 20 && newSize.height > 20 {
            lastBoundsSize = newSize
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        engine.render(in: ctx, size: bounds.size)
    }
}

final class OverlayController {
    private var config: AppConfig
    private let launchedWithAgy: Bool
    private let selfPid: pid_t = ProcessInfo.processInfo.processIdentifier
    private let createdAt = Date()

    private let engine = ParticleEngine()
    private let view: SeasonView
    private let window: NSWindow

    private var trackTimer: Timer?
    private var renderTimer: Timer?
    private var lastRenderDate = Date()
    private var currentInterval: TimeInterval = 0.12

    private(set) var isTrackingStarted = false
    private(set) var trackTickCount = 0
    private var isActiveVisible = false
    private var lastStatusText = ""

    private var currentTargetWindowNumber: Int = 0
    private var currentTargetOwner: String = "Antigravity"
    private var lastFullScanDate = Date.distantPast
    private var lastOrderedTargetWindowNumber: Int = 0
    private var lastOrderDate = Date.distantPast
    private var lastDesktopMode: Bool?

    private var hasSeenTargetProcess = false
    private var targetMissingSince: Date?
    private var autoExitFired = false

    var onStatusChanged: ((String) -> Void)?
    var onAutoExitRequested: (() -> Void)?
    var onSeasonAutoChanged: (() -> Void)?

    init(config: AppConfig, launchedWithAgy: Bool) {
        self.config = config
        self.launchedWithAgy = launchedWithAgy
        self.view = SeasonView(engine: engine)

        self.window = NSWindow(
            contentRect: NSRect(x: -32000, y: -32000, width: 300, height: 200),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        self.window.isOpaque = false
        self.window.backgroundColor = .clear
        self.window.hasShadow = false
        self.window.ignoresMouseEvents = true
        self.window.level = .normal
        self.window.collectionBehavior = [.stationary, .ignoresCycle, .fullScreenAuxiliary]
        self.window.isReleasedWhenClosed = false
        self.window.contentView = self.view

        applyConfig(config)
    }

    func applyConfig(_ nextConfig: AppConfig) {
        let prevCustom = self.config.CustomProcessName.trimmingCharacters(in: .whitespacesAndNewlines)
        let nextCustom = nextConfig.CustomProcessName.trimmingCharacters(in: .whitespacesAndNewlines)
        if prevCustom.caseInsensitiveCompare(nextCustom) != .orderedSame {
            currentTargetWindowNumber = 0
            lastFullScanDate = Date.distantPast
            lastOrderedTargetWindowNumber = 0
            currentTargetOwner = nextCustom.isEmpty ? "Antigravity" : nextCustom
        }
        self.config = nextConfig
        engine.configure(
            season: config.resolveSeason(),
            count: config.getParticleCount(),
            opacity: config.getOpacityValue(),
            bottomFrost: config.BottomFrost,
            bounds: view.bounds.size
        )
        if isTrackingStarted {
            updateTracking()
        }
    }

    func startTracking() {
        isTrackingStarted = true
        scheduleTrackTimer(interval: 0.12)
        updateTracking()
    }

    private func scheduleTrackTimer(interval: TimeInterval) {
        if trackTimer != nil && abs(currentInterval - interval) < 0.01 {
            return
        }
        currentInterval = interval
        trackTimer?.invalidate()
        let t = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.updateTracking()
        }
        RunLoop.main.add(t, forMode: .common)
        trackTimer = t
    }

    func updateTracking() {
        trackTickCount += 1
        let now = Date()

        if config.Season.caseInsensitiveCompare("auto") == .orderedSame {
            let expected = config.resolveSeason()
            if expected.caseInsensitiveCompare(engine.activeSeason) != .orderedSame {
                engine.configure(
                    season: expected,
                    count: config.getParticleCount(),
                    opacity: config.getOpacityValue(),
                    bottomFrost: config.BottomFrost,
                    bounds: view.bounds.size
                )
                onSeasonAutoChanged?()
            }
        }

        if config.Paused {
            currentTargetWindowNumber = 0
            setOverlayActive(false, status: "已暂停特效")
            checkAutoExit(now: now)
            return
        }

        if config.CoverageMode.caseInsensitiveCompare("desktop") == .orderedSame {
            currentTargetWindowNumber = 0
            lastOrderedTargetWindowNumber = 0
            let screenFrame = (NSScreen.screens.first ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
            let enteredDesktop = (lastDesktopMode != true)
            if enteredDesktop {
                window.level = .floating
                window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
                lastDesktopMode = true
            }
            applyFrameIfChanged(screenFrame)
            setOverlayActive(true, status: "已覆盖整个屏幕", isDesktop: true)
            if enteredDesktop {
                window.orderFrontRegardless()
            }
            return
        }

        if lastDesktopMode != false {
            window.level = .normal
            window.collectionBehavior = [.stationary, .ignoresCycle, .fullScreenAuxiliary]
            lastDesktopMode = false
        }
        var targetWinNum = 0
        var targetQuartzRect: CGRect?
        var targetOwner = currentTargetOwner

        if currentTargetWindowNumber > 0 &&
           now.timeIntervalSince(lastFullScanDate) < 2.0,
           let fastRect = WindowTracker.fastQueryWindow(windowNumber: currentTargetWindowNumber) {
            targetWinNum = currentTargetWindowNumber
            targetQuartzRect = fastRect
        } else {
            lastFullScanDate = now
            if let found = WindowTracker.findTargetWindow(customName: config.CustomProcessName, selfPid: selfPid) {
                targetWinNum = found.windowNumber
                targetQuartzRect = found.quartzRect
                targetOwner = found.ownerName
            }
        }

        guard targetWinNum > 0, let qRect = targetQuartzRect else {
            currentTargetWindowNumber = 0
            setOverlayActive(false, status: "等待 Antigravity 窗口...")
            checkAutoExit(now: now)
            return
        }

        hasSeenTargetProcess = true
        targetMissingSince = nil
        currentTargetWindowNumber = targetWinNum
        currentTargetOwner = targetOwner

        var frame = WindowTracker.quartzToAppKit(qRect)
        if frame.width < 120 || frame.height < 100 {
            setOverlayActive(false, status: "目标窗口过小")
            return
        }

        // AppKit origin is bottom-left, so trimming the top titlebar reduces height only.
        if config.CoverageMode.caseInsensitiveCompare("chat") == .orderedSame {
            let topInset: CGFloat = 38.0
            let leftInset: CGFloat = frame.width >= 540.0 ? min(235.0, frame.width * 0.17) : 0.0
            if frame.width - leftInset >= 220.0 {
                frame.origin.x += leftInset
                frame.size.width -= leftInset
            }
            if frame.height - topInset >= 140.0 {
                frame.size.height -= topInset
            }
        } else {
            let topInset: CGFloat = 32.0
            if frame.height - topInset >= 140.0 {
                frame.size.height -= topInset
            }
        }

        applyFrameIfChanged(frame)
        setOverlayActive(true, status: "已贴合: " + targetOwner, isDesktop: false, targetWindowNumber: targetWinNum)
        if targetWinNum != lastOrderedTargetWindowNumber || now.timeIntervalSince(lastOrderDate) >= 0.48 {
            window.order(.above, relativeTo: targetWinNum)
            lastOrderedTargetWindowNumber = targetWinNum
            lastOrderDate = now
        }
    }

    private func checkAutoExit(now: Date) {
        if !autoExitFired && config.AutoExitWithAgy {
            if WindowTracker.isProcessRunning(customName: config.CustomProcessName) {
                hasSeenTargetProcess = true
                targetMissingSince = nil
            } else if hasSeenTargetProcess || (launchedWithAgy && now.timeIntervalSince(createdAt) >= 45.0) {
                if targetMissingSince == nil {
                    targetMissingSince = now
                } else if let missingAt = targetMissingSince, now.timeIntervalSince(missingAt) >= 4.0 {
                    autoExitFired = true
                    onAutoExitRequested?()
                }
            }
        }
    }

    private func applyFrameIfChanged(_ target: NSRect) {
        let cur = window.frame
        if abs(cur.origin.x - target.origin.x) > 0.6 ||
           abs(cur.origin.y - target.origin.y) > 0.6 ||
           abs(cur.size.width - target.size.width) > 0.6 ||
           abs(cur.size.height - target.size.height) > 0.6 {
            window.setFrame(target, display: false)
        }
    }

    private func setOverlayActive(_ active: Bool, status: String, isDesktop: Bool = false, targetWindowNumber: Int = 0) {
        if status != lastStatusText {
            lastStatusText = status
            onStatusChanged?(status)
        }

        if active == isActiveVisible {
            return
        }
        isActiveVisible = active

        if active {
            scheduleTrackTimer(interval: 0.12)
            lastRenderDate = Date()
            if isDesktop {
                window.orderFrontRegardless()
            } else if targetWindowNumber > 0 {
                window.order(.above, relativeTo: targetWindowNumber)
                lastOrderedTargetWindowNumber = targetWindowNumber
                lastOrderDate = Date()
            } else if !window.isVisible {
                window.orderFrontRegardless()
            }
            if renderTimer == nil {
                let rt = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                    self?.onRenderTick()
                }
                RunLoop.main.add(rt, forMode: .common)
                renderTimer = rt
            }
        } else {
            lastOrderedTargetWindowNumber = 0
            scheduleTrackTimer(interval: 1.5)
            renderTimer?.invalidate()
            renderTimer = nil
            if window.isVisible {
                window.orderOut(nil)
            }
        }
    }

    private func onRenderTick() {
        guard isActiveVisible && !config.Paused else { return }
        let now = Date()
        let dt = now.timeIntervalSince(lastRenderDate)
        lastRenderDate = now
        guard dt > 0.001 else { return }

        engine.step(dt: dt, size: view.bounds.size)
        view.needsDisplay = true
    }

    func shutdownCleanly() {
        trackTimer?.invalidate()
        trackTimer = nil
        renderTimer?.invalidate()
        renderTimer = nil
        window.orderOut(nil)
        window.close()
    }
}
