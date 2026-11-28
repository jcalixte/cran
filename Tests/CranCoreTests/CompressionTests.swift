import Testing

@testable import CranCore

struct CompressionTests {
    @Test("pngquant writes to the output it is given, and declines rather than grow the file")
    func paletteArguments() {
        let arguments = Compression.paletteArguments(input: "/in.png", output: "/out.png")
        #expect(arguments.contains("--skip-if-larger"))
        #expect(arguments.contains("--quality=65-90"))
        #expect(arguments.suffix(2) == ["--", "/in.png"])
        let output = arguments.firstIndex(of: "--output")
        #expect(output.map { arguments[$0 + 1] } == "/out.png")
    }

    @Test("oxipng is lossless and works on the file in place")
    func losslessArguments() {
        let arguments = Compression.losslessArguments(file: "/image.png")
        #expect(arguments.last == "/image.png")
        #expect(!arguments.contains("--out"))
    }

    @Test("98 and 99 are pngquant declining, which falls back to lossless rather than refusing")
    func declined() {
        #expect(Compression.palette(exitCode: 0) == .reduced)
        #expect(Compression.palette(exitCode: 98) == .declined)
        #expect(Compression.palette(exitCode: 99) == .declined)
        #expect(Compression.palette(exitCode: 1) == .failed(1))
    }

    @Test("a lossless outcome says so beside the saving")
    func outcomeLine() {
        #expect(
            Compression.Outcome(kind: .palette, before: 2_400_000, after: 380_000).line
                == "2.4 MB → 380 KB")
        #expect(
            Compression.Outcome(kind: .lossless, before: 2_400_000, after: 2_000_000).line
                == "2.4 MB → 2.0 MB (lossless)")
    }
}
