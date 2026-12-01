import Foundation

/// Whether medicines authorised in Europe have the illness among their indications, how many are sold in Italy and
/// how many the national health service pays for (class A or H), from EMA's and AIFA's open data.
/// Counts only: a medicine is never named, suggested or compared.
nonisolated enum Treatments {
    private nonisolated struct File: Decodable {
        let medicinali: [[Cell]]
    }

    private nonisolated enum Cell: Decodable {
        case text(String)
        case number(Int)

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let number = try? container.decode(Int.self) {
                self = .number(number)
            } else {
                self = .text(try container.decode(String.self))
            }
        }
    }

    /// Each medicine's indications, whether it's sold in Italy, and whether the health service pays for it.
    private static let medicines: [(indications: String, isInItaly: Bool, isPaid: Bool)] = {
        guard let url = Bundle.main.url(forResource: "trattamenti", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else { return [] }
        return file.medicinali.compactMap { row in
            guard row.count == 4, case .text(let indications) = row[0], case .number(let italy) = row[2], case .number(let paid) = row[3] else { return nil }
            return (indications, italy == 1, paid == 1)
        }
    }()

    static func count(_ term: String) -> (europe: Int, italy: Int, paid: Int) {
        let key = " " + term.lowercased()
            .replacingOccurrences(of: "[^a-z0-9]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces) + " "
        guard key.count > 4 else { return (0, 0, 0) }
        let found = medicines.filter { $0.indications.contains(key) }
        return (found.count, found.filter(\.isInItaly).count, found.filter(\.isPaid).count)
    }

    /// The lines of the Authorised Treatments section.
    static func lines(english: String?, illness: String) -> [String] {
        guard let english, !english.isEmpty else {
            return ["To count the authorised treatments, FarmaCure needs the illness's medical name: ask your doctor for it."]
        }
        let found = count(english)
        guard found.europe > 0 else {
            return ["In Europe, no authorised medicine has «\(illness)» among its indications. With your doctor you can look at the other routes the law provides: clinical trials, compassionate use and law 648."]
        }
        return [
            "In Europe, \(found.europe) authorised \(found.europe == 1 ? "medicine has" : "medicines have") «\(illness)» among their indications.",
            "In Italy, \(found.italy) \(found.italy == 1 ? "is" : "are") sold, and the health service pays for \(found.paid) (class A or H).",
        ]
    }
}
