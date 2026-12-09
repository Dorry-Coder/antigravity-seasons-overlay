import AppKit
import CoreGraphics
import Foundation

struct TargetWindowInfo {
    let windowNumber: Int
    let pid: pid_t
    let ownerName: String
    let quartzRect: CGRect
}

enum WindowTracker {
    static func isProcessRunning(customName: String) -> Bool {
        let trimmed = customName.trimmingCharacters(in: .whitespacesAndNewlines)
        for app in NSWorkspace.shared.runningApplications {
            if app.isTerminated { continue }
            let locName = app.localizedName ?? ""
            let bundleId = app.bundleIdentifier ?? ""
            if !trimmed.isEmpty {
                if locName.caseInsensitiveCompare(trimmed) == .orderedSame ||
                   bundleId.caseInsensitiveCompare(trimmed) == .orderedSame {
                    return true
                }
            } else {
                if locName.range(of: "antigravity", options: .caseInsensitive) != nil ||
                   bundleId.range(of: "antigravity", options: .caseInsensitive) != nil {
                    return true
                }
            }
        }
        return false
    }

    static func frontmostAppName(excluding selfPid: pid_t) -> String {
        guard let front = NSWorkspace.shared.frontmostApplication,
              front.processIdentifier != selfPid else {
            return ""
        }
        return front.localizedName ?? ""
    }

    static func findTargetWindow(customName: String, selfPid: pid_t) -> TargetWindowInfo? {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }

        let trimmedCustom = customName.trimmingCharacters(in: .whitespacesAndNewlines)
        let frontPid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
        var bundleIdByPid: [pid_t: String] = [:]
        for app in NSWorkspace.shared.runningApplications {
            if let bid = app.bundleIdentifier {
                bundleIdByPid[app.processIdentifier] = bid
            }
        }

        var bestMatch: TargetWindowInfo?
        var bestIsFront = false
        var bestArea: CGFloat = 0

        for entry in list {
            guard let layer = entry[kCGWindowLayer as String] as? Int, layer == 0,
                  let pidInt = entry[kCGWindowOwnerPID as String] as? Int32, pidInt != selfPid,
                  let winNum = entry[kCGWindowNumber as String] as? Int,
                  let ownerName = entry[kCGWindowOwnerName as String] as? String,
                  let boundsDict = entry[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else {
                continue
            }

            if let alpha = entry[kCGWindowAlpha as String] as? Double, alpha <= 0.01 {
                continue
            }
            if rect.width < 220 || rect.height < 160 {
                continue
            }

            let bundleId = bundleIdByPid[pidInt] ?? ""
            let matched: Bool
            if !trimmedCustom.isEmpty {
                matched = ownerName.caseInsensitiveCompare(trimmedCustom) == .orderedSame ||
                          bundleId.caseInsensitiveCompare(trimmedCustom) == .orderedSame
            } else {
                matched = ownerName.range(of: "antigravity", options: .caseInsensitive) != nil ||
                          bundleId.range(of: "antigravity", options: .caseInsensitive) != nil
            }
            if !matched {
                continue
            }

            let isFront = (pidInt == frontPid)
            let area = rect.width * rect.height
            let candidate = TargetWindowInfo(
                windowNumber: winNum,
                pid: pidInt,
                ownerName: ownerName,
                quartzRect: rect
            )

            if bestMatch == nil {
                bestMatch = candidate
                bestIsFront = isFront
                bestArea = area
            } else if isFront && !bestIsFront {
                bestMatch = candidate
                bestIsFront = true
                bestArea = area
            } else if isFront == bestIsFront && area > bestArea {
                bestMatch = candidate
                bestArea = area
            }
        }

        return bestMatch
    }

    static func fastQueryWindow(windowNumber: Int) -> CGRect? {
        guard windowNumber > 0,
              let list = CGWindowListCopyWindowInfo([.optionIncludingWindow], CGWindowID(windowNumber)) as? [[String: Any]],
              let entry = list.first else {
            return nil
        }
        guard (entry[kCGWindowIsOnscreen as String] as? Bool) == true else {
            return nil
        }
        if let alpha = entry[kCGWindowAlpha as String] as? Double, alpha <= 0.01 {
            return nil
        }
        if let boundsDict = entry[kCGWindowBounds as String] as? [String: Any],
           let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
           rect.width >= 220, rect.height >= 160 {
            return rect
        }
        return nil
    }

    static func quartzToAppKit(_ quartzRect: CGRect) -> NSRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let appKitY = primaryHeight - quartzRect.origin.y - quartzRect.size.height
        return NSRect(x: quartzRect.origin.x, y: appKitY, width: quartzRect.size.width, height: quartzRect.size.height)
    }
}
