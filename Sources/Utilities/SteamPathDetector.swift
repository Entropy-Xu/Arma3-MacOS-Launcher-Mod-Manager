import Foundation

// MARK: - Steam Path Detector

/// Detects Steam installation paths on macOS, including external drives.
/// Parses Steam's `libraryfolders.vdf` to discover all Steam Library locations.
struct SteamPathDetector {

    /// Arma 3 Steam App ID
    private static let arma3AppId = "107410"

    /// A discovered Steam Library folder with its path and installed app IDs.
    struct SteamLibrary: Identifiable, Hashable {
        let id = UUID()
        let path: String
        let label: String      // Volume or folder display name
        let appIds: Set<String> // Installed app IDs in this library

        var hasArma3: Bool { appIds.contains(arma3AppId) }

        var gamePath: String { "\(path)/steamapps/common/Arma 3" }
        var workshopPath: String { "\(path)/steamapps/workshop/content/\(arma3AppId)" }
    }

    /// Discover all Steam Library folders by parsing `libraryfolders.vdf`.
    /// Checks the default location plus any additional libraries on external drives.
    static func discoverLibraries() -> [SteamLibrary] {
        var libraries: [SteamLibrary] = []
        let fm = FileManager.default

        // 1. Find the primary Steam directory
        let primarySteamPaths = possiblePrimarySteamPaths()
        var primarySteamDir: String?

        for candidate in primarySteamPaths {
            if fm.fileExists(atPath: candidate) {
                primarySteamDir = candidate
                break
            }
        }

        // 2. Parse libraryfolders.vdf for all library locations
        if let steamDir = primarySteamDir {
            let vdfPath = "\(steamDir)/steamapps/libraryfolders.vdf"
            if let vdfContent = try? String(contentsOfFile: vdfPath, encoding: .utf8) {
                let parsed = parseLibraryFolders(vdf: vdfContent)
                libraries.append(contentsOf: parsed)
            }

            // If VDF parsing found nothing, at least add the primary location
            if libraries.isEmpty {
                libraries.append(SteamLibrary(
                    path: steamDir,
                    label: volumeLabel(for: steamDir),
                    appIds: installedAppIds(at: steamDir)
                ))
            }
        }

        // 3. Also scan mounted volumes for Steam libraries (catch drives not in VDF)
        let volumeLibraries = scanMountedVolumes()
        for vol in volumeLibraries {
            if !libraries.contains(where: { normalizePath($0.path) == normalizePath(vol.path) }) {
                libraries.append(vol)
            }
        }

        return libraries
    }

    /// Auto-detect the best Workshop and Game paths for Arma 3.
    /// Prefers a library that actually contains Arma 3; falls back to primary Steam.
    static func detectPaths() -> (workshopPath: String, gamePath: String) {
        let libraries = discoverLibraries()

        // Prefer a library that has Arma 3 installed
        if let armaLib = libraries.first(where: { $0.hasArma3 }) {
            return (armaLib.workshopPath, armaLib.gamePath)
        }

        // Fallback: first available library
        if let first = libraries.first {
            return (first.workshopPath, first.gamePath)
        }

        // Final fallback: default macOS path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let base = "\(home)/Library/Application Support/Steam"
        return (
            "\(base)/steamapps/workshop/content/\(arma3AppId)",
            "\(base)/steamapps/common/Arma 3"
        )
    }

    /// Find Arma 3 installation across all known libraries.
    /// Returns the specific library where Arma 3 is installed, if any.
    static func findArma3Library() -> SteamLibrary? {
        discoverLibraries().first(where: { $0.hasArma3 })
    }

    // MARK: - VDF Parsing

    /// Parse Steam's `libraryfolders.vdf` to extract library paths and installed apps.
    /// The VDF format is a Valve key-value format (not JSON).
    private static func parseLibraryFolders(vdf content: String) -> [SteamLibrary] {
        var libraries: [SteamLibrary] = []
        let lines = content.components(separatedBy: .newlines)

        var currentPath: String?
        var currentApps: Set<String> = []
        var insideAppsBlock = false
        var braceDepth = 0

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Track brace depth for nested blocks
            if trimmed == "{" {
                braceDepth += 1
                continue
            }
            if trimmed == "}" {
                braceDepth -= 1

                if insideAppsBlock {
                    insideAppsBlock = false
                    continue
                }

                // End of a library entry — save it
                if let path = currentPath, braceDepth <= 1 {
                    libraries.append(SteamLibrary(
                        path: path,
                        label: volumeLabel(for: path),
                        appIds: currentApps
                    ))
                    currentPath = nil
                    currentApps = []
                }
                continue
            }

            // Parse key-value pairs: "key"  "value"
            let kvParts = parseVdfKeyValue(trimmed)
            guard let (key, value) = kvParts else { continue }

            if key == "path" {
                currentPath = value
            } else if key == "apps" {
                insideAppsBlock = true
            } else if insideAppsBlock {
                // Inside "apps" block, keys are app IDs
                currentApps.insert(key)
            }
        }

