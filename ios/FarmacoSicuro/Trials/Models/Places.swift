import Foundation

/// Italian towns' points, from the Ministry of Health's register, and countries' centres, to place a registry's sites.
nonisolated final class Places: Sendable {
    nonisolated struct Point: Sendable {
        let name: String
        let latitude: Double
        let longitude: Double
    }

    static let shared = Places()

    /// By normalised Italian name.
    let towns: [String: Point]
    /// By English name, as the registries write them.
    let countries: [String: Point]

    private init() {
        guard let url = Bundle.main.url(forResource: "luoghi", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            towns = [:]
            countries = [:]
            return
        }
        func points(_ key: String) -> [String: Point] {
            var points: [String: Point] = [:]
            for (name, value) in json[key] as? [String: [Any]] ?? [:] {
                if value.count == 3, let shown = value[0] as? String,
                   let latitude = (value[1] as? NSNumber)?.doubleValue, let longitude = (value[2] as? NSNumber)?.doubleValue {
                    points[name] = Point(name: shown, latitude: latitude, longitude: longitude)
                }
            }
            return points
        }
        towns = points("comuni")
        countries = points("paesi")
    }

    /// «Milano (MI)», «ROMA», «San Giovanni Rotondo FG» → the town in the register, or nil.
    func italianTown(_ city: String) -> Point? {
        let words = ItalianText.normalize(city).split(separator: " ").map(String.init)
        let withoutProvince = words.count > 1 && words.last?.count == 2 ? Array(words.dropLast()) : words
        for candidate in [words, withoutProvince] {
            var length = candidate.count
            while length >= 1 {
                let name = candidate.prefix(length).joined(separator: " ")
                if name.count >= 4, let town = towns[name] { return town }
                length -= 1
            }
        }
        return nil
    }
}
