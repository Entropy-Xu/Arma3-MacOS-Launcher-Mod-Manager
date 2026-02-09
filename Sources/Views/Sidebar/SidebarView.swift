import SwiftUI

// MARK: - Sidebar View

/// Navigation sidebar with mod categories, presets, and settings.
/// Adopts Liquid Glass automatically via NavigationSplitView.
struct SidebarView: View {

    @Bindable var manager: ModManager
    @Binding var selectedSection: SidebarSection
    @Binding var showLaunchSheet: Bool

    var body: some View {
        VStack(spacing: 0) {
        List(selection: $selectedSection) {
            // Mods section
            Section("Mods") {
                ForEach(ModFilter.allCases) { filter in
                    Label {
                        HStack {
                            Text(filter.displayName)
                            Spacer()
                            Text(modCount(for: filter))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: filter.icon)
                    }
                    .tag(SidebarSection.mods(filter))
                }
            }

            // Presets section
            Section("Presets") {
                ForEach(manager.presets) { preset in
                    Label {
                        Text(preset.name)
                    } icon: {
                        Image(systemName: "list.bullet.rectangle")
                    }
                    .tag(SidebarSection.preset(preset.id))
                    .contextMenu {
                        Button("Load Preset") {
                            manager.loadPreset(preset)
                        }
                        Divider()
                        Button("Delete", role: .destructive) {
                            manager.deletePreset(preset)
                        }
                    }
                }

                Label("New Preset…", systemImage: "plus.circle")
                    .tag(SidebarSection.newPreset)
                    .foregroundStyle(.secondary)
            }

            // Settings
            Section {
                Label("Settings", systemImage: "gearshape")
                    .tag(SidebarSection.settings)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Arma 3")

            // Launch button at bottom of sidebar
            Divider()
            VStack(spacing: 8) {
                if manager.enabledModCount > 0 {
                    Text("\(manager.enabledModCount) mod(s) enabled")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button {
                    showLaunchSheet = true
                } label: {
                    Label("Launch Arma 3", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .controlSize(.large)
                .keyboardShortcut("l", modifiers: .command)
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        } // end VStack
    }

    private func modCount(for filter: ModFilter) -> String {
        let count = manager.mods.filter { filter.matches($0) }.count
        return "\(count)"
    }
}

// MARK: - Sidebar Section

enum SidebarSection: Hashable, Identifiable {
    case mods(ModFilter)
    case preset(UUID)
    case newPreset
    case settings

    var id: Int { hashValue }
}
