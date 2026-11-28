import Foundation

/// The **Compression** rule: reduce to a palette with `pngquant`; when the palette would cost
/// visible quality, recompress the capture losslessly with `oxipng` instead. Never both: after a
/// palette, `oxipng` saves 3 % for 70 % more time.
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

    /// Level 1. Level 2 takes twice as long for a few percent; `Cran compress` prints the time.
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
