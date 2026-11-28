import Testing

@testable import CranCore

struct SavingTests {
    @Test(
        "decimal units, as Finder counts them",
        arguments: [
            (0, "0 B"),
            (999, "999 B"),
            (1_000, "1 KB"),
            (380_400, "380 KB"),
            (999_400, "999 KB"),
            (999_600, "1.0 MB"),
            (2_400_000, "2.4 MB"),
            (12_345_678, "12.3 MB"),
        ]
    )
    func size(bytes: Int, expected: String) {
        #expect(Saving.size(bytes) == expected)
    }

    @Test("percent saved, never negative")
    func percent() {
        #expect(Saving.percent(before: 1_000, after: 250) == 75)
        #expect(Saving.percent(before: 1_000, after: 1_200) == 0)
        #expect(Saving.percent(before: 0, after: 0) == 0)
    }
}
