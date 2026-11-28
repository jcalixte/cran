import CranCore
import Foundation

/// Runs the **Compression**. The input is never modified; the caller deletes it.
struct Compressor {
    let toolchain: Toolchain

    func compress(_ input: URL, to output: URL) throws(Refusal) -> Compression.Outcome {
        let before = Self.size(of: input)
        try? FileManager.default.removeItem(at: output)

        let palette = try Shell.run(
            toolchain.pngquant,
            Compression.paletteArguments(input: input.path, output: output.path))

        switch Compression.palette(exitCode: palette.status) {
        case .reduced:
            return Compression.Outcome(kind: .palette, before: before, after: Self.size(of: output))
        case .declined:
            break
        case .failed(let status):
            throw Refusal("pngquant failed (exit \(status)).", detail: palette.stderr)
        }

        do {
            try FileManager.default.copyItem(at: input, to: output)
        } catch {
            throw Refusal("Cran could not write the Image.", detail: error.localizedDescription)
        }
        let lossless = try Shell.run(
            toolchain.oxipng, Compression.losslessArguments(file: output.path))
        guard lossless.status == 0 else {
            try? FileManager.default.removeItem(at: output)
            throw Refusal("oxipng failed (exit \(lossless.status)).", detail: lossless.stderr)
        }

        return Compression.Outcome(kind: .lossless, before: before, after: Self.size(of: output))
    }

    static func size(of file: URL) -> Int {
        (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
    }
}
