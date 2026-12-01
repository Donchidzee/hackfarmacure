import ActivityKit
import Foundation

/// The protection in the Dynamic Island: a quiet shield while it checks, a warning at the top on an illegal seller.
nonisolated enum ProtectionActivity {
    static let watchingDetail = "Checking shops and ads as you browse."

    /// Starts the Live Activity, or quiets it back to the shield. The app starts it: extensions can't.
    static func start() async {
        guard Activity<ProtectionAttributes>.activities.contains(where: { $0.activityState == .active }) else {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            _ = try? Activity.request(attributes: ProtectionAttributes(), content: watching)
            return
        }
        for activity in Activity<ProtectionAttributes>.activities {
            await activity.update(watching)
        }
    }

    /// Expands the Dynamic Island over the page, with a sound, for an illegal seller.
    static func warn(title: String, seller: String?, detail: String) async {
        let state = ProtectionAttributes.ContentState(status: .illegal, title: title, seller: seller, detail: detail)
        let alert = AlertConfiguration(title: "\(title)", body: "\(seller.map { "\($0): " } ?? "")\(detail)", sound: .default)
        for activity in Activity<ProtectionAttributes>.activities {
            await activity.update(ActivityContent(state: state, staleDate: nil), alertConfiguration: alert)
        }
    }

    static func end() async {
        for activity in Activity<ProtectionAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private static var watching: ActivityContent<ProtectionAttributes.ContentState> {
        ActivityContent(state: .init(status: .watching, title: ProtectionStatus.watching.title, detail: watchingDetail), staleDate: nil)
    }
}
