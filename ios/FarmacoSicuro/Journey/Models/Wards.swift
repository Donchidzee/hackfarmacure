import Foundation

/// Where care is in Italy, from the Ministry of Health's open data on hospital beds by ward: for each specialty and
/// region, how many hospitals have that ward and in which towns. No hospital and no treatment is ever named.
nonisolated struct Wards: Decodable, Sendable {
    nonisolated struct InRegion: Decodable, Sendable {
        let ospedali: Int
        let comuni: [String: Int]
    }

    nonisolated struct Specialty: Decodable, Sendable {
        let nome: String
        let regioni: [String: InRegion]
    }

    let discipline: [String: Specialty]

    static let shared: Wards? = {
        guard let url = Bundle.main.url(forResource: "reparti", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Wards.self, from: data)
    }()

    /// The first rule with a keyword in the illness's name wins: the rules go from the most specific to the most general.
    static func codes(for illness: String, rules: [RegolaSpecialita]) -> [String] {
        let name = ItalianText.normalize(illness)
        return Array((rules.first { $0.parole.contains { name.contains($0) } }?.codici ?? []).prefix(3))
    }

    /// The lines of the Where Care Is section.
    func lines(illness: String, region: ItalianRegion?, rules: [RegolaSpecialita]) -> [String] {
        let codes = Self.codes(for: illness, rules: rules).filter { discipline[$0] != nil }
        guard !codes.isEmpty else {
            return ["Not sure yet which ward looks after it: ask your doctor."]
        }
        let names = codes.compactMap { discipline[$0]?.nome }
        var lines = ["It's usually looked after by \(names.formatted(.list(type: .and))) wards."]
        for code in codes {
            guard let specialty = discipline[code] else { continue }
            let name = specialty.nome.prefix(1).uppercased() + specialty.nome.dropFirst()
            let total = specialty.regioni.values.reduce(0) { $0 + $1.ospedali }
            guard let region else {
                lines.append("\(name): \(Self.hospitals(total)) in Italy.")
                continue
            }
            if let here = specialty.regioni[region.name], here.ospedali > 0 {
                let towns = here.comuni.sorted { $0.value > $1.value }.prefix(3).map(\.key)
                lines.append("\(name): \(Self.hospitals(here.ospedali)) in \(region.name), in \(towns.formatted(.list(type: .and))). \(Self.hospitals(total)) in Italy.")
            } else {
                let nearest = ItalianRegion.all
                    .filter { (specialty.regioni[$0.name]?.ospedali ?? 0) > 0 }
                    .sorted {
                        RegistrySearch.distance(region.latitude, region.longitude, $0.latitude, $0.longitude)
                            < RegistrySearch.distance(region.latitude, region.longitude, $1.latitude, $1.longitude)
                    }
                    .prefix(2)
                    .map { "\($0.name) (\(specialty.regioni[$0.name]?.ospedali ?? 0))" }
                lines.append("\(name): none in \(region.name). The nearest: \(nearest.formatted(.list(type: .and))).")
            }
        }
        if region == nil {
            lines.append("Add your region to see the nearest ones.")
        }
        return lines
    }

    private static func hospitals(_ count: Int) -> String {
        count == 1 ? "1 hospital" : "\(count) hospitals"
    }
}
