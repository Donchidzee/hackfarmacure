import Foundation

/// An Italian region and its capital's point, to say how far a centre is. Found by whole words in a question.
nonisolated struct ItalianRegion: Identifiable, Sendable {
    let name: String
    let aliases: [String]
    let latitude: Double
    let longitude: Double

    var id: String { name }

    static let all: [ItalianRegion] = [
        ItalianRegion(name: "Abruzzo", aliases: ["abruzzo", "l aquila", "pescara", "chieti", "teramo"], latitude: 42.3498, longitude: 13.3995),
        ItalianRegion(name: "Basilicata", aliases: ["basilicata", "potenza", "matera"], latitude: 40.6404, longitude: 15.8056),
        ItalianRegion(name: "Calabria", aliases: ["calabria", "catanzaro", "reggio calabria", "cosenza"], latitude: 38.9098, longitude: 16.5877),
        ItalianRegion(name: "Campania", aliases: ["campania", "napoli", "salerno", "caserta", "avellino", "benevento"], latitude: 40.8518, longitude: 14.2681),
        ItalianRegion(name: "Emilia-Romagna", aliases: ["emilia", "romagna", "bologna", "modena", "parma"], latitude: 44.4949, longitude: 11.3426),
        ItalianRegion(name: "Friuli-Venezia Giulia", aliases: ["friuli", "trieste", "udine"], latitude: 45.6495, longitude: 13.7768),
        ItalianRegion(name: "Lazio", aliases: ["lazio", "roma"], latitude: 41.9028, longitude: 12.4964),
        ItalianRegion(name: "Liguria", aliases: ["liguria", "genova"], latitude: 44.4056, longitude: 8.9463),
        ItalianRegion(name: "Lombardia", aliases: ["lombardia", "milano", "bergamo", "brescia", "pavia"], latitude: 45.4642, longitude: 9.1900),
        ItalianRegion(name: "Marche", aliases: ["marche", "ancona"], latitude: 43.6158, longitude: 13.5189),
        ItalianRegion(name: "Molise", aliases: ["molise", "campobasso"], latitude: 41.5603, longitude: 14.6627),
        ItalianRegion(name: "Piemonte", aliases: ["piemonte", "torino"], latitude: 45.0703, longitude: 7.6869),
        ItalianRegion(name: "Puglia", aliases: ["puglia", "bari", "lecce", "foggia", "taranto"], latitude: 41.1171, longitude: 16.8719),
        ItalianRegion(name: "Sardegna", aliases: ["sardegna", "cagliari", "sassari"], latitude: 39.2238, longitude: 9.1217),
        ItalianRegion(name: "Sicilia", aliases: ["sicilia", "palermo", "catania", "messina"], latitude: 38.1157, longitude: 13.3615),
        ItalianRegion(name: "Toscana", aliases: ["toscana", "firenze", "pisa", "siena"], latitude: 43.7696, longitude: 11.2558),
        ItalianRegion(name: "Trentino-Alto Adige", aliases: ["trentino", "alto adige", "trento", "bolzano"], latitude: 46.0748, longitude: 11.1217),
        ItalianRegion(name: "Umbria", aliases: ["umbria", "perugia"], latitude: 43.1107, longitude: 12.3908),
        ItalianRegion(name: "Valle d'Aosta", aliases: ["valle d aosta", "aosta"], latitude: 45.7375, longitude: 7.3154),
        ItalianRegion(name: "Veneto", aliases: ["veneto", "venezia", "verona", "padova"], latitude: 45.4408, longitude: 12.3155),
    ]

    static func named(_ name: String?) -> ItalianRegion? {
        all.first { $0.name == name }
    }

    static func find(in normalizedText: String) -> ItalianRegion? {
        all.first { region in
            region.aliases.contains { normalizedText.range(of: "\\b\($0)\\b", options: .regularExpression) != nil }
        }
    }
}

/// One open study's site, as the assistant shows it: the code, the town, the country and how far. No title, no sponsor.
nonisolated struct StudySite: Identifiable, Hashable, Sendable {
    let code: String
    let city: String
    let country: String
    let isInItaly: Bool
    let kilometres: Int?

    var id: String { code + "|" + city }
}

nonisolated struct RegistryResult: Sendable {
    let total: Int
    let studiesInItaly: Int
    /// One site per study, the nearest, Italy first.
    let sites: [StudySite]
    let countries: [(name: String, studies: Int)]
}

