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

func collectExtraArgs(args: [String]) -> [String] {
    var extra: [String] = []
    for a in args {
        let lower = a.lowercased()
        if lower.hasPrefix("--launch-agy=") ||
           lower.hasPrefix("--self-test=") ||
           lower.hasPrefix("--render-smoke=") ||
           lower.hasPrefix("-psn_") {
            continue
        }
        extra.append(a)
    }
    return extra
}

func launchAgyApp(requestedPath: String, extraArgs: [String]) {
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
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "AGY 四季特效"
        alert.informativeText = "未找到 Antigravity.app:\n\(target)"
        alert.addButton(withTitle: "确定")
        alert.runModal()
        return
    }

    let proc = Process()
    proc.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    var openArgs = [target]
    if !extraArgs.isEmpty {
        openArgs.append("--args")
        openArgs.append(contentsOf: extraArgs)
    }
    proc.arguments = openArgs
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

let args = Array(CommandLine.arguments.dropFirst())

if let testLog = argValue(args: args, prefix: "--self-test=") {
    exit(Diagnostics.runSelfTest(logPath: testLog))
}

if let smokeDir = argValue(args: args, prefix: "--render-smoke=") {
    exit(Diagnostics.runRenderSmoke(outDir: smokeDir))
}

var launchedWithAgy = false
if let agyPath = argValue(args: args, prefix: "--launch-agy=") {
    launchedWithAgy = true
    launchAgyApp(requestedPath: agyPath, extraArgs: collectExtraArgs(args: args))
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
