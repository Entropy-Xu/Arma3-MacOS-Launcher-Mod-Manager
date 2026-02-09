import Foundation

// MARK: - Symlink Manager

/// Manages symbolic links in the Arma 3 game directory.
/// Workshop and custom mods are symlinked into the game folder before launch.
struct SymlinkManager {

    /// Remove all existing symlinks from the game directory
    static func removeSymlinks(in directory: URL) {
        let fm = FileManager.default
        guard let contents = try? fm.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isSymbolicLinkKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        for item in contents {
            // Check if it's a symlink
            guard let resourceValues = try? item.resourceValues(forKeys: [.isSymbolicLinkKey]),
                  resourceValues.isSymbolicLink == true else { continue }
            try? fm.removeItem(at: item)
        }
    }

    /// Create symbolic links in the game directory pointing to mod directories
    static func createSymlinks(in gameDirectory: URL, for modPaths: [URL]) {
        let fm = FileManager.default

        for modPath in modPaths {
            let linkURL = gameDirectory.appendingPathComponent(modPath.lastPathComponent)

            // Skip if already exists
            if fm.fileExists(atPath: linkURL.path) {
                continue
            }

            do {
                try fm.createSymbolicLink(at: linkURL, withDestinationURL: modPath)
            } catch {
                print("Failed to create symlink for \(modPath.lastPathComponent): \(error)")
            }
        }
    }

    /// Get the size of a directory in bytes
    static func directorySize(at url: URL) -> Int64 {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(at: url,
                                              includingPropertiesForKeys: [.fileSizeKey],
                                              options: [.skipsHiddenFiles]) else {
            return 0
        }

        var totalSize: Int64 = 0
        for case let fileURL as URL in enumerator {
            if let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
               let fileSize = resourceValues.fileSize {
                totalSize += Int64(fileSize)
            }
        }
        return totalSize
    }

    /// Format bytes into human-readable string
    static func formatSize(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useAll]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}
