import SwiftUI

// MARK: - Mod List View

/// Main content area showing the filterable, searchable list of mods.
struct ModListView: View {

    @Bindable var manager: ModManager
    var filter: ModFilter

    @State private var showDependencySheet = false
    @State private var dependencyResults: [DependencyChecker.ModDependencyResult] = []
    @State private var isCheckingDependencies = false
    @State private var showNewPresetAlert = false
    @State private var newPresetName = ""

    var body: some View {
        Group {
            if manager.isLoading {
                ProgressView("Scanning mods…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if manager.filteredMods.isEmpty {
                ContentUnavailableView(
                    "No Mods Found",
                    systemImage: "puzzlepiece.extension",
                    description: Text(emptyMessage)
                )
            } else {
                List(manager.filteredMods, selection: $manager.selectedModId) { mod in
                    ModRowView(mod: mod) {
                        manager.toggleMod(mod)
                    }
                    .contextMenu {
                        modContextMenu(for: mod)
                    }
                    .tag(mod.identifier)
                }
                .listStyle(.inset)
            }
        }
        .searchable(text: $manager.searchText, prompt: "Search mods…")
        .toolbar {
            toolbarContent
        }
        .navigationTitle(filter.displayName)
        .navigationSubtitle("\(manager.enabledModCount) mod(s) enabled")
        .onAppear {
            manager.activeFilter = filter
        }
        .onChange(of: filter) { _, newFilter in
            manager.activeFilter = newFilter
        }
        .sheet(isPresented: $showDependencySheet) {
            DependencySheetView(
                results: dependencyResults,
                isLoading: isCheckingDependencies
            )
        }
        .alert("New Preset", isPresented: $showNewPresetAlert) {
            TextField("Preset name", text: $newPresetName)
            Button("Save") {
                if !newPresetName.isEmpty {
                    manager.createPreset(name: newPresetName)
                    newPresetName = ""
                }
            }
            Button("Cancel", role: .cancel) {
                newPresetName = ""
            }
        } message: {
            Text("Save current enabled mods and launch parameters as a preset.")
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        // Mod operations group
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                manager.refreshMods()
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .keyboardShortcut("r", modifiers: .command)
            .help("Refresh mod list (⌘R)")

            Menu {
                Button("Enable All") {
                    manager.enableAll()
                }
                Button("Disable All") {
                    manager.disableAll()
                }
                Divider()
                Button("Save as Preset…") {
                    showNewPresetAlert = true
                }
            } label: {
                Label("Actions", systemImage: "ellipsis.circle")
            }
            .help("Mod actions")

            Button {
                checkDependencies()
            } label: {
                Label("Check Dependencies", systemImage: "checkmark.shield")
            }
            .help("Check mod dependencies")

            Picker("Sort", selection: $manager.sortOption) {
                ForEach(ModSortOption.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .pickerStyle(.menu)
            .help("Sort mods")
        }
    }

    // MARK: - Context Menu

    @ViewBuilder
    private func modContextMenu(for mod: Mod) -> some View {
        Button {
            manager.toggleMod(mod)
        } label: {
            Text(mod.isEnabled ? "Disable" : "Enable")
        }

        Divider()

        if let url = mod.workshopURL {
            Button("Open in Steam Workshop") {
                NSWorkspace.shared.open(url)
            }
        }

        Button("Show in Finder") {
            let path: String
            if mod.isCDLC {
                path = manager.config.gamePath + "/\(mod.identifier)"
            } else if mod.isCustom {
                path = (manager.config.customModsPath ?? "") + "/\(mod.identifier)"
            } else {
                path = manager.config.workshopPath + "/\(mod.identifier)"
            }
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: path)
        }
    }

    // MARK: - Actions

    private func checkDependencies() {
        isCheckingDependencies = true
        showDependencySheet = true

        Task {
            let results = await DependencyChecker.checkAllDependencies(
                enabledMods: manager.enabledMods,
                allMods: manager.mods
            )
            await MainActor.run {
                dependencyResults = results
                isCheckingDependencies = false
            }
        }
    }

    private var emptyMessage: LocalizedStringKey {
        if !manager.searchText.isEmpty {
            return "No mods match your search."
        }
        switch filter {
        case .all: return "No mods found. Check your Workshop and game paths in Settings."
        case .workshop: return "No Workshop mods found."
        case .custom: return "No custom mods found. Add mods to your custom mods folder."
        case .cdlc: return "No Creator DLCs detected."
        case .enabled: return "No mods are currently enabled."
        case .disabled: return "All mods are enabled."
        }
    }
}
