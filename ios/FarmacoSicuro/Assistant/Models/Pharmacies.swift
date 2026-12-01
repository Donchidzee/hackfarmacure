import CoreLocation
import Foundation

/// A pharmacy from the Ministry of Health's register: only «Farmacia» and the address, never a name or a ranking.
nonisolated struct FoundPharmacy: Identifiable, Hashable, Sendable {
    let id = UUID()
    let address: String
    let town: String
    /// 0 when the register has no reliable point: then there is no distance, and the map searches the address.
    let latitude: Double
    let longitude: Double
    let kilometres: Double?

    var mapURL: URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = latitude != 0
            ? [URLQueryItem(name: "ll", value: "\(latitude),\(longitude)"), URLQueryItem(name: "q", value: "Farmacia")]
            : [URLQueryItem(name: "q", value: "Farmacia, \(address), \(town)")]
        return components?.url
    }
}

/// A pharmacy question, understood from its words, then by the on-device model if it's there.
nonisolated struct PharmacyRequest: Equatable, Sendable {
    var town: String?
    /// A place that isn't an Italian town, such as a neighbourhood: the answer says so.
    var writtenPlace: String?
    var isOnFoot = false
}

/// The Ministry of Health's register of pharmacies (open data), searched on the iPhone.
nonisolated final class PharmacyList: Sendable {
    static let shared = PharmacyList()

    let towns: [String]
    private let rows: [(address: String, town: Int, latitude: Double, longitude: Double)]
    private let townIndex: [String: Int]

    private init() {
        guard let url = Bundle.main.url(forResource: "farmacie", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            towns = []
            rows = []
            townIndex = [:]
            return
        }
        let towns = json["comuni"] as? [String] ?? []
        self.towns = towns
        rows = (json["farmacie"] as? [[Any]] ?? []).compactMap { row in
            guard row.count == 4, let address = row[0] as? String, let town = (row[1] as? NSNumber)?.intValue else { return nil }
            return (address, town, (row[2] as? NSNumber)?.doubleValue ?? 0, (row[3] as? NSNumber)?.doubleValue ?? 0)
        }
        var index: [String: Int] = [:]
        for (position, town) in towns.enumerated() {
            index[ItalianText.normalize(town)] = position
        }
        townIndex = index
    }

    /// The town in a question: after «a», «in», «vicino»…, the longest run of up to five words that is a town in the
    /// register and not a common word.
    func town(in question: String, texts: FarmacieTesti) -> String? {
        let words = ItalianText.normalize(question).split(separator: " ").map(String.init)
        for start in words.indices where texts.preposizioni.contains(words[start]) {
            var length = min(5, words.count - start - 1)
            while length >= 1 {
                let name = words[(start + 1)...(start + length)].joined(separator: " ")
                if let position = townIndex[name], !texts.nonComuni.contains(name) { return towns[position] }
                length -= 1
            }
        }
        return nil
    }

    /// A town as the on-device model wrote it, if it's in the register.
    func town(named name: String, texts: FarmacieTesti) -> String? {
        let normalized = ItalianText.normalize(name)
        if let position = townIndex[normalized] { return towns[position] }
        return town(in: "a " + normalized, texts: texts)
    }

    /// The pharmacies with a reliable point within `radius` kilometres, nearest first.
    func near(_ location: CLLocationCoordinate2D, radius: Double) -> [FoundPharmacy] {
        rows.filter { $0.latitude != 0 }
            .map { pharmacy($0, from: location) }
            .filter { ($0.kilometres ?? .infinity) <= radius }
            .sorted { ($0.kilometres ?? .infinity) < ($1.kilometres ?? .infinity) }
    }

    /// Every pharmacy in a town: nearest first when the location is known, otherwise in the register's order.
    func inTown(_ name: String, from location: CLLocationCoordinate2D?) -> [FoundPharmacy] {
        guard let position = towns.firstIndex(of: name) else { return [] }
        let all = rows.filter { $0.town == position }.map { pharmacy($0, from: location) }
        return location == nil ? all : all.sorted { ($0.kilometres ?? .infinity) < ($1.kilometres ?? .infinity) }
    }

    private func pharmacy(_ row: (address: String, town: Int, latitude: Double, longitude: Double), from location: CLLocationCoordinate2D?) -> FoundPharmacy {
        var kilometres: Double?
        if let location, row.latitude != 0 {
            kilometres = Pharmacies.kilometres(location.latitude, location.longitude, row.latitude, row.longitude)
        }
        return FoundPharmacy(address: row.address, town: towns[row.town], latitude: row.latitude, longitude: row.longitude, kilometres: kilometres)
    }
}

