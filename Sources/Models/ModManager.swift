import Foundation
import SwiftUI

// MARK: - ModManager (Core Business Logic)

/// Central manager for all mod operations.
/// Uses @Observable (macOS 14+ Observation framework) for SwiftUI integration.
@Observable
@MainActor
final class ModManager {

    // MARK: - Published State

    var mods: [Mod] = []
    var searchText: String = ""
    var activeFilter: ModFilter = .all
    var sortOption: ModSortOption = .name
    var selectedModId: String?
    var config: Config
    var isLoading: Bool = false
    var errorMessage: String?
    var showSetupWizard: Bool = false

    // MARK: - Computed Properties

    var filteredMods: [Mod] {
        var result = mods

        // Apply filter
        result = result.filter { activeFilter.matches($0) }

        // Apply search
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter {
                $0.name.lowercased().contains(query) ||
                $0.identifier.lowercased().contains(query)
            }
        }

        // Apply sort
        switch sortOption {
        case .name:
            result.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .source:
            result.sort {
                if $0.source.rawValue == $1.source.rawValue {
                    return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                }
                return $0.source.rawValue < $1.source.rawValue
            }
        case .status:
            result.sort {
                if $0.isEnabled == $1.isEnabled {
                    return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                }
                return $0.isEnabled && !$1.isEnabled
            }
        }

