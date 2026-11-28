/// Whether macOS still answers ⌘⇧3 and ⌘⇧4 itself, read from `com.apple.symbolichotkeys`. While
/// it does, Cran's **Shortcuts** never fire. Cran only reads this; turning them off is yours.
public enum SystemShortcuts {
    /// `AppleSymbolicHotKeys` entries. 29 and 31 are the ⌃ clipboard variants and do not collide.
    public static let fullscreenID = 28
    public static let areaID = 30

    public struct Held: Equatable {
        public let fullscreen: Bool
        public let area: Bool

        public init(fullscreen: Bool, area: Bool) {
            self.fullscreen = fullscreen
            self.area = area
        }

        public var any: Bool { fullscreen || area }

        public var sentence: String? {
            let chords = [fullscreen ? "⌘⇧3" : nil, area ? "⌘⇧4" : nil].compactMap { $0 }
            guard !chords.isEmpty else { return nil }
            let held = chords.joined(separator: " and ")
            let pronoun = chords.count == 1 ? "it" : "them"
            return "macOS still answers \(held). Turn \(pronoun) off in Keyboard Shortcuts."
        }
    }

    /// An entry that was never written is on: that is macOS's default.
    public static func held(enabled: [Int: Bool]) -> Held {
        Held(
            fullscreen: enabled[fullscreenID] ?? true,
            area: enabled[areaID] ?? true
        )
    }

    /// The `AppleSymbolicHotKeys` dictionary as the preferences hand it over: string keys, each an
    /// entry whose `enabled` is a boolean or a 0/1 number.
    public static func enabled(from plist: [String: Any]) -> [Int: Bool] {
        var result: [Int: Bool] = [:]
        for (key, value) in plist {
            guard let id = Int(key), let entry = value as? [String: Any] else { continue }
            if let flag = entry["enabled"] as? Bool {
                result[id] = flag
            } else if let flag = entry["enabled"] as? Int {
                result[id] = flag != 0
            }
        }
        return result
    }
}
