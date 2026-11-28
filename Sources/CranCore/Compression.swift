import Foundation

/// The **Compression** rule: reduce to a palette with `pngquant`, fall back to the untouched
/// capture when the palette would cost visible quality, then a lossless `oxipng` pass either way.
public enum Compression {
    /// pngquant's quality scale, 0–100. Below the floor it declines rather than degrade; that
    /// decline is what "visibly degraded" means here, and the place to tune it.
    public static let qualityFloor = 65
    public static let qualityTarget = 90

    public static let tools = ["pngquant", "oxipng"]

    public static func paletteArguments(input: String, output: String) -> [String] {
        [
            "--quality=\(qualityFloor)-\(qualityTarget)",
            "--speed", "3",
            "--skip-if-larger",
            "--strip",
            "--force",
            "--output", output,
            "--", input,
        ]
    }

    /// Level 1: on the 3200×2000 fixture, level 2 saves 3 % more of the palette's output for twice
    /// the wait (≈ 900 ms against 430 ms on an 8-core Linux box), which the 500 ms budget cannot
    /// afford. `Cran compress` prints the time, to re-measure on a Mac.
    public static func losslessArguments(file: String) -> [String] {
        ["-o", "1", "--strip", "safe", "--quiet", file]
    }

    public enum Palette: Equatable {
        case reduced
        /// 98: the result was larger than the input. 99: the quality floor could not be met.
        case declined
        case failed(Int32)
    }

    public static func palette(exitCode: Int32) -> Palette {
        switch exitCode {
        case 0: .reduced
        case 98, 99: .declined
        default: .failed(exitCode)
        }
    }

    public enum Kind: Equatable {
        case palette
        case lossless
    }

    public struct Outcome: Equatable {
        public let kind: Kind
        public let before: Int
        public let after: Int

        public init(kind: Kind, before: Int, after: Int) {
            self.kind = kind
            self.before = before
            self.after = after
        }

        public var line: String {
            Saving.line(before: before, after: after)
                + (kind == .lossless ? " (lossless)" : "")
        }
    }
}
