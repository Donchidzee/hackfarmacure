import Foundation
import Observation

/// What the person chooses to share so the treatment and the trial map are about them: no name, no symptoms,
/// no account. It stays on this iPhone; only the illness's English name goes to the public trial registries.
nonisolated struct CareDetails: Codable, Equatable, Sendable {
    enum Distance: Int, Codable, CaseIterable, Identifiable, Sendable {
        case within100km
        case within300km
        case anywhereInItaly
        case abroadToo

        var id: Self { self }

        var title: String {
            switch self {
            case .within100km: "Close to Home, Within 100 km"
            case .within300km: "Up to 300 km"
            case .anywhereInItaly: "Anywhere in Italy"
            case .abroadToo: "Abroad Too"
            }
        }

        /// How far a study can be to count as near.
        var limitKm: Int? {
            switch self {
            case .within100km: 100
            case .within300km: 300
            case .anywhereInItaly, .abroadToo: nil
            }
        }

        /// Without a region, kilometres from home mean nothing.
        var needsRegion: Bool {
            limitKm != nil
        }
    }

    /// The illness, as the person's doctor names it, in Italian.
    var illness: String?
    /// The illness's medical name in English, for the registries.
    var englishIllness: String?
    var region: String?
    var distance = Distance.within300km

    var italianRegion: ItalianRegion? {
        ItalianRegion.named(region)
    }
}

@Observable
final class CareProfile {
    private static let key = "careDetails"

    private(set) var details: CareDetails

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode(CareDetails.self, from: data) {
            details = saved
        } else {
            details = CareDetails()
        }
    }

    func save(_ details: CareDetails) {
        self.details = details
        if let data = try? JSONEncoder().encode(details) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
