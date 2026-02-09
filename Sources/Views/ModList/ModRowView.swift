import SwiftUI

// MARK: - Mod Row View

/// Single row in the mod list showing toggle, name, and source badge.
struct ModRowView: View {

    let mod: Mod
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Enable/Disable toggle
            Toggle("", isOn: Binding(
                get: { mod.isEnabled },
                set: { _ in onToggle() }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()

            // Mod icon based on source
            Image(systemName: mod.source.icon)
                .foregroundStyle(iconColor)
                .frame(width: 16)

            // Mod name
            VStack(alignment: .leading, spacing: 2) {
                Text(mod.name)
                    .font(.body)
                    .lineLimit(1)

                Text(mod.identifier)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }

            Spacer()

            // Source badge
            Text(mod.source.displayName)
                .font(.caption2)
                .fontWeight(.medium)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(badgeColor.opacity(0.15))
                .foregroundStyle(badgeColor)
                .clipShape(Capsule())
        }
        .padding(.vertical, 2)
    }

    private var iconColor: Color {
        switch mod.source {
        case .workshop: return .blue
        case .custom: return .orange
        case .cdlc: return .purple
        }
    }

    private var badgeColor: Color {
        iconColor
    }
}
