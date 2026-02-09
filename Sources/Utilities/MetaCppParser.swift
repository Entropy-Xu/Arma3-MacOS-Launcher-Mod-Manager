import Foundation

// MARK: - Meta.cpp Parser

/// Parses Arma 3 mod meta.cpp files to extract mod metadata.
struct MetaCppParser {

    /// Parse a mod directory: validate meta.cpp existence, extract name
    static func parseMod(at directoryURL: URL, isCustom: Bool) -> Mod? {
        let dirName = directoryURL.lastPathComponent
        let metaFile = directoryURL.appendingPathComponent("meta.cpp")

        // meta.cpp must exist
        guard FileManager.default.fileExists(atPath: metaFile.path) else {
            return nil
        }

        guard let data = FileManager.default.contents(atPath: metaFile.path),
              let content = String(data: data, encoding: .utf8) else {
            return nil
        }

        // Extract name using regex: name = "Mod Name"
        let name = extractName(from: content) ?? titleize(dirName)

        return Mod(
            identifier: dirName,
            name: name,
            isEnabled: false,
            isCDLC: false,
            isCustom: isCustom
        )
    }

    /// Extract the mod name from meta.cpp content
    private static func extractName(from content: String) -> String? {
        let pattern = #"name\s*=\s*"([^"]+)""#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: content, range: NSRange(content.startIndex..., in: content)),
              match.numberOfRanges >= 2,
              let nameRange = Range(match.range(at: 1), in: content) else {
            return nil
        }

        let extracted = String(content[nameRange])
        return titleize(extracted)
    }

    /// Capitalize the first letter of a string
    private static func titleize(_ s: String) -> String {
        guard let first = s.first else { return s }
        return first.uppercased() + s.dropFirst()
    }
}
