import SwiftUI

// MARK: - Preset List View

/// View for managing mod presets in the sidebar content area.
struct PresetListView: View {

    @Bindable var manager: ModManager
    let presetId: UUID

    @State private var editingPreset: Preset?
    @State private var showDeleteConfirm = false

    var preset: Preset? {
        manager.presets.first { $0.id == presetId }
    }

    var body: some View {
        if let preset {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    presetHeader(preset)

                    Divider()

                    // Mod list in this preset
                    presetModList(preset)

                    Divider()

                    // Launch args
                    launchArgsSection(preset)
                }
                .padding()
            }
            .navigationTitle(preset.name)
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        manager.loadPreset(preset)
                    } label: {
                        Label("Load Preset", systemImage: "arrow.down.circle")
                    }
                    .buttonStyle(.borderedProminent)
                    .help("Apply this preset's mod selection")

                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    .help("Delete this preset")
                }
            }
            .confirmationDialog("Delete preset '\(preset.name)'?", isPresented: $showDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    manager.deletePreset(preset)
                }
            } message: {
                Text("This action cannot be undone.")
            }
        } else {
            ContentUnavailableView(
                "Preset Not Found",
                systemImage: "questionmark.folder",
                description: Text("This preset may have been deleted.")
            )
        }
    }

    // MARK: - Sections

    private func presetHeader(_ preset: Preset) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(preset.name)
                .font(.title2)
                .fontWeight(.semibold)

            HStack(spacing: 16) {
                Label("\(preset.enabledModIds.count) mods", systemImage: "puzzlepiece.extension")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Label(preset.createdDate.formatted(date: .abbreviated, time: .shortened),
                      systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func presetModList(_ preset: Preset) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mods (\(preset.enabledModIds.count))")
                .font(.headline)

            if preset.enabledModIds.isEmpty {
                Text("No mods in this preset")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(preset.enabledModIds, id: \.self) { modId in
                    HStack {
                        let mod = manager.mods.first { $0.identifier == modId }
                        Image(systemName: mod?.source.icon ?? "puzzlepiece")
                            .foregroundStyle(.secondary)
                            .frame(width: 16)
                        Text(mod?.name ?? modId)
                            .font(.body)
                        Spacer()
                        if mod == nil {
                            Text("Not installed")
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func launchArgsSection(_ preset: Preset) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Launch Arguments")
                .font(.headline)

            Text(preset.launchArgs)
                .font(.system(.body, design: .monospaced))
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quaternary)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .textSelection(.enabled)
        }
    }
}

// MARK: - New Preset View

/// View for creating a new preset.
struct NewPresetView: View {

    @Bindable var manager: ModManager
    @State private var presetName = ""
    @State private var includeCurrentMods = true

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Create New Preset")
                .font(.title2)
                .fontWeight(.semibold)

            Form {
                TextField("Preset Name", text: $presetName)
                    .textFieldStyle(.roundedBorder)

                Toggle("Include currently enabled mods", isOn: $includeCurrentMods)

                if includeCurrentMods {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Will save \(manager.enabledModCount) enabled mod(s)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text("Launch args: \(manager.config.defaultArgs)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Create Preset") {
                    if includeCurrentMods {
                        manager.createPreset(name: presetName)
                    } else {
                        let preset = Preset(name: presetName, enabledModIds: [], launchArgs: manager.config.defaultArgs)
                        if manager.config.presets == nil {
                            manager.config.presets = []
                        }
                        manager.config.presets?.append(preset)
                        manager.saveConfig()
                    }
                    presetName = ""
                }
                .buttonStyle(.borderedProminent)
                .disabled(presetName.isEmpty)
            }
        }
        .padding()
        .navigationTitle("New Preset")
    }
}
