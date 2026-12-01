import SwiftUI

/// A threat in the history: what's wrong, on which site, and when.
struct ThreatRow: View {
    let alert: ProtectionAlert
    /// In a day's section the day is already shown, so the row shows only the time.
    var showsTimeOnly = false

    @ScaledMetric(relativeTo: .headline) private var iconSize = 34.0

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: alert.status.symbolName)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: iconSize, height: iconSize)
                .background(alert.status.tint.gradient, in: .rect(cornerRadius: iconSize / 4))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(alert.shortTitle)
                    .font(.headline)
                Text(alert.seller ?? String(localized: "Ad on screen"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .truncationMode(.middle)
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            Text(time)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var time: String {
        let calendar = Calendar.current
        if showsTimeOnly || calendar.isDateInToday(alert.date) {
            return alert.date.formatted(date: .omitted, time: .shortened)
        }
        if calendar.isDateInYesterday(alert.date) {
            return String(localized: "Yesterday")
        }
        return alert.date.formatted(.dateTime.month(.abbreviated).day())
    }
}
