import Foundation

/// An **Image** lives 24 hours. Swept at launch and at every **Capture**, so nothing runs in
/// between.
public enum Expiry {
    public static let lifetime: TimeInterval = 24 * 60 * 60

    public static func expired<ID>(_ images: [(id: ID, created: Date)], now: Date) -> [ID] {
        images.filter { now.timeIntervalSince($0.created) >= lifetime }.map(\.id)
    }
}
