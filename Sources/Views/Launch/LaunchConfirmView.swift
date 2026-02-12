import SwiftUI

// MARK: - Launch Confirmation View

/// Sheet showing launch details and confirmation before starting the game.
struct LaunchConfirmView: View {

    @Bindable var manager: ModManager
    @Binding var isPresented: Bool

    @State private var launchArgs: String = ""
    @State private var launchError: String?
    @State private var isLaunching = false
    @State private var useNativeVersion = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "play.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
                Text("Launch Arma 3")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button("Cancel") {
                    isPresented = false
                }
            }
            .padding()

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Game version selector
                    versionSection

                    Divider()

                    // Enabled mods summary
                    modsSection

                    Divider()

                    // Launch arguments
                    argsSection

                    // Symlink info
                    symlinkSection

                    // Error display
                    if let error = launchError {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text(error)
                                .foregroundStyle(.red)
                                .font(.caption)
                        }
                        .padding()
                        .background(.red.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding()
            }

            Divider()

            // Launch button
            HStack {
                Text("\(manager.enabledModCount) mod(s) will be loaded")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    launch()
                } label: {
                    if isLaunching {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Label("Launch Game", systemImage: "play.fill")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(isLaunching)
                .keyboardShortcut(.return)
            }
            .padding()
        }
        .frame(width: 550, height: 550)
        .onAppear {
            launchArgs = manager.config.defaultArgs
            useNativeVersion = manager.config.useNativeVersion
        }
    }

    // MARK: - Sections

    private var versionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Game Version")
                .font(.headline)

            Picker("Version", selection: $useNativeVersion) {
                Text("Standard (arma3.app)").tag(false)
                Text("Mac Native (ArmA3 AS Native.app)").tag(true)
            }
            .pickerStyle(.radioGroup)

            if useNativeVersion {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.blue)
                    Text("Using Apple Silicon native version for better performance")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var modsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Enabled Mods (\(manager.enabledModCount))")
                .font(.headline)

            if manager.enabledMods.isEmpty {
                Text("No mods enabled — game will launch vanilla.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(manager.enabledMods) { mod in
                    HStack(spacing: 8) {
                        Image(systemName: mod.source.icon)
                            .foregroundStyle(.secondary)
                            .frame(width: 16)
                        Text(mod.name)
                            .font(.caption)
                        Spacer()
                        Text(mod.source.displayName)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
    }

    private var argsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Launch Arguments")
                .font(.headline)

            TextField("Arguments", text: $launchArgs)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))

            if !manager.enabledMods.isEmpty {
                let modList = manager.enabledMods.map(\.identifier).joined(separator: ";")
                Text("-mod=\(modList)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(2)
                    .truncationMode(.tail)
            }
        }
    }

    private var symlinkSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Symlink Operations")
                .font(.headline)

            let nonCDLCMods = manager.enabledMods.filter { !$0.isCDLC }

            if nonCDLCMods.isEmpty {
                Text("No symlinks needed (CDLC only, or no mods).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("\(nonCDLCMods.count) symlink(s) will be created in the game directory.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("Existing symlinks will be cleaned up first.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    // MARK: - Actions

    private func launch() {
        isLaunching = true
        launchError = nil

        // Update args and version preference
        manager.config.defaultArgs = launchArgs
        manager.config.useNativeVersion = useNativeVersion
        manager.saveConfig()

        do {
            try manager.launchGame()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                isPresented = false
            }
        } catch {
            launchError = error.localizedDescription
            isLaunching = false
        }
    }
}
