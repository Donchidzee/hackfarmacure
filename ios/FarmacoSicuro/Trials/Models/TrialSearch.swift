import CoreLocation
import Foundation

/// A study at one place: its code and registry, status, phase, condition, ages and start.
/// Never a title, a sponsor, a product or a hospital, and never whether it suits a person: that's the doctor's call.
nonisolated struct TrialStudy: Identifiable, Hashable, Sendable {
    let code: String
    /// «CTIS» or «ClinicalTrials.gov».
    let registry: String
    let status: String
    let isRecruiting: Bool
    let phase: String
    let condition: String
    let ages: String
    let start: String

    var id: String { registry + code }
}

/// A town with studies, or a whole country when the registry doesn't say which town.
nonisolated struct TrialPlace: Identifiable, Sendable {
    let id: String
    let name: String
    /// In English, as the registries write it.
    let country: String
    let latitude: Double
    let longitude: Double
    let isWholeCountry: Bool
    var studies: [TrialStudy]

    var isRecruiting: Bool { studies.contains(where: \.isRecruiting) }
    var isInItaly: Bool { country == "Italy" }
    var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
    var title: String { isWholeCountry ? country : "\(name), \(country)" }
}

nonisolated struct TrialResult: Sendable {
    var places: [TrialPlace] = []
    var studies = 0
    var sites = 0
    /// Registries that didn't answer: 2 means neither did.
    var failures = 0

    var studiesInItaly: Int {
        Set(places.filter(\.isInItaly).flatMap { $0.studies.map(\.id) }).count
    }
}

