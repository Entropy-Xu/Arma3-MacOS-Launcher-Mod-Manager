import SwiftUI

// MARK: - Mod Detail View (Inspector Panel)

/// Right-side inspector panel showing detailed information about the selected mod.
/// Uses .inspector() API for Liquid Glass integration.
struct ModDetailView: View {

    let mod: Mod
    let gamePath: String
    let workshopPath: String
    let customModsPath: String?

    @State private var directorySize: String = ""
    @State private var dependencies: [DependencyChecker.Dependency] = []
    @State private var isLoadingDeps = false
    @State private var modFiles: [String] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                header

                Divider()

                // Info section
                infoSection

                Divider()

                // Dependencies section (Workshop mods only)
                if mod.source == .workshop {
                    dependenciesSection
                    Divider()
                }

                // Files section
                filesSection
            }
            .padding()
        }
        .navigationTitle(mod.name)
        .task(id: mod.identifier) {
            await loadModDetails()
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: mod.source.icon)
                    .font(.title2)
                    .foregroundStyle(sourceColor)

                VStack(alignment: .leading) {
                    Text(mod.name)
                        .font(.title2)
                        .fontWeight(.semibold)

                    Text(mod.source.displayName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            // Status badge
            HStack {
                Circle()
                    .fill(mod.isEnabled ? .green : .gray)
                    .frame(width: 8, height: 8)
                Text(mod.isEnabled ? "Enabled" : "Disabled")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: - Info Section

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Information")
                .font(.headline)

            InfoRow(label: String(localized: "Identifier"), value: mod.identifier)
            InfoRow(label: String(localized: "Source"), value: NSLocalizedString(mod.source.rawValue, comment: ""))
            InfoRow(label: String(localized: "Size"), value: directorySize.isEmpty ? String(localized: "Calculating…") : directorySize)

            if let url = mod.workshopURL {
                HStack {
                    Text("Workshop")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 80, alignment: .leading)
                    Link("Open in Browser", destination: url)
                        .font(.caption)
                }
            }

            HStack {
                Text("Location")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 80, alignment: .leading)
                Button("Show in Finder") {
                    NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: modDirectoryPath)
                }
                .font(.caption)
                .buttonStyle(.link)
            }
        }
    }

    // MARK: - Dependencies Section

    private var dependenciesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Dependencies")
                    .font(.headline)
                if isLoadingDeps {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if dependencies.isEmpty && !isLoadingDeps {
                Text("No dependencies")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(dependencies) { dep in
                    HStack {
                        Image(systemName: dep.isInstalled ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(dep.isInstalled ? .green : .red)
                            .font(.caption)

                        VStack(alignment: .leading) {
                            Text(dep.name)
                                .font(.caption)
                            Text("ID: \(dep.id)")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Files Section

    private var filesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Contents")
                .font(.headline)

            if modFiles.isEmpty {
                Text("No files found")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(modFiles.prefix(20), id: \.self) { file in
                    HStack(spacing: 6) {
                        Image(systemName: fileIcon(for: file))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(file)
                            .font(.caption)
                            .lineLimit(1)
                    }
                }
                if modFiles.count > 20 {
                    Text("… and \(modFiles.count - 20) more files")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    // MARK: - Helpers

    private var modDirectoryPath: String {
        if mod.isCDLC {
            return gamePath + "/\(mod.identifier)"
        } else if mod.isCustom {
            return (customModsPath ?? "") + "/\(mod.identifier)"
        }
        return workshopPath + "/\(mod.identifier)"
    }

    private var sourceColor: Color {
        switch mod.source {
        case .workshop: return .blue
        case .custom: return .orange
        case .cdlc: return .purple
        }
    }

    private func loadModDetails() async {
        // Calculate directory size
        let dirURL = URL(fileURLWithPath: modDirectoryPath)
        let size = SymlinkManager.directorySize(at: dirURL)
        directorySize = SymlinkManager.formatSize(size)

        // List top-level files
        if let contents = try? FileManager.default.contentsOfDirectory(atPath: modDirectoryPath) {
            modFiles = contents.sorted()
        }

        // Fetch dependencies for workshop mods
        if mod.source == .workshop {
            isLoadingDeps = true
            do {
                let deps = try await DependencyChecker.fetchDependencies(workshopId: mod.identifier)
                dependencies = deps
            } catch {
                // Silently fail
            }
            isLoadingDeps = false
        }
    }

    private func fileIcon(for filename: String) -> String {
        let ext = (filename as NSString).pathExtension.lowercased()
        switch ext {
        case "pbo": return "archivebox"
        case "cpp", "hpp", "sqf": return "doc.text"
        case "paa", "png", "jpg": return "photo"
        case "p3d": return "cube"
        case "ogg", "wss": return "speaker.wave.2"
        default: return "doc"
        }
    }
}

// MARK: - Info Row

struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 80, alignment: .leading)
            Text(value)
                .font(.caption)
                .textSelection(.enabled)
        }
    }
}