        return result
    }

    var enabledMods: [Mod] {
        mods.filter { $0.isEnabled }
    }

    var enabledModCount: Int {
        enabledMods.count
    }

    var selectedMod: Mod? {
        guard let id = selectedModId else { return nil }
        return mods.first { $0.identifier == id }
    }

    var presets: [Preset] {
        get { config.presets ?? [] }
        set { config.presets = newValue }
    }

    // MARK: - Initialization

    init() {
        if let savedConfig = Config.load() {
            self.config = savedConfig
        } else {
            self.config = Config.defaultConfig()
            self.showSetupWizard = true
        }

        if config.isValid {
            discoverMods()
        }
    }

    // MARK: - Mod Discovery

    func discoverMods() {
        isLoading = true
        errorMessage = nil

        var discovered: [Mod] = []

        // 1. Workshop mods
        let workshopURL = URL(fileURLWithPath: config.workshopPath)
        if let dirs = Self.listSubdirectories(at: workshopURL) {
            for dir in dirs {
                if let mod = MetaCppParser.parseMod(at: dir, isCustom: false) {
                    discovered.append(mod)
                }
            }
        }

        // 2. Custom mods
        if let customPath = config.customModsPath, !customPath.isEmpty {
            let customURL = URL(fileURLWithPath: customPath)
            if let dirs = Self.listSubdirectories(at: customURL) {
                for dir in dirs {
                    if let mod = MetaCppParser.parseMod(at: dir, isCustom: true) {
                        discovered.append(mod)
                    }
                }
            }
        }

        // 3. Creator DLCs
        let gameURL = URL(fileURLWithPath: config.gamePath)
        if let dirs = Self.listSubdirectories(at: gameURL) {
            for dir in dirs {
                let dirName = dir.lastPathComponent
                if let cdlcName = CDLCRegistry.cdlcs[dirName] {
                    discovered.append(Mod(
                        identifier: dirName,
                        name: cdlcName,
                        isEnabled: false,
                        isCDLC: true,
                        isCustom: false
                    ))
                }
            }
        }

        // Restore enabled state from config
        let enabledIds = Set(config.enabledMods)
        for i in discovered.indices {
            if enabledIds.contains(discovered[i].identifier) {
                discovered[i].isEnabled = true
            }
        }

        // Sort by name
        discovered.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        self.mods = discovered
        isLoading = false
    }

    // MARK: - Mod Operations

    func toggleMod(_ mod: Mod) {
        guard let index = mods.firstIndex(where: { $0.identifier == mod.identifier }) else { return }
        mods[index].isEnabled.toggle()
        syncEnabledModsToConfig()
    }

    func enableAll() {
        for i in mods.indices {
            mods[i].isEnabled = true
        }
        syncEnabledModsToConfig()
    }

    func disableAll() {
        for i in mods.indices {
            mods[i].isEnabled = false
        }
        syncEnabledModsToConfig()
    }

    func setModEnabled(_ mod: Mod, enabled: Bool) {
        guard let index = mods.firstIndex(where: { $0.identifier == mod.identifier }) else { return }
        mods[index].isEnabled = enabled
        syncEnabledModsToConfig()
    }

    func refreshMods() {
        discoverMods()
    }

    // MARK: - Config Operations

    func saveConfig() {
        syncEnabledModsToConfig()
        do {
            try config.save()
        } catch {
            errorMessage = String(localized: "Failed to save config: \(error.localizedDescription)")
        }
    }

    func updatePaths(gamePath: String, workshopPath: String, customModsPath: String?) {
        config.gamePath = gamePath
        config.workshopPath = workshopPath
        config.customModsPath = customModsPath
        saveConfig()
        discoverMods()
    }

    // MARK: - Preset Operations

    func createPreset(name: String) {
        let preset = Preset(
            name: name,
            enabledModIds: enabledMods.map(\.identifier),
            launchArgs: config.defaultArgs
        )
        if config.presets == nil {
            config.presets = []
        }
        config.presets?.append(preset)
        saveConfig()
    }

    func loadPreset(_ preset: Preset) {
        let enabledIds = Set(preset.enabledModIds)
        for i in mods.indices {
            mods[i].isEnabled = enabledIds.contains(mods[i].identifier)
        }
        config.defaultArgs = preset.launchArgs
        syncEnabledModsToConfig()
    }

    func deletePreset(_ preset: Preset) {
        config.presets?.removeAll { $0.id == preset.id }
        saveConfig()
    }

    func updatePreset(_ preset: Preset) {
        guard let index = config.presets?.firstIndex(where: { $0.id == preset.id }) else { return }
        config.presets?[index] = preset
        saveConfig()
    }

    // MARK: - Game Launch

    func launchGame() throws {
        let gamePath = URL(fileURLWithPath: config.gamePath)
        let workshopPath = URL(fileURLWithPath: config.workshopPath)
        let customModsPath = config.customModsPath.map { URL(fileURLWithPath: $0) }

        // Determine which executable to use
        let execName: String
        let appName: String
        if config.useNativeVersion {
            execName = "ArmA3 AS Native"
            appName = "ArmA3 AS Native.app"
        } else {
            execName = config.executableName
            appName = "\(execName).app"
        }

        let execPath = gamePath
            .appendingPathComponent(appName)
            .appendingPathComponent("Contents/MacOS/\(execName)")

        guard FileManager.default.fileExists(atPath: execPath.path) else {
            throw LaunchError.executableNotFound(execPath.path)
        }

        // Clean up old symlinks
        SymlinkManager.removeSymlinks(in: gamePath)

        let enabled = enabledMods

        if !enabled.isEmpty {
            // Create symlinks for non-CDLC mods
            let modPaths: [URL] = enabled.compactMap { mod in
                if mod.isCDLC { return nil }
                if mod.isCustom {
                    return customModsPath?.appendingPathComponent(mod.identifier)
                }
                return workshopPath.appendingPathComponent(mod.identifier)
            }

            SymlinkManager.createSymlinks(in: gamePath, for: modPaths)

            // Save enabled state
            saveConfig()
        }

        // Build and launch process
        let process = Process()
        process.executableURL = execPath
        process.currentDirectoryURL = gamePath

        var arguments: [String] = []

        let defaultArgs = config.defaultArgs
        if !defaultArgs.isEmpty {
            arguments.append(defaultArgs)
        }

        if !enabled.isEmpty {
            let modList = enabled.map(\.identifier).joined(separator: ";")
            arguments.append("-mod=\(modList)")
        }

        process.arguments = arguments

        // macOS-specific environment for Steam overlay
        var env = ProcessInfo.processInfo.environment
        if let overlayPath = SteamPathDetector.findSteamOverlay()?.path {
            env["DYLD_INSERT_LIBRARIES"] = overlayPath
            env["DYLD_FORCE_FLAT_NAMESPACE"] = "1"
        }
        env["SteamAppId"] = "107410"
        process.environment = env

        try process.run()
    }

    // MARK: - Private Helpers

    private func syncEnabledModsToConfig() {
        config.enabledMods = mods.filter(\.isEnabled).map(\.identifier)
    }

    private static func listSubdirectories(at url: URL) -> [URL]? {
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        return contents.filter { url in
            var isDir: ObjCBool = false
            return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue
        }
    }
}

// MARK: - Launch Error

enum LaunchError: LocalizedError {
    case executableNotFound(String)

    var errorDescription: String? {
        switch self {
        case .executableNotFound(let path):
            return String(localized: "Game executable not found at: \(path)")
        }
    }
}
