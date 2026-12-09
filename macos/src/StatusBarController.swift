import AppKit
import Foundation

final class StatusBarController: NSObject {
    private var config: AppConfig
    private let configUrl: URL
    private let overlay: OverlayController
    private let statusItem: NSStatusItem
    private let menu = NSMenu()
    private let selfPid: pid_t = ProcessInfo.processInfo.processIdentifier

    private var statusMenuItem: NSMenuItem!
    private var winterItem: NSMenuItem!
    private var springItem: NSMenuItem!
    private var summerItem: NSMenuItem!
    private var autumnItem: NSMenuItem!
    private var autoSeasonItem: NSMenuItem!

    private var densityLowItem: NSMenuItem!
    private var densityMedItem: NSMenuItem!
    private var densityHighItem: NSMenuItem!

    private var opacityLowItem: NSMenuItem!
    private var opacityMedItem: NSMenuItem!
    private var opacityHighItem: NSMenuItem!

    private var covChatItem: NSMenuItem!
    private var covFullItem: NSMenuItem!
    private var covDesktopItem: NSMenuItem!

    private var frostItem: NSMenuItem!
    private var pauseItem: NSMenuItem!
    private var autoExitItem: NSMenuItem!
    private var resetTargetItem: NSMenuItem!

    private var lockTimer: Timer?
    private var lockCountdown = 0
    private var latestStatus = "初始化中..."

