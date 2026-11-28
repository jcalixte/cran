/// The **Thumbnails** on screen: newest at the bottom, at most three, a fourth pushing the oldest
/// out.
public struct ThumbnailStack<ID: Hashable> {
    public let capacity: Int
    public private(set) var newestFirst: [ID] = []

    public init(capacity: Int = 3) {
        self.capacity = capacity
    }

    /// Returns the ones pushed out, oldest last, for the caller to take off screen.
    public mutating func push(_ id: ID) -> [ID] {
        newestFirst.removeAll { $0 == id }
        newestFirst.insert(id, at: 0)
        let evicted = Array(newestFirst.dropFirst(capacity))
        newestFirst = Array(newestFirst.prefix(capacity))
        return evicted
    }

    public mutating func remove(_ id: ID) {
        newestFirst.removeAll { $0 == id }
    }
}
