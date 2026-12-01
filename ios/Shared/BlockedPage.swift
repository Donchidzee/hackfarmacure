import Foundation

/// What Safari's page for a blocked site offers: a button to the Ministry of Health's own list of authorized sellers.
/// The page's main message stays the system's own: iOS lets a filter set only the button and its link.
nonisolated enum BlockedPage {
    static let linkKey = "ministryList"
    static let buttonKey = "checkTheList"
    static let link = "https://www.salute.gov.it/LogoCommercioElettronico/CercaSitoEComm"
    static let buttonText = "Not on the Ministry of Health's List: Check It"
}
