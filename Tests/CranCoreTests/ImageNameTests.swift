import Foundation
import Testing

@testable import CranCore

struct ImageNameTests {
    private let utc = TimeZone(identifier: "UTC")!

    @Test("kebab lower case, zero-padded")
    func base() {
        // 2026-03-04 05:06:07 UTC
        let date = Date(timeIntervalSince1970: 1_772_600_767)
        #expect(ImageName.base(at: date, in: utc) == "cran-2026-03-04-05-06-07")
    }

    @Test("a second Capture in the same second does not overwrite the first")
    func unique() {
        let base = "cran-2026-03-04-05-06-07"
        #expect(ImageName.unique(base, taken: []) == "\(base).png")
        #expect(ImageName.unique(base, taken: ["\(base).png"]) == "\(base)-2.png")
        #expect(ImageName.unique(base, taken: ["\(base).png", "\(base)-2.png"]) == "\(base)-3.png")
    }
}
