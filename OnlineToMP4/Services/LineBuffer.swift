import Foundation

/// Splits raw bytes into lines. Works on bytes so a multi-byte character that
/// straddles two reads is still decoded correctly.
struct LineBuffer: Sendable {
    private var bytes = Data()

    mutating func append(_ data: Data) -> [String] {
        bytes.append(data)
        let newline = UInt8(ascii: "\n"), carriageReturn = UInt8(ascii: "\r")
        var chunks = bytes.split(omittingEmptySubsequences: false) { $0 == newline || $0 == carriageReturn }
        // The last chunk has no line ending yet, so keep it for the next read.
        bytes = chunks.popLast().map { Data($0) } ?? Data()
        return chunks.filter { !$0.isEmpty }.map { String(decoding: $0, as: UTF8.self) }
    }

    /// Returns the final line if the output didn't end with a newline.
    mutating func flush() -> String? {
        defer { bytes = Data() }
        return bytes.isEmpty ? nil : String(decoding: bytes, as: UTF8.self)
    }
}
