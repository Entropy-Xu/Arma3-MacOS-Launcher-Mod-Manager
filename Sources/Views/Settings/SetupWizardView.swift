import SwiftUI

// MARK: - Setup Wizard View

/// First-run setup wizard guiding users through Steam path configuration.
/// Presented as a sheet over the main window on first launch.
struct SetupWizardView: View {

    @Bindable var manager: ModManager
    @Binding var isPresented: Bool

    @State private var currentStep = 0
    @State private var gamePath: String = ""
    @State private var workshopPath: String = ""
    @State private var customModsPath: String = ""
    @State private var detectedLibraries: [SteamPathDetector.SteamLibrary] = []

    private let totalSteps = 3

    var body: some View {
        VStack(spacing: 0) {
            // Header with step indicator
            header

            Divider()

            // Step content
            stepContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(32)

            Divider()

            // Navigation buttons
            footer
        }
        .frame(width: 600, height: 480)
        .onAppear {
            detectedLibraries = SteamPathDetector.discoverLibraries()
            // Auto-select the library with Arma 3 if found
            if let armaLib = detectedLibraries.first(where: { $0.hasArma3 }) {
                workshopPath = armaLib.workshopPath
                gamePath = armaLib.gamePath
            } else {
                let (workshop, game) = SteamPathDetector.detectPaths()
                workshopPath = workshop
                gamePath = game
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 16) {
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 40))
                .foregroundStyle(.tint)
                .padding(.top, 24)

            Text("Arma 3 Mod Manager Setup")
                .font(.title2)
                .fontWeight(.semibold)

            // Step dots
            HStack(spacing: 8) {
                ForEach(0..<totalSteps, id: \.self) { step in
                    Circle()
                        .fill(step <= currentStep ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.bottom, 8)
        }
    }

    // MARK: - Step Content

    @ViewBuilder
    private var stepContent: some View {
        switch currentStep {
        case 0:
            steamPathsStep
        case 1:
            customModsStep
        case 2:
            confirmStep
        default:
            EmptyView()
        }
    }

    // Step 1: Steam Paths
    private var steamPathsStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Configure Steam Paths")
                .font(.headline)

            Text("We've auto-detected your Steam installation. Please verify the paths below are correct, or use Browse to select them manually.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            // Detected libraries
            if !detectedLibraries.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Detected Steam Libraries")
                        .font(.caption)
                        .fontWeight(.medium)

                    ForEach(detectedLibraries) { library in
                        HStack {
                            Image(systemName: library.hasArma3 ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(library.hasArma3 ? .green : .secondary)
                                .font(.caption)

                            Image(systemName: "externaldrive.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(library.label)
                                    .font(.caption)
                                    .fontWeight(.medium)
                                Text(library.path)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer()

                            if library.hasArma3 {
                                Text("Arma 3")
                                    .font(.caption2)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(.green.opacity(0.15))
                                    .foregroundStyle(.green)
                                    .clipShape(Capsule())
                            }

                            Button("Select") {
                                gamePath = library.gamePath
                                workshopPath = library.workshopPath
                            }
                            .controlSize(.small)
                        }
                        .padding(.vertical, 2)
                    }
                }
                .padding(12)
                .background(.quaternary)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            VStack(spacing: 16) {
                PathField(
                    label: "Game Path",
                    path: $gamePath,
                    helpText: "Directory containing the Arma 3 application",
                    isValid: SteamPathDetector.isValidGamePath(gamePath)
                )

                PathField(
                    label: "Workshop Path",
                    path: $workshopPath,
                    helpText: "Directory containing Workshop mod folders",
                    isValid: SteamPathDetector.isValidWorkshopPath(workshopPath)
                )
            }
        }
    }

    // Step 2: Custom Mods
    private var customModsStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Custom Mods Folder (Optional)")
                .font(.headline)

            Text("If you have mods that aren't from Steam Workshop, you can specify a folder to scan for them. Leave empty to skip.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            PathField(
                label: "Custom Mods",
                path: $customModsPath,
                helpText: "Optional folder for non-Workshop mods",
                isValid: customModsPath.isEmpty || SteamPathDetector.isValidWorkshopPath(customModsPath)
            )

            VStack(alignment: .leading, spacing: 8) {
                Text("Custom Mod Structure")
                    .font(.caption)
                    .fontWeight(.medium)

                Text("""
                Each mod should be in its own subfolder with a meta.cpp file:
                
                CustomMods/
                  ├── MyMod1/
                  │   └── meta.cpp
                  └── MyMod2/
                      └── meta.cpp
                """)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(12)
                .background(.quaternary)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    // Step 3: Confirmation
    private var confirmStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Ready to Go!")
                .font(.headline)

            Text("Here's a summary of your configuration:")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 12) {
                SummaryRow(icon: "folder.fill", label: "Game Path", value: gamePath)
                SummaryRow(icon: "cloud.fill", label: "Workshop Path", value: workshopPath)

                if !customModsPath.isEmpty {
                    SummaryRow(icon: "folder.badge.plus", label: "Custom Mods", value: customModsPath)
                }
            }
            .padding()
            .background(.quaternary)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text("You can change these settings at any time from the Settings section in the sidebar.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            if currentStep > 0 {
                Button("Back") {
                    withAnimation {
                        currentStep -= 1
                    }
                }
            }

            Spacer()

            if currentStep < totalSteps - 1 {
                Button("Continue") {
                    withAnimation {
                        currentStep += 1
                    }
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button("Finish Setup") {
                    finishSetup()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
    }

    // MARK: - Actions

    private func finishSetup() {
        manager.updatePaths(
            gamePath: gamePath,
            workshopPath: workshopPath,
            customModsPath: customModsPath.isEmpty ? nil : customModsPath
        )
        isPresented = false
    }
}

// MARK: - Summary Row

struct SummaryRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            Text(label)
                .fontWeight(.medium)
                .frame(width: 100, alignment: .leading)
            Text(value)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }
}
