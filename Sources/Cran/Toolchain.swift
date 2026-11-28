import CranCore
import Foundation

/// `pngquant` and `oxipng`, borrowed from the machine. Resolved before every **Capture**, so
/// installing one fixes Cran without a relaunch.
struct Toolchain {
    let pngquant: URL
    let oxipng: URL

    /// Homebrew's prefixes first: an app started at login gets launchd's PATH, which has neither.
    private static var directories: [String] {
        let path = ProcessInfo.processInfo.environment["PATH"] ?? ""
        return ["/opt/homebrew/bin", "/usr/local/bin"] + path.split(separator: ":").map(String.init)
    }

    static func resolve() throws(Refusal) -> Toolchain {
        let found = Compression.tools.map { find($0) }
        guard let pngquant = found[0], let oxipng = found[1] else {
            let missing = zip(Compression.tools, found).filter { $0.1 == nil }.map(\.0)
            let names = missing.joined(separator: " ")
            throw Refusal("Cran needs \(missing.joined(separator: " and ")): brew install \(names)")
        }
        return Toolchain(pngquant: pngquant, oxipng: oxipng)
    }

    private static func find(_ name: String) -> URL? {
        directories
            .map { URL(filePath: $0).appending(path: name) }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }
}
