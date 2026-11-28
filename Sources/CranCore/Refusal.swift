import Foundation

/// Cran declining to make a **Capture**, naming why. Never leaves an uncompressed screenshot
/// behind.
public struct Refusal: Error, Equatable {
    /// One sentence: it is shown as a single menu item, so it has to stand alone.
    public let reason: String

    /// A tool's stderr, verbatim. Printed by the commands, never shown in the menu.
    public let detail: String?

    public init(_ reason: String, detail: String? = nil) {
        self.reason = reason
        self.detail = detail
    }
}
