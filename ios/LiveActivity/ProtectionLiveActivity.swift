import ActivityKit
import SwiftUI
import WidgetKit

/// The protection in the Dynamic Island: a quiet shield while it checks,
/// expanding over the page with a warning when a seller isn't on the Ministry of Health's list.
struct ProtectionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ProtectionAttributes.self) { context in
            ProtectionBanner(state: context.state)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    StatusSymbol(status: state.status)
                        .font(.title)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(state.title)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        if let seller = state.seller {
                            Text(seller)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        Text(state.detail)
                        if state.status.isWarning {
                            Text(CareAdvice.text)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                StatusSymbol(status: state.status)
            } compactTrailing: {
                if state.status.isWarning {
                    Text(state.status.shortTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(state.status.tint)
                }
            } minimal: {
                StatusSymbol(status: state.status)
            }
            .keylineTint(state.status.tint)
        }
    }
}

#Preview("Dynamic Island", as: .dynamicIsland(.expanded), using: ProtectionAttributes()) {
    ProtectionLiveActivity()
} contentStates: {
    ProtectionAttributes.ContentState(status: .watching, title: ProtectionStatus.watching.title, detail: ProtectionActivity.watchingDetail)
    ProtectionAttributes.ContentState(
        status: .illegal,
        title: "Illegal Sale in Italy",
        seller: "pillole-veloci.example",
        detail: "This medicine needs a prescription, so no one can sell it online in Italy."
    )
}
