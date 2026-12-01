import SwiftUI

/// The medicine the person is waiting for, like a fitness summary: one big number, what it counts, and three facts.
struct JourneySummary: View {
    let journey: Journey
    let showDetails: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var numberSize = 58

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    headline
                    Text(subtitle)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .accessibilityElement(children: .combine)

                Spacer(minLength: 8)

                Button(action: showDetails) {
                    Label("Details", systemImage: "chevron.up")
                        .font(.headline)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
                .accessibilityHint("Shows the medicine's whole road, and what you can do meanwhile.")
            }

            HStack(alignment: .firstTextBaseline, spacing: 12) {
                fact(journey.stage.currentStop.shortTitle, label: "Now At")
                Spacer(minLength: 0)
                fact(journey.usualWait.formatted(), unit: "days", label: "Usual Wait")
                Spacer(minLength: 0)
                fact(approval, label: "EU Approval")
            }
        }
    }

    @ViewBuilder
    private var headline: some View {
        if let days = journey.daysSinceApproval {
            Text(days, format: .number)
                .font(.system(size: numberSize, weight: .bold, design: .rounded))
                .contentTransition(.numericText(value: Double(days)))
        } else {
            Text(journey.stage.shortTitle)
                .font(.system(size: numberSize * 0.75, weight: .bold, design: .rounded))
        }
    }

    private var subtitle: String {
        journey.daysSinceApproval == nil ? journey.medicine : "Days Waiting • \(journey.medicine)"
    }

    private var approval: String {
        guard journey.isApprovedInEurope, let date = journey.euApproval else { return "Not Yet" }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }

    private func fact(_ value: String, unit: String? = nil, label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title2.bold())
                if let unit {
                    Text(unit)
                        .font(.headline)
                }
            }
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .accessibilityElement(children: .combine)
    }
}
