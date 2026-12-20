import Foundation

enum LinkParser {
    /// Turns user input into an http(s) URL string, or `nil` if it isn't one.
    /// A missing scheme is filled in, so "youtube.com/watch?v=…" works.
    static func normalize(_ input: String) -> String? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !text.contains(where: \.isWhitespace) else { return nil }

        let hasScheme = text.range(of: "^[A-Za-z][A-Za-z0-9+.-]*://", options: .regularExpression) != nil
        let candidate = hasScheme ? text : "https://" + text
        guard let components = URLComponents(string: candidate),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = components.host, host.contains(".") || host == "localhost"
        else { return nil }
        return candidate
    }
}
