import Foundation
import Testing

@testable import CranCore

struct ExpiryTests {
    @Test("an Image goes at 24 hours, not before")
    func expired() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        let images: [(id: String, created: Date)] = [
            ("fresh", now.addingTimeInterval(-60)),
            ("almost", now.addingTimeInterval(-Expiry.lifetime + 1)),
            ("exactly", now.addingTimeInterval(-Expiry.lifetime)),
            ("old", now.addingTimeInterval(-Expiry.lifetime * 3)),
        ]
        #expect(Expiry.expired(images, now: now) == ["exactly", "old"])
    }
}
