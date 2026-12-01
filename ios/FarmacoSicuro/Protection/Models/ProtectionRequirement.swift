import Foundation

/// What the protection needs to warn in time.
enum ProtectionRequirement: CaseIterable, Identifiable {
    case screen
    case liveActivities
    case screenTime

    var id: Self { self }

    var title: String {
        switch self {
        case .screen: "Screen Reading"
        case .liveActivities: "Live Activities"
        case .screenTime: "Screen Time"
        }
    }

    var symbolName: String {
        switch self {
        case .screen: "iphone"
        case .liveActivities: "rectangle.topthird.inset.filled"
        case .screenTime: "hourglass"
        }
    }
}
