import Foundation

/// How close the studies are, from the trial map's own result, so the map and the treatment's details always agree:
/// studies only in France and the USA are «in Europe», never «in Italy». Never whether a study suits the person.
nonisolated struct WhereStudied: Equatable, Sendable {
    enum Level: Int, CaseIterable, Sendable {
        case none, world, europe, italy, nearYou

        var title: String {
            switch self {
            case .none: "No Open Studies"
            case .world: "Studied Around the World"
            case .europe: "Studied in Europe"
            case .italy: "Studied in Italy"
            case .nearYou: "Studied Near You"
            }
        }

        var shortTitle: String {
            switch self {
            case .none: ""
            case .world: "World"
            case .europe: "Europe"
            case .italy: "Italy"
            case .nearYou: "Near You"
            }
        }
    }

    let level: Level
    let detail: String
    let count: String

    init(_ result: TrialResult, illness: String, region: ItalianRegion?, limitKm: Int?, europe: [String]) {
        let europe = Set(europe)
        let italy = result.places.filter(\.isInItaly)
        let towns = italy.filter { !$0.isWholeCountry }
        var level = Level.none
        var detail = "Today the official registries have no open studies on «\(illness)»."
        if !italy.isEmpty {
            level = .italy
            let busiest = towns.sorted { $0.studies.count > $1.studies.count }.prefix(3).map(\.name)
            detail = "There are open studies in Italy: \(busiest.isEmpty ? "Italy" : busiest.formatted(.list(type: .and)))."
            // Only real towns: a whole-country dot, whose town is unknown, is never near anyone.
            if let region, let limitKm,
               let nearest = towns.map({ ($0, RegistrySearch.distance(region.latitude, region.longitude, $0.latitude, $0.longitude)) }).min(by: { $0.1 < $1.1 }),
               nearest.1 <= limitKm {
                level = .nearYou
                detail = nearest.1 < 10
                    ? "There's an open study in your area, in \(nearest.0.name)."
                    : "There's an open study near you: \(nearest.0.name), about \(nearest.1) km away."
            }
        } else if !result.places.isEmpty {
            var studiesByCountry: [String: Int] = [:]
            for place in result.places {
                studiesByCountry[place.country, default: 0] += place.studies.count
            }
            let countries = studiesByCountry.sorted { $0.value > $1.value }.map(\.key)
            let inEurope = countries.filter(europe.contains)
            level = inEurope.isEmpty ? .world : .europe
            let shown = Array((inEurope.isEmpty ? countries : inEurope).prefix(4)).formatted(.list(type: .and))
            detail = inEurope.isEmpty
                ? "There are open studies outside Europe: \(shown). None in Europe for now."
                : "There are open studies in Europe: \(shown). None in Italy for now."
        }
        self.level = level
        self.detail = detail
        count = "In the official registries: \(result.studies.formatted()) open studies, \(result.sites.formatted()) sites."
    }
}
