import SwiftUI

/// One official stop: a check when it's done, a dot where the medicine waits now.
struct StopRow: View {
    let stop: JourneyStop
    let status: JourneyStop.Status

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: symbolName)
                .font(.title3)
                .foregroundStyle(status == .upcoming ? Color.secondary : Color.accentColor)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(stop.title)
                        .font(.headline)
                    if status == .current {
                        Text("Now")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.accentColor, in: .capsule)
                    }
                }
                Text(stop.detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityValue(accessibilityStatus)
    }

    private var symbolName: String {
        switch status {
        case .done: "checkmark.circle.fill"
        case .current: "circle.inset.filled"
        case .upcoming: "circle"
        }
    }

    private var accessibilityStatus: Text {
        switch status {
        case .done: Text("Done")
        case .current: Text("Now")
        case .upcoming: Text("Coming Up")
        }
    }
}
