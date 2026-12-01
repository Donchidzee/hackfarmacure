import Foundation

/// What the screen is about, as the on-device model reads it, before the official lists decide.
nonisolated struct ScreenContext: Equatable, Sendable {
    /// A shop, an ad, a post or a delivery service offering medicines or therapies.
    let isMedicineOffer: Bool
    /// Who sells, as the screen names them: a website address, a page or an account.
    let seller: String?
}
