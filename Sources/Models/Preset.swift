import Foundation

// MARK: - Preset Data Model

/// A saved configuration of enabled mods and launch parameters.
struct Preset: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var enabledModIds: [String]
    var launchArgs: String
    let createdDate: Date

    init(name: String, enabledModIds: [String], launchArgs: String) {
        self.id = UUID()
        self.name = name
        self.enabledModIds = enabledModIds
        self.launchArgs = launchArgs
        self.createdDate = Date()
    }
}
