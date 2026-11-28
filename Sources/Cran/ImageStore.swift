import AppKit
import CranCore

/// Where **Images** live for their 24 hours. In Caches, because nothing here is worth a backup.
struct ImageStore {
    let folder: URL

    static let standard = ImageStore(
        folder: URL.cachesDirectory.appending(
            path: "dev.apoena.cran/Images", directoryHint: .isDirectory)
    )

    func prepare() throws(Refusal) {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            throw Refusal(
                "Cran could not create \(folder.path).", detail: error.localizedDescription)
        }
    }

    /// Where `screencapture` writes, hidden so the folder only ever shows compressed **Images**.
    func scratch() -> URL {
        folder.appending(path: ".capture-\(UUID().uuidString).png")
    }

    func newImage(at date: Date) -> URL {
        let taken = Set(contents().map(\.lastPathComponent))
        return folder.appending(path: ImageName.unique(ImageName.base(at: date), taken: taken))
    }

    /// Deletes every **Image** past its 24 hours, and any scratch file a crash left behind. Only
    /// called while no **Capture** is running, so no scratch file is in use.
    func sweep(now: Date) {
        let files = contents()
        for file in files where file.lastPathComponent.hasPrefix(".capture-") {
            try? FileManager.default.removeItem(at: file)
        }
        let images: [(id: URL, created: Date)] = files.compactMap { file in
            guard file.pathExtension == "png", !file.lastPathComponent.hasPrefix("."),
                let created = try? file.resourceValues(forKeys: [.creationDateKey]).creationDate
            else { return nil }
            return (file, created)
        }
        for file in Expiry.expired(images, now: now) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func contents() -> [URL] {
        (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
    }
}

enum Clipboard {
    /// The picture, not the file: pasting is not a **Hand Over**, and a pasted **Image** must
    /// survive the file's deletion.
    @MainActor
    static func put(_ image: URL) {
        guard let data = try? Data(contentsOf: image) else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setData(data, forType: .png)
    }
}
