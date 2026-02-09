import Foundation

// MARK: - Dependency Checker

/// Checks Steam Workshop mod dependencies by scraping the Workshop web page.
struct DependencyChecker {

    struct Dependency: Identifiable, Hashable {
        let id: String
        let name: String
        var isInstalled: Bool
    }

    struct ModDependencyResult: Identifiable {
        let id: String
        let modName: String
        let dependencies: [Dependency]
        var hasMissing: Bool {
            dependencies.contains { !$0.isInstalled }
        }
    }

    /// Fetch dependencies for a single workshop mod
    static func fetchDependencies(workshopId: String) async throws -> [Dependency] {
        let urlString = "https://steamcommunity.com/sharedfiles/filedetails/?id=\(workshopId)"
        guard let url = URL(string: urlString) else { return [] }

        let (data, _) = try await URLSession.shared.data(from: url)
        guard let body = String(data: data, encoding: .utf8) else { return [] }

        // Check if RequiredItems section exists
        guard body.contains("id=\"RequiredItems\"") else { return [] }

        var dependencies: [Dependency] = []

        // Regex to capture ID and Name from RequiredItems section
        let pattern = #"<a href="[^"]+id=(\d+)"[^>]*>\s*<div class="requiredItem">\s*(.*?)\s*</div>\s*</a>"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else {
            return []
        }

        let range = NSRange(body.startIndex..., in: body)
        let matches = regex.matches(in: body, options: [], range: range)

        for match in matches {
            guard match.numberOfRanges >= 3,
                  let idRange = Range(match.range(at: 1), in: body),
                  let nameRange = Range(match.range(at: 2), in: body) else { continue }

            let depId = String(body[idRange])
            let depName = String(body[nameRange]).trimmingCharacters(in: .whitespacesAndNewlines)

            dependencies.append(Dependency(id: depId, name: depName, isInstalled: false))
        }

        return dependencies
    }

    /// Check dependencies for all enabled workshop mods against installed mods
    static func checkAllDependencies(enabledMods: [Mod], allMods: [Mod]) async -> [ModDependencyResult] {
        let installedIds = Set(allMods.map(\.identifier))
        var results: [ModDependencyResult] = []

        let workshopMods = enabledMods.filter { $0.source == .workshop }

        for mod in workshopMods {
            do {
                var deps = try await fetchDependencies(workshopId: mod.identifier)
                // Mark installed status
                for i in deps.indices {
                    deps[i].isInstalled = installedIds.contains(deps[i].id)
                }
                if !deps.isEmpty {
                    results.append(ModDependencyResult(
                        id: mod.identifier,
                        modName: mod.name,
                        dependencies: deps
                    ))
                }
            } catch {
                // Skip mods that fail to fetch
                continue
            }
        }

        return results
    }
}
