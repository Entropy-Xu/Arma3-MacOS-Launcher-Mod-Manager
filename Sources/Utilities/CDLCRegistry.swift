import Foundation

// MARK: - Creator DLC Registry

/// Static mapping of Arma 3 Creator DLCs.
/// Creator DLCs reside in the game folder (unlike Workshop mods)
/// and must be included in launch arguments explicitly.
struct CDLCRegistry {

    static let cdlcs: [String: String] = [
        "GM": "Global Mobilization",
        "VN": "S.O.G. Prairie Fire",
        "CSLA": "CSLA Iron Curtain",
        "WS": "Western Sahara",
        "SPE": "Spearhead 1944",
        "RF": "Reaction Forces",
        "EF": "Expeditionary Forces",
    ]
}
