import Foundation

/// What a **Thumbnail** says about its **Compression**: `2.4 MB → 380 KB`. Decimal units, as Finder
/// counts them, so the numbers match what Get Info shows.
public enum Saving {
    public static func size(_ bytes: Int) -> String {
        if bytes < 1_000 { return "\(bytes) B" }
        let kilobytes = Int((Double(bytes) / 1_000).rounded())
        if kilobytes < 1_000 { return "\(kilobytes) KB" }
        let tenths = Int((Double(bytes) / 100_000).rounded())
        return "\(tenths / 10).\(tenths % 10) MB"
    }

    public static func line(before: Int, after: Int) -> String {
        "\(size(before)) → \(size(after))"
    }

    /// Whole percent saved, never negative: Compression never hands back something heavier.
    public static func percent(before: Int, after: Int) -> Int {
        guard before > 0, after < before else { return 0 }
        return Int((Double(before - after) / Double(before) * 100).rounded())
    }
}
