import SwiftUI

/// A place with studies: blue when one looks for patients now, grey otherwise, bigger with more studies.
struct TrialDot: View {
    let place: TrialPlace

    var body: some View {
        let size = min(40, 16 + CGFloat(place.studies.count) * 2) + (place.isWholeCountry ? 8 : 0)
        ZStack {
            Circle()
                .fill(place.isRecruiting ? Color.accentColor : Color(uiColor: .systemGray))
            Circle()
                .strokeBorder(.white, lineWidth: 2)
            if place.isWholeCountry || place.studies.count > 1 {
                Text(place.studies.count, format: .number)
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.6)
                    .padding(2)
            }
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(.rect)
    }
}
