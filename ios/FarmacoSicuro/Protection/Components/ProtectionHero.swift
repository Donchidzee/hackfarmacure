import SwiftUI

/// The top of the screen, like Health's Readiness: the gauge, what it needs, and the status in words.
struct ProtectionHero: View {
    let state: ProtectionState
    let threats: Int
    let readiness: Double
    let isMet: (ProtectionRequirement) -> Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(spacing: 20) {
                ThreatGauge(threats: threats, progress: readiness, tint: state.tint, isActive: state == .on)
                RequirementsRow(isMet: isMet)
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 6) {
                Text(state.title)
                    .font(.title.bold())
                Text(state.detail)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
