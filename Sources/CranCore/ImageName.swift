import Foundation

/// An **Image**'s file name, which is what an input shows once it is **Handed Over**: kebab lower
/// case, `cran-2026-11-28-11-46-12.png`, so it survives any URL or upload form untouched.
public enum ImageName {
    public static func base(at date: Date, in timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let parts = [c.month, c.day, c.hour, c.minute, c.second].map(pad)
        return (["cran", "\(c.year ?? 0)"] + parts).joined(separator: "-")
    }

    /// Two **Captures** in the same second get `-2`, `-3`… rather than overwriting each other.
    public static func unique(_ base: String, taken: Set<String>) -> String {
        var name = "\(base).png"
        var counter = 2
        while taken.contains(name) {
            name = "\(base)-\(counter).png"
            counter += 1
        }
        return name
    }

    private static func pad(_ value: Int?) -> String {
        let value = value ?? 0
        return value < 10 ? "0\(value)" : "\(value)"
    }
}