    init(config: AppConfig, configUrl: URL, overlay: OverlayController) {
        self.config = config
        self.configUrl = configUrl
        self.overlay = overlay
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()

        buildMenu()
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(onStatusBarClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        overlay.onStatusChanged = { [weak self] text in
            self?.latestStatus = text
            self?.statusMenuItem.title = "状态: " + text
            self?.updateTooltip()
        }
        overlay.onAutoExitRequested = { [weak self] in
            self?.exitApp()
        }
        overlay.onSeasonAutoChanged = { [weak self] in
            self?.refreshVisuals()
        }

        refreshVisuals()
    }

    private func buildMenu() {
        statusMenuItem = NSMenuItem(title: "状态: 等待 Antigravity 窗口...", action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)
        menu.addItem(NSMenuItem.separator())

        winterItem = makeItem("冬日飘雪", action: #selector(selectWinter))
        springItem = makeItem("春日落樱", action: #selector(selectSpring))
        summerItem = makeItem("夏夜萤火", action: #selector(selectSummer))
        autumnItem = makeItem("秋日落叶", action: #selector(selectAutumn))
        autoSeasonItem = makeItem("随当前月份自动 (默认)", action: #selector(selectAutoSeason))
        [winterItem, springItem, summerItem, autumnItem, autoSeasonItem].forEach { menu.addItem($0) }
        menu.addItem(NSMenuItem.separator())

        let densityParent = NSMenuItem(title: "粒子密度", action: nil, keyEquivalent: "")
        let densitySub = NSMenu()
        densityLowItem = makeItem("稀疏 (轻柔)", action: #selector(selectDensityLow))
        densityMedItem = makeItem("适中", action: #selector(selectDensityMed))
        densityHighItem = makeItem("纷飞 (默认)", action: #selector(selectDensityHigh))
        [densityLowItem, densityMedItem, densityHighItem].forEach { densitySub.addItem($0) }
        densityParent.submenu = densitySub
        menu.addItem(densityParent)

        let opacityParent = NSMenuItem(title: "柔和透明度", action: nil, keyEquivalent: "")
        let opacitySub = NSMenu()
        opacityLowItem = makeItem("极淡雅 (55%)", action: #selector(selectOpacityLow))
        opacityMedItem = makeItem("柔和 (75%)", action: #selector(selectOpacityMed))
        opacityHighItem = makeItem("清晰 (95%)", action: #selector(selectOpacityHigh))
        [opacityLowItem, opacityMedItem, opacityHighItem].forEach { opacitySub.addItem($0) }
        opacityParent.submenu = opacitySub
        menu.addItem(opacityParent)

        let covParent = NSMenuItem(title: "覆盖范围", action: nil, keyEquivalent: "")
        let covSub = NSMenu()
        covChatItem = makeItem("仅主会话区 (默认)", action: #selector(selectCovChat))
        covFullItem = makeItem("整个 AGY 窗口", action: #selector(selectCovFull))
        covDesktopItem = makeItem("整个屏幕", action: #selector(selectCovDesktop))
        [covChatItem, covFullItem, covDesktopItem].forEach { covSub.addItem($0) }
        covParent.submenu = covSub
        menu.addItem(covParent)

        frostItem = makeItem("冬雪底部柔霜", action: #selector(toggleFrost))
        pauseItem = makeItem("暂停特效", action: #selector(togglePause))
        autoExitItem = makeItem("随 AGY 关闭而自动退出 (默认)", action: #selector(toggleAutoExit))
        menu.addItem(frostItem)
        menu.addItem(pauseItem)
        menu.addItem(autoExitItem)
        menu.addItem(NSMenuItem.separator())

        menu.addItem(makeItem("5 秒后锁定当前前景应用", action: #selector(startLockCountdown)))
        resetTargetItem = makeItem("恢复自动识别 Antigravity", action: #selector(resetTarget))
        menu.addItem(resetTargetItem)
        menu.addItem(NSMenuItem.separator())

        menu.addItem(makeItem("退出", action: #selector(exitApp)))
    }

    private func makeItem(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func onStatusBarClick(_ sender: Any?) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            if let button = statusItem.button {
                menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
            }
        } else {
            let current = config.resolveSeason()
            let next: String
            switch current {
            case "winter": next = "spring"
            case "spring": next = "summer"
            case "summer": next = "autumn"
            default: next = "winter"
            }
            config.Season = next
            saveAndApply()
        }
    }

    @objc private func selectWinter() { config.Season = "winter"; saveAndApply() }
    @objc private func selectSpring() { config.Season = "spring"; saveAndApply() }
    @objc private func selectSummer() { config.Season = "summer"; saveAndApply() }
    @objc private func selectAutumn() { config.Season = "autumn"; saveAndApply() }
    @objc private func selectAutoSeason() { config.Season = "auto"; saveAndApply() }

    @objc private func selectDensityLow() { config.Density = "low"; saveAndApply() }
    @objc private func selectDensityMed() { config.Density = "medium"; saveAndApply() }
    @objc private func selectDensityHigh() { config.Density = "high"; saveAndApply() }

    @objc private func selectOpacityLow() { config.Opacity = "low"; saveAndApply() }
    @objc private func selectOpacityMed() { config.Opacity = "medium"; saveAndApply() }
    @objc private func selectOpacityHigh() { config.Opacity = "high"; saveAndApply() }

    @objc private func selectCovChat() { config.CoverageMode = "chat"; saveAndApply() }
    @objc private func selectCovFull() { config.CoverageMode = "full"; saveAndApply() }
    @objc private func selectCovDesktop() { config.CoverageMode = "desktop"; saveAndApply() }

    @objc private func toggleFrost() { config.BottomFrost.toggle(); saveAndApply() }
    @objc private func togglePause() { config.Paused.toggle(); saveAndApply() }
    @objc private func toggleAutoExit() { config.AutoExitWithAgy.toggle(); saveAndApply() }

    @objc private func startLockCountdown() {
        lockTimer?.invalidate()
        lockCountdown = 5
        statusMenuItem.title = "请在 5 秒内切换到目标应用..."
        let t = Timer(timeInterval: 1.0, repeats: true) { [weak self] t in
            guard let self = self else { t.invalidate(); return }
            self.lockCountdown -= 1
            if self.lockCountdown <= 0 {
                t.invalidate()
                self.lockTimer = nil
                let front = WindowTracker.frontmostAppName(excluding: self.selfPid)
                if !front.isEmpty {
                    self.config.CustomProcessName = front
                    self.statusMenuItem.title = "状态: 已锁定应用: " + front
                    self.saveAndApply()
                } else {
                    self.statusMenuItem.title = "状态: 未检测到可锁定的前台应用"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
                        guard let self = self, self.lockTimer == nil else { return }
                        self.statusMenuItem.title = "状态: " + self.latestStatus
                    }
                }
            }
        }
        RunLoop.main.add(t, forMode: .common)
        lockTimer = t
    }

    @objc private func resetTarget() {
        config.CustomProcessName = ""
        saveAndApply()
    }

    @objc private func exitApp() {
        lockTimer?.invalidate()
        lockTimer = nil
        overlay.shutdownCleanly()
        NSStatusBar.system.removeStatusItem(statusItem)
        NSApp.terminate(nil)
    }

    private func saveAndApply() {
        config.save(to: configUrl)
        overlay.applyConfig(config)
        refreshVisuals()
    }

    private func refreshVisuals() {
        winterItem.state = config.Season == "winter" ? .on : .off
        springItem.state = config.Season == "spring" ? .on : .off
        summerItem.state = config.Season == "summer" ? .on : .off
        autumnItem.state = config.Season == "autumn" ? .on : .off
        autoSeasonItem.state = config.Season == "auto" ? .on : .off

        densityLowItem.state = config.Density == "low" ? .on : .off
        densityMedItem.state = config.Density == "medium" ? .on : .off
        densityHighItem.state = config.Density == "high" ? .on : .off

        opacityLowItem.state = config.Opacity == "low" ? .on : .off
        opacityMedItem.state = config.Opacity == "medium" ? .on : .off
        opacityHighItem.state = config.Opacity == "high" ? .on : .off

        covChatItem.state = config.CoverageMode == "chat" ? .on : .off
        covFullItem.state = config.CoverageMode == "full" ? .on : .off
        covDesktopItem.state = config.CoverageMode == "desktop" ? .on : .off

        frostItem.state = config.BottomFrost ? .on : .off
        pauseItem.title = config.Paused ? "恢复特效" : "暂停特效"
        autoExitItem.state = config.AutoExitWithAgy ? .on : .off
        resetTargetItem.isEnabled = !config.CustomProcessName.isEmpty

        statusItem.button?.image = makeSeasonalIcon(season: config.resolveSeason(), paused: config.Paused)
        updateTooltip()
    }

    private func updateTooltip() {
        let label: String
        switch config.resolveSeason() {
        case "spring": label = "春日落樱"
        case "summer": label = "夏夜萤火"
        case "autumn": label = "秋日落叶"
        default: label = "冬日飘雪"
        }
        statusItem.button?.toolTip = "AGY 四季特效 · \(label) (\(latestStatus))"
    }

    private func makeSeasonalIcon(season: String, paused: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let img = NSImage(size: size, flipped: false) { rect in
            let bg: NSColor
            let fg: NSColor
            if paused {
                bg = NSColor(calibratedRed: 0.28, green: 0.30, blue: 0.35, alpha: 0.92)
                fg = NSColor(calibratedRed: 0.80, green: 0.82, blue: 0.86, alpha: 0.90)
            } else {
                switch season {
                case "spring":
                    bg = NSColor(calibratedRed: 0.30, green: 0.17, blue: 0.26, alpha: 0.95)
                    fg = NSColor(calibratedRed: 1.00, green: 0.78, blue: 0.87, alpha: 1.0)
                case "summer":
                    bg = NSColor(calibratedRed: 0.13, green: 0.21, blue: 0.19, alpha: 0.95)
                    fg = NSColor(calibratedRed: 0.86, green: 1.00, blue: 0.51, alpha: 1.0)
                case "autumn":
                    bg = NSColor(calibratedRed: 0.29, green: 0.16, blue: 0.13, alpha: 0.95)
                    fg = NSColor(calibratedRed: 0.96, green: 0.64, blue: 0.30, alpha: 1.0)
                default:
                    bg = NSColor(calibratedRed: 0.14, green: 0.21, blue: 0.35, alpha: 0.95)
                    fg = NSColor(calibratedRed: 0.89, green: 0.96, blue: 1.00, alpha: 1.0)
                }
            }

            let circle = NSBezierPath(ovalIn: rect.insetBy(dx: 1.0, dy: 1.0))
            bg.setFill()
            circle.fill()
            fg.withAlphaComponent(0.55).setStroke()
            circle.lineWidth = 1.0
            circle.stroke()

            fg.setFill()
            NSBezierPath(ovalIn: NSRect(x: 6.5, y: 6.0, width: 4.5, height: 4.5)).fill()
            NSBezierPath(ovalIn: NSRect(x: 4.5, y: 4.0, width: 2.8, height: 2.8)).fill()
            NSBezierPath(ovalIn: NSRect(x: 10.8, y: 10.5, width: 2.5, height: 2.5)).fill()
            return true
        }
        img.isTemplate = false
        return img
    }
}