        return libraries
    }

    /// Parse a VDF key-value line like:  "key"		"value"
    private static func parseVdfKeyValue(_ line: String) -> (key: String, value: String)? {
        // Match "key" followed by "value" with optional whitespace/tabs
        let pattern = #"^"([^"]+)"\s+"([^"]*)"$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
              match.numberOfRanges >= 3 else {
            // Also handle "key" alone (for "apps" etc.)
            let soloPattern = #"^"([^"]+)"$"#
            if let soloRegex = try? NSRegularExpression(pattern: soloPattern),
               let soloMatch = soloRegex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
               soloMatch.numberOfRanges >= 2,
               let keyRange = Range(soloMatch.range(at: 1), in: line) {
                return (String(line[keyRange]), "")
            }
            return nil
        }

        guard let keyRange = Range(match.range(at: 1), in: line),
              let valRange = Range(match.range(at: 2), in: line) else { return nil }

        return (String(line[keyRange]), String(line[valRange]))
    }

    // MARK: - Volume Scanning

    /// Scan all mounted volumes for Steam library folders.
    /// This catches external drives that might not be in libraryfolders.vdf.
    private static func scanMountedVolumes() -> [SteamLibrary] {
        var results: [SteamLibrary] = []
        let fm = FileManager.default

        // Get all mounted volumes
        guard let volumeURLs = fm.mountedVolumeURLs(
            includingResourceValuesForKeys: [.volumeNameKey, .volumeIsRemovableKey],
            options: [.skipHiddenVolumes]
        ) else { return results }

        for volumeURL in volumeURLs {
            let volumePath = volumeURL.path

            // Check common Steam library locations on volumes
            let candidates = [
                "\(volumePath)/SteamLibrary",
                "\(volumePath)/Steam",
                "\(volumePath)/Games/SteamLibrary",
                "\(volumePath)/Library/Application Support/Steam" // macOS default
            ]

            for candidate in candidates {
                let steamappsPath = "\(candidate)/steamapps"
                if fm.fileExists(atPath: steamappsPath) {
                    let appIds = installedAppIds(at: candidate)
                    results.append(SteamLibrary(
                        path: candidate,
                        label: volumeLabel(for: candidate),
                        appIds: appIds
                    ))
                }
            }
        }

        return results
    }

    /// Get the list of installed app IDs by reading appmanifest files.
    private static func installedAppIds(at libraryPath: String) -> Set<String> {
        let steamappsPath = "\(libraryPath)/steamapps"
        let fm = FileManager.default

        guard let files = try? fm.contentsOfDirectory(atPath: steamappsPath) else {
            return []
        }

        var appIds: Set<String> = []
        for file in files {
            // appmanifest_107410.acf -> 107410
            if file.hasPrefix("appmanifest_") && file.hasSuffix(".acf") {
                let appId = file
                    .replacingOccurrences(of: "appmanifest_", with: "")
                    .replacingOccurrences(of: ".acf", with: "")
                appIds.insert(appId)
            }
        }

        return appIds
    }

    // MARK: - Helpers

    /// Possible primary Steam installation paths on macOS.
    private static func possiblePrimarySteamPaths() -> [String] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return [
            "\(home)/Library/Application Support/Steam",
            "/Applications/Steam.app/Contents/MacOS/Steam"
        ]
    }

    /// Get the display-friendly volume label for a path.
    static func volumeLabel(for path: String) -> String {
        let url = URL(fileURLWithPath: path)

        // Try to get volume name
        if let values = try? url.resourceValues(forKeys: [.volumeNameKey]),
           let name = values.volumeName {
            return name
        }

        // Fallback: extract volume from /Volumes/XXX or use "Macintosh HD"
        let components = path.components(separatedBy: "/")
        if components.count >= 3, components[1] == "Volumes" {
            return components[2]
        }

        return "Internal Storage"
    }

    /// Normalize a path for comparison (resolve symlinks, remove trailing slash).
    private static func normalizePath(_ path: String) -> String {
        let url = URL(fileURLWithPath: path).standardized
        return url.path
    }

    // MARK: - Steam Overlay

    /// Find the Steam overlay dylib for DYLD_INSERT_LIBRARIES
    static func findSteamOverlay() -> URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let fm = FileManager.default

        let candidates = [
            "\(home)/Library/Application Support/Steam/Steam.AppBundle/Steam/Contents/MacOS/gameoverlayrenderer.dylib",
            "\(home)/Library/Application Support/Steam/Contents/MacOS/gameoverlayrenderer.dylib",
            "/Applications/Steam.app/Contents/MacOS/gameoverlayrenderer.dylib"
        ]

        for path in candidates {
            if fm.fileExists(atPath: path) {
                return URL(fileURLWithPath: path)
            }
        }

        return nil
    }

    // MARK: - Path Validation

    /// Check if the given path looks like a valid Arma 3 Workshop directory
    static func isValidWorkshopPath(_ path: String) -> Bool {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        return fm.fileExists(atPath: path, isDirectory: &isDir) && isDir.boolValue
    }

    /// Check if the given path looks like a valid Arma 3 game directory
    static func isValidGamePath(_ path: String) -> Bool {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue else { return false }

        // Check for arma3.app or similar executable
        let gameURL = URL(fileURLWithPath: path)
        if let contents = try? fm.contentsOfDirectory(at: gameURL, includingPropertiesForKeys: nil) {
            return contents.contains { $0.pathExtension == "app" }
        }
        return false
    }
}
