import Foundation

/// A line to stderr. stdout carries the commands' answers and nothing else.
func report(_ line: String) {
    FileHandle.standardError.write(Data((line + "\n").utf8))
}
