import SwiftUI

/// The four steps as one bar, like a parcel tracker: the steps done filled in, the current one in bold.
struct JourneyProgress: View {
    let stage: JourneyStage

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(JourneyStage.allCases) { step in
                    Capsule()
                        .fill(step <= stage ? Color.accentColor : Color(uiColor: .tertiarySystemFill))
                        .frame(height: 8)
                }
            }
            HStack(spacing: 4) {
                ForEach(JourneyStage.allCases) { step in
                    Text(step.shortTitle)
                        .font(.caption.weight(step == stage ? .bold : .regular))
                        .foregroundStyle(step == stage ? .primary : .secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(stage.rawValue + 1) of \(JourneyStage.allCases.count): \(stage.title)")
    }
}
