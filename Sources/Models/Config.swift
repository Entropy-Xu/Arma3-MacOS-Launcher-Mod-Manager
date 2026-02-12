import Foundation

// MARK: - Config (JSON Persistence)

/// Application configuration persisted to JSON file.
/// Compatible with the original arma3-mod-manager-console-config.json format.
struct Config: Codable {
    var gamePath: String
    var workshopPath: String
    var customModsPath: String?
    var executableName: String
    var enabledMods: [String]
    var defaultArgs: String
    var presets: [Preset]?
    var useNativeVersion: Bool

    enum CodingKeys: String, CodingKey {
        case gamePath = "game_path"
        case workshopPath = "workshop_path"
        case customModsPath = "custom_mods_path"
        case executableName = "executable_name"
        case enabledMods = "enabled_mods"
        case defaultArgs = "default_args"
        case presets
        case useNativeVersion = "use_native_version"
    }

    /// Default configuration with auto-detected Steam paths
    static func defaultConfig() -> Config {
        let (workshopPath, gamePath) = SteamPathDetector.detectPaths()
        return Config(
            gamePath: gamePath,
            workshopPath: workshopPath,
            customModsPath: nil,
            executableName: "arma3",
            enabledMods: [],
            defaultArgs: "-noSplash -skipIntro -world=empty",
            presets: [],
            useNativeVersion: false
        )
    }

    var isValid: Bool {
        FileManager.default.fileExists(atPath: workshopPath) &&
        FileManager.default.fileExists(atPath: gamePath)
    }

    // MARK: - Custom Decoding (backward compatibility)

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        gamePath = try container.decode(String.self, forKey: .gamePath)
        workshopPath = try container.decode(String.self, forKey: .workshopPath)
        customModsPath = try container.decodeIfPresent(String.self, forKey: .customModsPath)
        executableName = try container.decodeIfPresent(String.self, forKey: .executableName) ?? "arma3"
        defaultArgs = try container.decodeIfPresent(String.self, forKey: .defaultArgs) ?? "-noSplash -skipIntro -world=empty"
        presets = try container.decodeIfPresent([Preset].self, forKey: .presets)
        useNativeVersion = try container.decodeIfPresent(Bool.self, forKey: .useNativeVersion) ?? false

        // Backward compatibility: enabled_mods can be strings or numbers
        if let rawMods = try? container.decode([CodableModValue].self, forKey: .enabledMods) {
            enabledMods = rawMods.map { $0.stringValue }
        } else {
            enabledMods = []
        }
    }

    init(gamePath: String, workshopPath: String, customModsPath: String?,
         executableName: String, enabledMods: [String], defaultArgs: String,
         presets: [Preset]?, useNativeVersion: Bool = false) {
        self.gamePath = gamePath
        self.workshopPath = workshopPath
        self.customModsPath = customModsPath
        self.executableName = executableName
        self.enabledMods = enabledMods
        self.defaultArgs = defaultArgs
        self.presets = presets
        self.useNativeVersion = useNativeVersion
    }

    // MARK: - File I/O

    static let configFileName = "arma3-mod-manager-console-config.json"

    static var configFilePath: URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return home.appendingPathComponent(configFileName)
    }

    static func load() -> Config? {
        let path = configFilePath
        guard FileManager.default.fileExists(atPath: path.path) else { return nil }
        do {
            let data = try Data(contentsOf: path)
            let config = try JSONDecoder().decode(Config.self, from: data)
            return config
        } catch {
            print("Failed to load config: \(error)")
            return nil
        }
    }

    func save() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(self)
        try data.write(to: Config.configFilePath)
    }
}

// MARK: - Backward-compatible mod value decoder

/// Supports both string and number values in enabled_mods array
private enum CodableModValue: Codable {
    case string(String)
    case number(Int)

    var stringValue: String {
        switch self {
        case .string(let s): return s
        case .number(let n): return String(n)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let s = try? container.decode(String.self) {
            self = .string(s)
        } else if let n = try? container.decode(Int.self) {
            self = .number(n)
        } else {
            throw DecodingError.typeMismatch(
                CodableModValue.self,
                DecodingError.Context(codingPath: decoder.codingPath,
                                     debugDescription: "Expected string or number"))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let s): try container.encode(s)
        case .number(let n): try container.encode(n)
        }
    }
}
