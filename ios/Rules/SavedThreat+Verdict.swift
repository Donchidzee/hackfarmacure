import Foundation

nonisolated extension SavedThreat {
    convenience init(verdict: Verdict, isMadeUp: Bool = false, screenshot: Data? = nil) {
        self.init(
            kind: verdict.kind.rawValue,
            seller: verdict.seller,
            illegalSite: verdict.illegalSite,
            medicines: verdict.medicines.map { $0.ingredient.prefix(1).uppercased() + $0.ingredient.dropFirst() },
            signs: verdict.signs.map(\.rawValue),
            isMadeUp: isMadeUp,
            screenshot: screenshot
        )
    }
}
