import Foundation

/// Which running process answers for an app query. Several processes can share one bundle id or
/// name: 剪映 (com.lemon.lvpro) runs its main app beside a tray helper and nested service apps
/// with the same id, and a Mac can run extra copies of a browser (a test build, a debug-port copy
/// a tool started) beside the one the user installed. The order NSWorkspace lists them in is
/// arbitrary. The user means the one with a Dock icon at the location LaunchServices opens for that
/// bundle id, so candidates rank by: regular activation policy, then that registered copy, then an
/// accessible window, then a window reported by Core Graphics, then visibility and list order.
public struct InstanceCandidate: Equatable {
    public let pid: Int32
    public let regular: Bool
    public let hasWindow: Bool
    /// Accessibility returned a main or focused window ID for this process.
    public let hasAXWindow: Bool
    public let hidden: Bool
    /// The process runs the copy LaunchServices resolves for its bundle id.
    public let registered: Bool

    public init(pid: Int32, regular: Bool, hasWindow: Bool, hidden: Bool = false,
                registered: Bool = false, hasAXWindow: Bool = false) {
        self.pid = pid
        self.regular = regular
        self.hasWindow = hasWindow
        self.hasAXWindow = hasAXWindow
        self.hidden = hidden
        self.registered = registered
    }
}

public enum InstancePick {
    /// Index of the best candidate, or nil for an empty list.
    public static func best(_ candidates: [InstanceCandidate]) -> Int? {
        var bestIndex: Int?
        var bestScore = -1
        for (i, c) in candidates.enumerated() {
            // Headless Chrome can own a Core Graphics surface alongside the user's browser.
            let windowScore = c.hasWindow ? (c.hasAXWindow ? 4 : 2) : 0
            let score = (c.regular ? 16 : 0) + (c.registered ? 8 : 0) + windowScore + (c.hidden ? 0 : 1)
            if score > bestScore {
                bestScore = score
                bestIndex = i
            }
        }
        return bestIndex
    }

    /// Whether two bundle locations are the same app copy (trailing slash and symlinks ignored).
    public static func sameBundle(_ a: URL?, _ b: URL?) -> Bool {
        guard let a, let b else { return false }
        return a.standardizedFileURL.resolvingSymlinksInPath().path == b.standardizedFileURL.resolvingSymlinksInPath().path
    }
}
