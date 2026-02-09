import SwiftUI

// MARK: - App Entry Point

/// Arma 3 macOS Launcher & Mod Manager
/// Native SwiftUI application built for macOS 26 with Liquid Glass design.
@main
struct Arma3ModManagerApp: App {

    @State private var manager = ModManager()

    var body: some Scene {
        // Main window
        WindowGroup {
            ContentView(manager: manager)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1100, height: 700)
        .commands {
            appCommands
        }

        // Settings window (⌘,)
        Settings {
            SettingsView(manager: manager)
        }
    }

    // MARK: - Menu Bar Commands

    @CommandsBuilder
    private var appCommands: some Commands {
        // File menu
        CommandGroup(after: .newItem) {
            Button("Export Preset…") {
                exportPreset()
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])

            Button("Import Preset…") {
                importPreset()
            }
            .keyboardShortcut("i", modifiers: [.command, .shift])
        }

        // Custom Mods menu
        CommandMenu("Mods") {
            Button("Refresh Mod List") {
                manager.refreshMods()
            }
            .keyboardShortcut("r", modifiers: .command)

            Divider()

            Button("Enable All Mods") {
                manager.enableAll()
            }

            Button("Disable All Mods") {
                manager.disableAll()
            }

            Divider()

            Button("Save Configuration") {
                manager.saveConfig()
            }
            .keyboardShortcut("s", modifiers: .command)
        }

        // Custom Game menu
        CommandMenu("Game") {
            Button("Launch Arma 3") {
                try? manager.launchGame()
            }
            .keyboardShortcut("p", modifiers: .command)
        }
    }

    // MARK: - Import/Export

    private func exportPreset() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "preset.json"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let presets = manager.presets
        guard let data = try? JSONEncoder().encode(presets) else { return }
        try? data.write(to: url)
    }

    private func importPreset() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        guard let data = try? Data(contentsOf: url),
              let imported = try? JSONDecoder().decode([Preset].self, from: data) else { return }

        for preset in imported {
            if manager.config.presets == nil {
                manager.config.presets = []
            }
            manager.config.presets?.append(preset)
        }
        manager.saveConfig()
    }
}
