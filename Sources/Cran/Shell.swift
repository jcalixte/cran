import CranCore
import Foundation

enum Shell {
    struct Exit {
        let status: Int32
        let stderr: String
    }

    /// Blocks until the process exits. Never on the main thread: `screencapture -i` waits for the
    /// person to finish their selection.
    static func run(_ executable: URL, _ arguments: [String]) throws(Refusal) -> Exit {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        let errors = Pipe()
        process.standardError = errors
        do {
            try process.run()
        } catch {
            throw Refusal(
                "Cran could not start \(executable.lastPathComponent).",
                detail: error.localizedDescription)
        }
        // Read before waiting: a pipe left full blocks the writer, and then the wait never ends.
        let data = errors.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let stderr = String(decoding: data, as: UTF8.self)
        return Exit(status: process.terminationStatus, stderr: stderr)
    }
}