/// «Dov'è la farmacia più vicina?», answered in Italian with the same algorithm as Claudia's Android app: sorted by
/// distance only, never which pharmacy is better or where to buy a medicine, always the pharmacist and 112.
nonisolated enum Pharmacies {
    static func request(_ question: String, texts: FarmacieTesti, list: PharmacyList = .shared) -> PharmacyRequest {
        PharmacyRequest(
            town: list.town(in: question, texts: texts),
            isOnFoot: ItalianText.normalize(question).range(of: texts.aPiediSchema, options: .regularExpression) != nil
        )
    }

    static func kilometres(_ latitude1: Double, _ longitude1: Double, _ latitude2: Double, _ longitude2: Double) -> Double {
        let radians = Double.pi / 180
        let x = pow(sin((latitude2 - latitude1) * radians / 2), 2)
            + cos(latitude1 * radians) * cos(latitude2 * radians) * pow(sin((longitude2 - longitude1) * radians / 2), 2)
        return 12742 * asin(sqrt(x))
    }

    /// «350 metri», «1,4 km», «12 km».
    static func distance(_ kilometres: Double) -> String {
        if kilometres < 1 { return "\(max(50, Int((kilometres * 1000 / 50).rounded()) * 50)) metri" }
        if kilometres < 10 { return String(format: "%.1f km", kilometres).replacingOccurrences(of: ".", with: ",") }
        return "\(Int(kilometres.rounded())) km"
    }

    /// Walking at 4.5 km/h, with a quarter more for streets that are never straight.
    static func minutes(_ kilometres: Double) -> Int {
        max(1, Int((kilometres * 1.25 / 4.5 * 60).rounded()))
    }

    static func walk(_ kilometres: Double, texts: FarmacieTesti) -> String {
        kilometres <= texts.aPiediKm ? texts.tempo.replacingOccurrences(of: "{minuti}", with: "\(minutes(kilometres))") : ""
    }

    /// The answer, with up to `quante` pharmacies, the closing words and the source.
    static func answer(_ request: PharmacyRequest, location: CLLocationCoordinate2D?, texts: FarmacieTesti, list: PharmacyList = .shared) -> AssistantMessage {
        func fill(_ template: String, _ values: [String: String]) -> String {
            values.reduce(template) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
        }
        var text: String
        var pharmacies: [FoundPharmacy] = []
        var action: AssistantMessage.Action?
        if let town = request.town {
            let all = list.inTown(town, from: location)
            pharmacies = Array(all.prefix(texts.quante))
            if location != nil, let nearest = all.first?.kilometres {
                text = fill(texts.comuneVicine, ["comune": town, "totale": "\(all.count)", "n": "\(pharmacies.count)",
                                                 "distanza": distance(nearest), "tempo": walk(nearest, texts: texts)])
            } else {
                text = fill(texts.comune, ["comune": town, "totale": "\(all.count)", "n": "\(pharmacies.count)"])
                action = .useLocation
            }
        } else if let place = request.writtenPlace, !place.trimmingCharacters(in: .whitespaces).isEmpty, location == nil {
            text = fill(texts.luogoNonTrovato, ["luogo": place])
            action = .useLocation
        } else if let location {
            let all = list.near(location, radius: texts.raggioKm)
            if let nearest = all.first?.kilometres {
                let walkable = all.filter { ($0.kilometres ?? .infinity) <= texts.aPiediKm }
                if request.isOnFoot, !walkable.isEmpty {
                    pharmacies = Array(walkable.prefix(texts.quante))
                    text = fill(texts.vicineAPiedi, ["totale": "\(walkable.count)", "distanza": distance(nearest), "tempo": walk(nearest, texts: texts)])
                } else if request.isOnFoot {
                    pharmacies = Array(all.prefix(texts.quante))
                    text = fill(texts.lontaneAPiedi, ["distanza": distance(nearest), "n": "\(pharmacies.count)"])
                } else {
                    pharmacies = Array(all.prefix(texts.quante))
                    text = fill(texts.vicine, ["distanza": distance(nearest), "tempo": walk(nearest, texts: texts), "n": "\(pharmacies.count)"])
                }
            } else {
                text = texts.nessunaVicina
            }
        } else {
            text = texts.chiediLuogo
            action = .useLocation
        }
        var message = AssistantMessage(isFromPerson: false, text: text + "\n\n" + texts.chiusura, source: texts.fonte, action: action)
        message.pharmacies = pharmacies
        message.pharmacyRequest = request
        if location != nil { message.note = texts.privacy }
        return message
    }
}

/// The person's location, asked only when they tap Use My Location, and used on the iPhone only.
final class LocationReader: NSObject, CLLocationManagerDelegate {
    static let shared = LocationReader()

    private let manager = CLLocationManager()
    private var permissionWaiter: CheckedContinuation<Bool, Never>?
    private var locationWaiter: CheckedContinuation<CLLocationCoordinate2D?, Never>?

    override private init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var isAllowed: Bool {
        [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus)
    }

    /// The system asks once; true if the person allows it.
    func requestPermission() async -> Bool {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            return true
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                permissionWaiter = continuation
                manager.requestWhenInUseAuthorization()
            }
        default:
            return false
        }
    }

    /// One location, or nil when it isn't allowed or isn't found.
    func current() async -> CLLocationCoordinate2D? {
        guard isAllowed else { return nil }
        return await withCheckedContinuation { continuation in
            locationWaiter?.resume(returning: nil)
            locationWaiter = continuation
            manager.requestLocation()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            guard status != .notDetermined, let waiter = self.permissionWaiter else { return }
            self.permissionWaiter = nil
            waiter.resume(returning: status == .authorizedWhenInUse || status == .authorizedAlways)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let coordinate = locations.last?.coordinate
        Task { @MainActor in
            self.locationWaiter?.resume(returning: coordinate)
            self.locationWaiter = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        Task { @MainActor in
            self.locationWaiter?.resume(returning: nil)
            self.locationWaiter = nil
        }
    }
}
