/// What AIFA reads about each warning sign, in Italian like the form itself.
extension WarningSign {
    var reportDescription: String {
        switch self {
        case .noPrescription: "offerto senza ricetta"
        case .chatOrder: "ordini tramite chat"
        case .unusualPayment: "pagamento in criptovalute o gift card"
        case .anonymousShipping: "spedizione anonima"
        }
    }
}