/// Where an illness is studied, after the EMA's trial map, from two official public registries asked live with the
/// illness's English name only: CTIS, every trial authorised in the EU, and ClinicalTrials.gov, worldwide.
/// The same algorithms as Claudia's Node tests and Android app.
nonisolated enum TrialSearch {
    private static let statuses = [
        "ctis2": "Authorised, Not Started Yet",
        "ctis3": "Started, Not Recruiting Yet",
        "ctis4": "Recruiting",
        "ctis5": "No Longer Recruiting",
        "RECRUITING": "Recruiting",
        "NOT_YET_RECRUITING": "Not Recruiting Yet",
        "ACTIVE_NOT_RECRUITING": "No Longer Recruiting",
        "ENROLLING_BY_INVITATION": "By Invitation of the Study's Doctors",
    ]

    private static let phases = [
        "1": "Phase 1: first tests in people, for safety",
        "2": "Phase 2: whether it works, in a larger group",
        "3": "Phase 3: compared with today's treatments, in many people",
        "4": "Phase 4: after approval, to follow it over time",
        "1-2": "Phases 1 and 2: first tests and first results",
        "2-3": "Phases 2 and 3: whether it works, and how it compares",
        "other": "No phase, such as an observational study",
    ]

    /// Both registries, each on its own: when one doesn't answer, the other is still shown.
    @concurrent
    static func search(_ term: String, onlyRecruiting: Bool, genericWords: [String]) async -> TrialResult {
        async let europe = ctis(term, onlyRecruiting: onlyRecruiting, genericWords: genericWords)
        async let world = clinicalTrials(term, onlyRecruiting: onlyRecruiting, genericWords: genericWords)
        let parts = await [europe, world]
        var byKey: [String: TrialPlace] = [:]
        var result = TrialResult()
        var codes = Set<String>()
        for part in parts {
            guard let (places, sites) = part else {
                result.failures += 1
                continue
            }
            result.sites += sites
            for place in places {
                codes.formUnion(place.studies.map(\.id))
                if var known = byKey[place.id] {
                    known.studies += place.studies.filter { study in !known.studies.contains { $0.id == study.id } }
                    byKey[place.id] = known
                } else {
                    byKey[place.id] = place
                }
            }
        }
        result.places = Array(byKey.values)
        result.studies = codes.count
        return result
    }

    /// «Therapeutic confirmatory (Phase III)», «PHASE2,PHASE3» → "3", "2-3".
    static func phaseKey(_ text: String) -> String {
        let upper = text.uppercased()
        func has(_ pattern: String) -> Bool { upper.range(of: pattern, options: .regularExpression) != nil }
        if has(#"PHASE ?I AND PHASE ?II\b(?! AND)|PHASE1.*PHASE2|PHASE ?I/II\b"#) { return "1-2" }
        if has(#"PHASE ?II AND PHASE ?III|PHASE2.*PHASE3|PHASE ?II/III"#) { return "2-3" }
        if has(#"PHASE ?IV\b|PHASE4"#) { return "4" }
        if has(#"PHASE ?III\b|PHASE3"#) { return "3" }
        if has(#"PHASE ?II\b|PHASE2"#) { return "2" }
        if has(#"PHASE ?I\b|PHASE1"#) { return "1" }
        return "other"
    }

    /// CTIS searches the words of its own condition text, so when the full term finds nothing each specific word is
    /// tried: at least five letters, and not a generic word like «disease».
    static func specificWords(_ term: String, genericWords: [String]) -> [String] {
        term.lowercased()
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
            .filter { $0.count >= 5 && !genericWords.contains($0) }
    }

    /// A ClinicalTrials.gov study counts only if its conditions or keywords name the illness: the registry's
    /// synonyms reach further. A term with no specific word keeps every study.
    static func isRelevant(_ term: String, _ conditions: [String], genericWords: [String]) -> Bool {
        let words = specificWords(term, genericWords: genericWords)
        if words.isEmpty { return true }
        let text = conditions.joined(separator: " ").lowercased()
        return words.contains { text.contains($0) }
    }

    private static func shortened(_ text: String, to length: Int = 120) -> String {
        let trimmed = text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        return trimmed.count > length ? String(trimmed.prefix(length - 1)) + "…" : trimmed
    }

    private static func json(_ url: URL, body: [String: Any]? = nil) async throws -> Any {
        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        if let body {
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONSerialization.jsonObject(with: data)
    }

    /// CTIS gives each trial's countries with their number of sites; one more call per trial in Italy gives the
    /// towns. Outside Italy, sites are grouped by country, like the EMA map's «View sites by: Country».
    @concurrent
    private static func ctis(_ term: String, onlyRecruiting: Bool, genericWords: [String]) async -> ([TrialPlace], Int)? {
        guard let url = URL(string: "https://euclinicaltrials.eu/ctis-public-api/search") else { return nil }
        func trials(matching words: String) async -> [[String: Any]]? {
            let body: [String: Any] = [
                "pagination": ["page": 1, "size": 100],
                "sort": ["property": "decisionDate", "direction": "DESC"],
                "searchCriteria": ["medicalCondition": words, "status": onlyRecruiting ? [4] : [2, 3, 4, 5]],
            ]
            return (try? await json(url, body: body) as? [String: Any])?["data"] as? [[String: Any]]
        }
        guard var found = await trials(matching: term) else { return nil }
        if found.isEmpty {
            var seen = Set<String>()
            for word in specificWords(term, genericWords: genericWords) {
                for trial in await trials(matching: word) ?? [] where seen.insert(trial["ctNumber"] as? String ?? "").inserted {
                    found.append(trial)
                }
            }
        }

        let places = Places.shared
        var byKey: [String: TrialPlace] = [:]
        var sites = 0
        var inItaly: [TrialStudy] = []
        for trial in found {
            guard let code = trial["ctNumber"] as? String else { continue }
            let statusCode = (trial["ctStatus"] as? NSNumber)?.intValue ?? 0
            let study = TrialStudy(
                code: code,
                registry: "CTIS",
                status: statuses["ctis\(statusCode)"] ?? "",
                isRecruiting: statusCode == 4,
                phase: phases[phaseKey(trial["trialPhase"] as? String ?? "")] ?? "",
                condition: shortened(trial["conditions"] as? String ?? ""),
                ages: trial["ageGroup"] as? String ?? "",
                start: trial["startDateEU"] as? String ?? ""
            )
            for entry in trial["trialCountries"] as? [String] ?? [] {
                let parts = entry.split(separator: ":")
                let country = String(parts.first ?? "")
                let count = parts.count > 1 ? Int(parts[1]) ?? 1 : 1
                if country == "Italy" {
                    inItaly.append(study)
                    continue
                }
                guard let point = places.countries[country] else { continue }
                sites += count
                let key = "country|\(country)"
                byKey[key, default: TrialPlace(id: key, name: country, country: country, latitude: point.latitude, longitude: point.longitude, isWholeCountry: true, studies: [])]
                    .studies.append(study)
            }
        }

        // Italy: the towns of each trial's Italian sites, at most 25 trials, in parallel.
        let towns: [(TrialStudy, [String])] = await withTaskGroup(of: (TrialStudy, [String]).self) { group in
            for study in inItaly.prefix(25) {
                group.addTask {
                    guard let url = URL(string: "https://euclinicaltrials.eu/ctis-public-api/retrieve/\(study.code)"),
                          let details = try? await json(url) as? [String: Any] else { return (study, []) }
                    let parts = ((details["authorizedApplication"] as? [String: Any])?["authorizedPartsII"] as? [[String: Any]]) ?? []
                    let italianSites = parts
                        .filter { (($0["mscInfo"] as? [String: Any])?["countryName"] as? String) == "Italy" }
                        .flatMap { $0["trialSites"] as? [[String: Any]] ?? [] }
                    let cities = italianSites.compactMap {
                        (($0["organisationAddressInfo"] as? [String: Any])?["address"] as? [String: Any])?["city"] as? String
                    }
                    return (study, cities)
                }
            }
            var all: [(TrialStudy, [String])] = []
            for await town in group {
                all.append(town)
            }
            return all
        }
        let italy = places.countries["Italy"] ?? Places.Point(name: "Italia", latitude: 41.9, longitude: 12.5)
        for (study, cities) in towns {
            let points: [Places.Point?] = cities.isEmpty ? [nil] : cities.map { places.italianTown($0) }
            for point in points {
                sites += 1
                let key = point.map { "Italy|" + ItalianText.normalize($0.name) } ?? "country|Italy"
                let shown = point ?? italy
                byKey[key, default: TrialPlace(id: key, name: point?.name ?? "Italy", country: "Italy", latitude: shown.latitude, longitude: shown.longitude, isWholeCountry: point == nil, studies: [])]
                    .studies.append(study)
            }
        }
        let unique = byKey.values.map { place -> TrialPlace in
            var place = place
            place.studies = Array(Set(place.studies)).sorted { $0.code > $1.code }
            return place
        }
        return (unique, sites)
    }

    /// ClinicalTrials.gov gives every site with its point. In Italy the town is matched to the register, so CTIS's
    /// «Roma» and this registry's «Rome» are one dot.
    @concurrent
    private static func clinicalTrials(_ term: String, onlyRecruiting: Bool, genericWords: [String]) async -> ([TrialPlace], Int)? {
        var components = URLComponents(string: "https://clinicaltrials.gov/api/v2/studies")
        let statuses = onlyRecruiting ? "RECRUITING|NOT_YET_RECRUITING" : "RECRUITING|NOT_YET_RECRUITING|ACTIVE_NOT_RECRUITING|ENROLLING_BY_INVITATION"
        components?.queryItems = [
            URLQueryItem(name: "query.cond", value: term),
            URLQueryItem(name: "filter.overallStatus", value: statuses),
            URLQueryItem(name: "pageSize", value: "200"),
            URLQueryItem(name: "fields", value: "NCTId,OverallStatus,Phase,Condition,Keyword,MinimumAge,MaximumAge,StartDate,LocationCountry,LocationCity,LocationStatus,LocationGeoPoint"),
        ]
        guard let url = components?.url, let response = try? await json(url) as? [String: Any] else { return nil }
        let places = Places.shared
        var byKey: [String: TrialPlace] = [:]
        var sites = 0
        for study in response["studies"] as? [[String: Any]] ?? [] {
            let section = study["protocolSection"] as? [String: Any] ?? [:]
            guard let code = (section["identificationModule"] as? [String: Any])?["nctId"] as? String else { continue }
            let phaseText = ((section["designModule"] as? [String: Any])?["phases"] as? [String] ?? []).joined(separator: ",")
            let conditionsModule = section["conditionsModule"] as? [String: Any] ?? [:]
            let conditions = conditionsModule["conditions"] as? [String] ?? []
            guard isRelevant(term, conditions + (conditionsModule["keywords"] as? [String] ?? []), genericWords: genericWords) else { continue }
            let eligibility = section["eligibilityModule"] as? [String: Any] ?? [:]
            let start = ((section["statusModule"] as? [String: Any])?["startDateStruct"] as? [String: Any])?["date"] as? String ?? ""
            let ages = ageRange(minimum: eligibility["minimumAge"] as? String, maximum: eligibility["maximumAge"] as? String)
            for location in (section["contactsLocationsModule"] as? [String: Any])?["locations"] as? [[String: Any]] ?? [] {
                let siteStatus = location["status"] as? String ?? ""
                if onlyRecruiting, siteStatus != "RECRUITING", siteStatus != "NOT_YET_RECRUITING" { continue }
                guard let point = location["geoPoint"] as? [String: Any],
                      let latitude = point["lat"] as? Double, let longitude = point["lon"] as? Double else { continue }
                let country = location["country"] as? String ?? ""
                let city = location["city"] as? String ?? ""
                var name = city
                var placeLatitude = latitude
                var placeLongitude = longitude
                if country == "Italy", let town = places.italianTown(RegistrySearch.italianCities[city] ?? city) {
                    name = town.name
                    placeLatitude = town.latitude
                    placeLongitude = town.longitude
                }
                let key = country + "|" + ItalianText.normalize(name)
                let trialStudy = TrialStudy(
                    code: code,
                    registry: "ClinicalTrials.gov",
                    status: Self.statuses[siteStatus] ?? siteStatus,
                    isRecruiting: siteStatus == "RECRUITING",
                    phase: phases[phaseKey(phaseText)] ?? "",
                    condition: shortened(conditions.joined(separator: ", ")),
                    ages: ages,
                    start: start
                )
                sites += 1
                var place = byKey[key] ?? TrialPlace(id: key, name: name, country: country, latitude: placeLatitude, longitude: placeLongitude, isWholeCountry: false, studies: [])
                if !place.studies.contains(trialStudy) { place.studies.append(trialStudy) }
                byKey[key] = place
            }
        }
        return (Array(byKey.values), sites)
    }

    /// «18 Years» and «65 Years» → «18 to 65 years».
    private static func ageRange(minimum: String?, maximum: String?) -> String {
        let minimum = minimum?.replacingOccurrences(of: " Years", with: "")
        let maximum = maximum?.replacingOccurrences(of: " Years", with: "")
        switch (minimum, maximum) {
        case let (minimum?, maximum?): return "\(minimum) to \(maximum) years"
        case let (minimum?, nil): return "\(minimum) years and older"
        case let (nil, maximum?): return "Up to \(maximum) years"
        case (nil, nil): return ""
        }
    }
}
