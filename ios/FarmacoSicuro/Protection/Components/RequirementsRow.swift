import SwiftUI

/// What the protection needs, each with a check or a warning, like the row under Health's Readiness.
struct RequirementsRow: View {
    let isMet: (ProtectionRequirement) -> Bool

    var body: some View {
        HStack(spacing: 16) {
            ForEach(ProtectionRequirement.allCases) { requirement in
                if requirement != ProtectionRequirement.allCases.first {
                    Divider()
                        .frame(height: 20)
                }
                HStack(spacing: 6) {
                    Image(systemName: requirement.symbolName)
                        .foregroundStyle(.secondary)
                    Image(systemName: isMet(requirement) ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                        .foregroundStyle(isMet(requirement) ? Color.accentColor : .orange)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(requirement.title)
                .accessibilityValue(isMet(requirement) ? "On" : "Off")
            }
        }
    }
}
