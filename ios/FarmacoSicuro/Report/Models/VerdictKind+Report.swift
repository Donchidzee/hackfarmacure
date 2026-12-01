/// What AIFA reads about each verdict, in Italian like the form itself.
extension Verdict.Kind {
    var reportSummary: String {
        switch self {
        case .illegalSale: "Offerta online di un medicinale con obbligo di prescrizione, che in Italia non può essere venduto a distanza."
        case .impersonation: "Il sito imita l'indirizzo di una farmacia autorizzata alla vendita online."
        case .lookalike: "L'indirizzo del sito è quasi identico a quello di un venditore autorizzato."
        case .unlistedSeller: "Il venditore offre medicinali ma non risulta nell'elenco dei venditori autorizzati del Ministero della Salute."
        case .anonymousSeller: "L'annuncio offre medicinali senza indicare il venditore né un sito autorizzato."
        case .authorisedSeller, .nothingFound: ""
        }
    }
}
