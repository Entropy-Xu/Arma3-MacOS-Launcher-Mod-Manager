import Foundation
import SwiftUI

// MARK: - Mod Data Model

/// Represents a single Arma 3 mod (Workshop, Custom, or Creator DLC).
struct Mod: Identifiable, Hashable, Codable {
    /// Directory name — Workshop ID for workshop mods, abbreviation for CDLC, or folder name for custom mods
    let identifier: String
    /// Human-readable mod name extracted from meta.cpp
    let name: String
    /// Whether this mod is currently enabled for launch
    var isEnabled: Bool
    /// Whether this is a Creator DLC (already in game directory)
    let isCDLC: Bool
    /// Whether this is from the custom mods folder
    let isCustom: Bool

    var id: String { identifier }

    /// The source category of this mod
    var source: ModSource {
        if isCDLC { return .cdlc }
        if isCustom { return .custom }
        return .workshop
    }

    /// Steam Workshop URL (only valid for workshop mods)
    var workshopURL: URL? {
        guard source == .workshop else { return nil }
        return URL(string: "https://steamcommunity.com/sharedfiles/filedetails/?id=\(identifier)")
    }

    init(identifier: String, name: String, isEnabled: Bool = false, isCDLC: Bool = false, isCustom: Bool = false) {
        self.identifier = identifier
        self.name = name
        self.isEnabled = isEnabled
        self.isCDLC = isCDLC
        self.isCustom = isCustom
    }
}

// MARK: - Mod Source

enum ModSource: String, CaseIterable, Identifiable, Codable {
    case workshop = "Workshop"
    case custom = "Custom"
    case cdlc = "CDLC"

    var id: String { rawValue }

    var displayName: LocalizedStringKey {
        switch self {
        case .workshop: return "Workshop"
        case .custom: return "Custom"
        case .cdlc: return "CDLC"
        }
    }

    var icon: String {
        switch self {
        case .workshop: return "cloud.fill"
        case .custom: return "folder.fill"
        case .cdlc: return "star.fill"
        }
    }
}

// MARK: - Mod Filter

enum ModFilter: String, CaseIterable, Identifiable {
    case all = "All Mods"
    case workshop = "Workshop"
    case custom = "Custom"
    case cdlc = "CDLC"
    case enabled = "Enabled"
    case disabled = "Disabled"

    var id: String { rawValue }

    var displayName: LocalizedStringKey {
        switch self {
        case .all: return "All Mods"
        case .workshop: return "Workshop"
        case .custom: return "Custom"
        case .cdlc: return "CDLC"
        case .enabled: return "Enabled"
        case .disabled: return "Disabled"
        }
    }

    var icon: String {
        switch self {
        case .all: return "square.grid.2x2"
        case .workshop: return "cloud.fill"
        case .custom: return "folder.fill"
        case .cdlc: return "star.fill"
        case .enabled: return "checkmark.circle.fill"
        case .disabled: return "xmark.circle"
        }
    }

    func matches(_ mod: Mod) -> Bool {
        switch self {
        case .all: return true
        case .workshop: return mod.source == .workshop
        case .custom: return mod.source == .custom
        case .cdlc: return mod.source == .cdlc
        case .enabled: return mod.isEnabled
        case .disabled: return !mod.isEnabled
        }
    }
}

// MARK: - Sort Option

enum ModSortOption: String, CaseIterable, Identifiable {
    case name = "Name"
    case source = "Source"
    case status = "Status"

    var displayName: LocalizedStringKey {
        switch self {
        case .name: return "Name"
        case .source: return "Source"
        case .status: return "Status"
        }
    }

    var id: String { rawValue }
}
