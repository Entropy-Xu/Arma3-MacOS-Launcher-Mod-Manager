import SwiftUI
import UniformTypeIdentifiers

// MARK: - Content View (Root Layout)

/// Root view using NavigationSplitView with inspector panel.
/// - Left:    SidebarView (categories, presets, settings)
/// - Center:  ModListView / PresetView / SettingsView
/// - Right:   Inspector panel (ModDetailView)
struct ContentView: View {

    @Bindable var manager: ModManager

    @State private var selectedSection: SidebarSection = .mods(.all)
    @State private var showInspector = true
    @State private var showLaunchSheet = false
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView(manager: manager, selectedSection: $selectedSection, showLaunchSheet: $showLaunchSheet)
        } detail: {
            contentForSection
        }
        .inspector(isPresented: $showInspector) {
            detailView
                .inspectorColumnWidth(min: 220, ideal: 300, max: 420)
        }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    showInspector.toggle()
                } label: {
                    Label("Toggle Detail", systemImage: "sidebar.trailing")
                }
                .help("Toggle mod detail panel")
            }
        }
        .sheet(isPresented: $manager.showSetupWizard) {
            SetupWizardView(manager: manager, isPresented: $manager.showSetupWizard)
                .interactiveDismissDisabled()
        }
        .sheet(isPresented: $showLaunchSheet) {
            LaunchConfirmView(manager: manager, isPresented: $showLaunchSheet)
        }
        .alert("Error", isPresented: .init(
            get: { manager.errorMessage != nil },
            set: { if !$0 { manager.errorMessage = nil } }
        )) {
            Button("OK") { manager.errorMessage = nil }
        } message: {
            Text(manager.errorMessage ?? "")
        }
    }

    // MARK: - Content Area (Center Column)

    @ViewBuilder
    private var contentForSection: some View {
        switch selectedSection {
        case .mods(let filter):
            ModListView(manager: manager, filter: filter)

        case .preset(let presetId):
            PresetListView(manager: manager, presetId: presetId)

        case .newPreset:
            NewPresetView(manager: manager)

        case .settings:
            SettingsView(manager: manager)
        }
    }

    // MARK: - Detail Area (Right Column / Inspector)

    @ViewBuilder
    private var detailView: some View {
        if let mod = manager.selectedMod {
            ModDetailView(
                mod: mod,
                gamePath: manager.config.gamePath,
                workshopPath: manager.config.workshopPath,
                customModsPath: manager.config.customModsPath
            )
        } else {
            ContentUnavailableView(
                "No Mod Selected",
                systemImage: "puzzlepiece.extension",
                description: Text("Select a mod from the list to view its details.")
            )
        }
    }
}
