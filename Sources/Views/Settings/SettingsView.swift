import SwiftUI

// MARK: - Settings View

/// macOS Settings panel accessible via ⌘, (Preferences).
/// Uses grouped Form style for Liquid Glass compatibility.
struct SettingsView: View {

    @Bindable var manager: ModManager

    @State private var gamePath: String = ""
    @State private var workshopPath: String = ""
    @State private var customModsPath: String = ""
    @State private var executableName: String = ""
    @State private var defaultArgs: String = ""
    @State private var hasChanges = false
    @State private var detectedLibraries: [SteamPathDetector.SteamLibrary] = []
    @State private var isScanning = false

    var body: some View {
        Form {
            // Detected Steam Libraries
            Section("Steam Libraries") {
                if isScanning {
                    HStack {
                        ProgressView()
                            .controlSize(.small)
                        Text("Scanning for Steam libraries…")
                            .foregroundStyle(.secondary)
                    }
                } else if detectedLibraries.isEmpty {
                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                        Text("No Steam libraries found. Use Browse to set paths manually.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ForEach(detectedLibraries) { library in
                        HStack {
                            Image(systemName: library.hasArma3 ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(library.hasArma3 ? .green : .secondary)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Image(systemName: "externaldrive.fill")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text(library.label)
                                        .font(.body)
                                        .fontWeight(.medium)
                                }
                                Text(library.path)
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer()

                            if library.hasArma3 {
                                Text("Arma 3")
                                    .font(.caption2)
                                    .fontWeight(.medium)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.green.opacity(0.15))
                                    .foregroundStyle(.green)
                                    .clipShape(Capsule())
                            }

                            Button("Use") {
                                gamePath = library.gamePath
                                workshopPath = library.workshopPath
                                hasChanges = true
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Button {
                    scanLibraries()
                } label: {
                    Label("Scan for Steam Libraries", systemImage: "arrow.clockwise")
                }
                .controlSize(.small)
            }

            // Paths section
            Section("Game Paths") {
                PathField(
                    label: "Game Directory",
                    path: $gamePath,
                    helpText: "Path to the Arma 3 installation (e.g. …/Steam/steamapps/common/Arma 3)",
                    isValid: SteamPathDetector.isValidGamePath(gamePath)
                )

                PathField(
                    label: "Workshop Directory",
                    path: $workshopPath,
                    helpText: "Path to Workshop content (e.g. …/Steam/steamapps/workshop/content/107410)",
                    isValid: SteamPathDetector.isValidWorkshopPath(workshopPath)
                )

                PathField(
                    label: "Custom Mods Folder",
                    path: $customModsPath,
                    helpText: "Optional folder for custom (non-Workshop) mods",
                    isValid: customModsPath.isEmpty || SteamPathDetector.isValidWorkshopPath(customModsPath)
                )
            }

            // Launch section
            Section("Launch Configuration") {
                HStack {
                    Text("Executable Name")
                        .frame(width: 140, alignment: .leading)
                    TextField("arma3", text: $executableName)
                        .textFieldStyle(.roundedBorder)
                    Text(".app")
                        .foregroundStyle(.secondary)
                }

                HStack(alignment: .top) {
                    Text("Default Arguments")
                        .frame(width: 140, alignment: .leading)
                    TextField("-noSplash -skipIntro -world=empty", text: $defaultArgs)
                        .textFieldStyle(.roundedBorder)
                }
            }

            // Actions
            Section {
                HStack {
                    Spacer()

                    Button("Apply Changes") {
                        applyChanges()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!hasChanges)
                }
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 600, minHeight: 400)
        .onAppear {
            loadFromConfig()
            scanLibraries()
        }
        .onChange(of: gamePath) { _, _ in hasChanges = true }
        .onChange(of: workshopPath) { _, _ in hasChanges = true }
        .onChange(of: customModsPath) { _, _ in hasChanges = true }
        .onChange(of: executableName) { _, _ in hasChanges = true }
        .onChange(of: defaultArgs) { _, _ in hasChanges = true }
    }

    private func loadFromConfig() {
        gamePath = manager.config.gamePath
        workshopPath = manager.config.workshopPath
        customModsPath = manager.config.customModsPath ?? ""
        executableName = manager.config.executableName
        defaultArgs = manager.config.defaultArgs
        hasChanges = false
    }

    private func applyChanges() {
        manager.config.gamePath = gamePath
        manager.config.workshopPath = workshopPath
        manager.config.customModsPath = customModsPath.isEmpty ? nil : customModsPath
        manager.config.executableName = executableName
        manager.config.defaultArgs = defaultArgs
        manager.saveConfig()
        manager.refreshMods()
        hasChanges = false
    }

    private func scanLibraries() {
        isScanning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let libs = SteamPathDetector.discoverLibraries()
            DispatchQueue.main.async {
                detectedLibraries = libs
                isScanning = false
            }
        }
    }
}

// MARK: - Path Field

struct PathField: View {

    let label: String
    @Binding var path: String
    let helpText: String
    let isValid: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .frame(width: 140, alignment: .leading)

                TextField("Path…", text: $path)
                    .textFieldStyle(.roundedBorder)

                Button("Browse…") {
                    selectFolder()
                }

                Image(systemName: isValid ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(isValid ? .green : (path.isEmpty ? .gray : .red))
                    .font(.caption)
            }

            Text(helpText)
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(.leading, 144)
        }
    }

    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.message = "Select \(label)"

        if !path.isEmpty {
            panel.directoryURL = URL(fileURLWithPath: path)
        }

        if panel.runModal() == .OK, let selectedURL = panel.url {
            path = selectedURL.path
        }
    }
}
