import SwiftUI

// MARK: - Dependency Sheet View

/// Sheet showing dependency check results for all enabled workshop mods.
struct DependencySheetView: View {

    let results: [DependencyChecker.ModDependencyResult]
    let isLoading: Bool

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Dependency Check")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding()

            Divider()

            // Content
            if isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Checking dependencies…")
                        .foregroundStyle(.secondary)
                    Text("This may take a moment for many mods.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if results.isEmpty {
                ContentUnavailableView(
                    "No Dependencies Found",
                    systemImage: "checkmark.circle",
                    description: Text("Your enabled mods have no dependencies, or no Workshop mods are enabled.")
                )
            } else {
                List {
                    ForEach(results) { result in
                        Section {
                            ForEach(result.dependencies) { dep in
                                HStack {
                                    Image(systemName: dep.isInstalled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                        .foregroundStyle(dep.isInstalled ? .green : .orange)

                                    VStack(alignment: .leading) {
                                        Text(dep.name)
                                            .font(.body)
                                        Text("Workshop ID: \(dep.id)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    if !dep.isInstalled {
                                        Link("Subscribe", destination: URL(string: "https://steamcommunity.com/sharedfiles/filedetails/?id=\(dep.id)")!)
                                            .font(.caption)
                                    }
                                }
                            }
                        } header: {
                            HStack {
                                Text(result.modName)
                                if result.hasMissing {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(.orange)
                                        .font(.caption)
                                }
                            }
                        }
                    }
                }
            }
        }
        .frame(minWidth: 500, minHeight: 400)
    }
}