/// ClinicalTrials.gov's public API, one of the challenge's resources, for the assistant's «C'è una cura per…?».
/// Only the illness's English name is sent: sponsors, contacts and titles aren't even requested.
nonisolated enum RegistrySearch {
    /// The assistant answers in Italian, so countries are named in Italian.
    private static let italianCountries: [String: String] = [
        "Italy": "Italia", "United States": "Stati Uniti", "Switzerland": "Svizzera", "France": "Francia", "Germany": "Germania",
        "Spain": "Spagna", "United Kingdom": "Regno Unito", "Belgium": "Belgio", "Netherlands": "Paesi Bassi", "Austria": "Austria",
        "China": "Cina", "Canada": "Canada", "Turkey (Türkiye)": "Turchia", "Egypt": "Egitto", "Denmark": "Danimarca",
        "Sweden": "Svezia", "Poland": "Polonia", "Portugal": "Portogallo", "Greece": "Grecia", "Czechia": "Cechia",
        "Israel": "Israele", "Japan": "Giappone", "Australia": "Australia", "Brazil": "Brasile", "Norway": "Norvegia",
        "Finland": "Finlandia", "Ireland": "Irlanda", "Hungary": "Ungheria", "Romania": "Romania", "Algeria": "Algeria",
        "Korea, Republic of": "Corea del Sud", "India": "India", "Mexico": "Messico", "Slovenia": "Slovenia", "Croatia": "Croazia",
    ]

    /// The registry writes Italian towns in English, «Naples» for «Napoli».
    static let italianCities: [String: String] = [
        "Naples": "Napoli", "Rome": "Roma", "Milan": "Milano", "Turin": "Torino", "Florence": "Firenze", "Genoa": "Genova",
        "Padua": "Padova", "Venice": "Venezia", "Mantua": "Mantova", "Syracuse": "Siracusa", "Lausanne": "Losanna",
        "Geneva": "Ginevra", "Zurich": "Zurigo", "Munich": "Monaco di Baviera", "Lisbon": "Lisbona", "London": "Londra",
    ]

    /// The registry's points are sometimes wrong: for a regional capital more than 50 km off, the city's own point wins.
    private static let capitals: [String: (Double, Double)] = [
        "l aquila": (42.3498, 13.3995), "potenza": (40.6404, 15.8056), "catanzaro": (38.9098, 16.5877), "napoli": (40.8518, 14.2681),
        "bologna": (44.4949, 11.3426), "trieste": (45.6495, 13.7768), "roma": (41.9028, 12.4964), "genova": (44.4056, 8.9463),
        "milano": (45.4642, 9.19), "ancona": (43.6158, 13.5189), "campobasso": (41.5603, 14.6627), "torino": (45.0703, 7.6869),
        "bari": (41.1171, 16.8719), "cagliari": (39.2238, 9.1217), "palermo": (38.1157, 13.3615), "firenze": (43.7696, 11.2558),
        "trento": (46.0748, 11.1217), "perugia": (43.1107, 12.3908), "aosta": (45.7375, 7.3154), "venezia": (45.4408, 12.3155),
    ]

    @concurrent
    static func search(_ term: String, field: String, from origin: ItalianRegion?) async throws -> RegistryResult {
        guard var components = URLComponents(string: "https://clinicaltrials.gov/api/v2/studies") else { throw URLError(.badURL) }
        components.queryItems = [
            URLQueryItem(name: field, value: term),
            URLQueryItem(name: "filter.overallStatus", value: "RECRUITING|NOT_YET_RECRUITING"),
            URLQueryItem(name: "pageSize", value: "1000"),
            URLQueryItem(name: "countTotal", value: "true"),
            URLQueryItem(name: "fields", value: "NCTId,LocationCountry,LocationCity,LocationStatus,LocationGeoPoint"),
        ]
        guard let url = components.url else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        let studies = json["studies"] as? [[String: Any]] ?? []

        var sites: [StudySite] = []
        var studiesByCountry: [String: Set<String>] = [:]
        for study in studies {
            let protocolSection = study["protocolSection"] as? [String: Any] ?? [:]
            let code = (protocolSection["identificationModule"] as? [String: Any])?["nctId"] as? String ?? ""
            let locations = (protocolSection["contactsLocationsModule"] as? [String: Any])?["locations"] as? [[String: Any]] ?? []
            for location in locations {
                if let status = location["status"] as? String, status != "RECRUITING", status != "NOT_YET_RECRUITING" { continue }
                let country = location["country"] as? String ?? ""
                studiesByCountry[country, default: []].insert(code)
                let city = location["city"] as? String ?? ""
                let point = location["geoPoint"] as? [String: Any]
                let latitude = point?["lat"] as? Double
                let longitude = point?["lon"] as? Double
                var kilometres: Int?
                if let origin {
                    let place = country == "Italy"
                        ? coordinate(city: italianCities[city] ?? city, latitude: latitude, longitude: longitude)
                        : latitude.flatMap { latitude in longitude.map { (latitude, $0) } }
                    if let place {
                        kilometres = distance(origin.latitude, origin.longitude, place.0, place.1)
                    }
                }
                sites.append(StudySite(
                    code: code,
                    city: italianCities[city] ?? city,
                    country: italianCountries[country] ?? country,
                    isInItaly: country == "Italy",
                    kilometres: kilometres
                ))
            }
        }
        sites.sort { first, second in
            if first.isInItaly != second.isInItaly { return first.isInItaly }
            return (first.kilometres ?? .max) < (second.kilometres ?? .max)
        }
        var seen = Set<String>()
        sites = sites.filter { seen.insert($0.code).inserted }
        let countries = studiesByCountry
            .map { (name: italianCountries[$0.key] ?? $0.key, studies: $0.value.count) }
            .sorted { $0.studies > $1.studies }
        return RegistryResult(
            total: json["totalCount"] as? Int ?? studies.count,
            studiesInItaly: studiesByCountry["Italy"]?.count ?? 0,
            sites: sites,
            countries: countries
        )
    }

    private static func coordinate(city: String, latitude: Double?, longitude: Double?) -> (Double, Double)? {
        if let capital = capitals[ItalianText.normalize(city)] {
            if let latitude, let longitude, distance(latitude, longitude, capital.0, capital.1) <= 50 {
                return (latitude, longitude)
            }
            return capital
        }
        if let latitude, let longitude { return (latitude, longitude) }
        return nil
    }

    /// Kilometres between two points, along the Earth's surface.
    static func distance(_ latitude1: Double, _ longitude1: Double, _ latitude2: Double, _ longitude2: Double) -> Int {
        let p1 = latitude1 * .pi / 180
        let p2 = latitude2 * .pi / 180
        let dp = p2 - p1
        let dl = (longitude2 - longitude1) * .pi / 180
        let h = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
        return Int((2 * 6371 * asin(min(1, sqrt(h)))).rounded())
    }
}
