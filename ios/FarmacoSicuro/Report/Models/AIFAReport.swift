import Foundation

/// AIFA's official form for suspected illegal medicines (Mod. 336/01), filled in from a threat.
/// AIFA has no API: the form travels as a PDF to its certified email address.
struct AIFAReport {
    static let recipient = "qualita.prodotti@pec.aifa.gov.it"
    static let fileName = "Segnalazione AIFA.pdf"
    static let screenshotName = "Schermata.jpg"
    private static let italian = Locale(identifier: "it_IT")

    let alert: ProtectionAlert
    /// What was on screen when the threat was flagged, attached as evidence.
    let screenshot: Data?
    var reporter: Reporter
    var paymentMethod: String
    var details: String

    init(alert: ProtectionAlert, reporter: Reporter) {
        self.alert = alert
        self.reporter = reporter
        screenshot = ProtectionStore.screenshot(of: alert.id)
        paymentMethod = if alert.signs.contains(.unusualPayment) {
            "Criptovalute o gift card"
        } else if alert.signs.contains(.chatOrder) {
            "Da concordare in chat"
        } else {
            "Non indicata"
        }
        let signs = alert.signs.map(\.reportDescription).joined(separator: ", ")
        details = [alert.kind.reportSummary, signs.isEmpty ? "" : "Segnali: \(signs).", "Rilevato sullo schermo da FarmaCure."]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// A made-up threat's report goes to the person, so a demo never reaches AIFA.
    var recipients: [String] {
        alert.isMadeUp ? [reporter.email] : [Self.recipient]
    }

    var subject: String {
        "\(alert.isMadeUp ? "[PROVA] " : "")Segnalazione Mod. 336/01: vendita online illegale di medicinali"
    }

    var body: String {
        """
        Buongiorno,

        in allegato la scheda di segnalazione Mod. 336/01 per un caso sospetto di vendita online illegale di medicinali\(screenshot == nil ? "" : ", con lo screenshot dell'offerta").

        Sito: \(site)
        Data del ritrovamento: \(dateFound)

        Cordiali saluti,
        \(reporter.name)
        """
    }

    /// The form's fields, in its order and with its own labels.
    var sections: [ReportSection] {
        [
            ReportSection(title: "Dati del responsabile della segnalazione", fields: [
                ReportField(label: "Nome e cognome", value: reporter.name),
                ReportField(label: "Ente di appartenenza", value: "Cittadino"),
                ReportField(label: "Indirizzo", value: orNotGiven(reporter.address)),
                ReportField(label: "Recapito telefonico", value: orNotGiven(reporter.phone)),
                ReportField(label: "E-mail", value: reporter.email),
            ]),
            ReportSection(title: "Dati relativi al prodotto segnalato", fields: [
                ReportField(label: "Nome del prodotto riportato in etichetta o sulla confezione", value: medicines),
                ReportField(label: "Produttore", value: "Non indicato"),
                ReportField(label: "Distributore", value: alert.seller ?? "Non indicato"),
                ReportField(label: "Forma farmaceutica", value: "Non indicata"),
                ReportField(label: "Batch / Numero lotto riportato sulla confezione", value: "Non disponibile: prodotto non acquistato"),
                ReportField(label: "Data di scadenza riportata sulla confezione", value: "Non disponibile: prodotto non acquistato"),
                ReportField(label: "Lingua", value: "Italiano"),
                ReportField(label: "Data del ritrovamento", value: dateFound),
                ReportField(label: "Nazione o città in cui è stato ritrovato il prodotto", value: "Italia, online"),
                ReportField(label: "Nazione di provenienza del prodotto", value: "Non nota"),
                ReportField(label: "Analisi di laboratorio effettuate", value: "No"),
            ]),
            ReportSection(title: "Dati relativi alla distribuzione", fields: [
                ReportField(label: "Internet", value: "Sì"),
                ReportField(label: "Indirizzo del sito", value: site),
                ReportField(label: "Altri dettagli", value: details),
                ReportField(label: "Modalità di pagamento", value: paymentMethod),
            ]),
            ReportSection(title: "Rischi per la salute pubblica", fields: [
                ReportField(label: "Reazioni avverse riscontrate", value: "No"),
                ReportField(label: "Dettagli relativi a eventuali reazioni avverse", value: "Nessuna: il prodotto non è stato acquistato"),
            ]),
            ReportSection(title: "Comunicazione al pubblico", fields: [
                ReportField(label: "Il caso segnalato è stato reso pubblico?", value: "No"),
                ReportField(label: "È stato diffuso un comunicato stampa?", value: "No"),
                ReportField(label: "Il prodotto è stato ritirato dal mercato?", value: "Non noto"),
            ]),
            ReportSection(title: "Immagini del prodotto", fields: [
                ReportField(
                    label: "Immagini del prodotto eventualmente disponibili",
                    value: screenshot == nil ? "Non disponibili" : "Screenshot dell'offerta allegato all'email"
                ),
            ]),
        ]
    }

    private var site: String {
        alert.seller ?? "Annuncio senza indirizzo del sito"
    }

    private var medicines: String {
        alert.medicines.isEmpty ? "Non indicato nell'annuncio" : alert.medicines.joined(separator: ", ") + " (principio attivo)"
    }

    private var dateFound: String {
        alert.date.formatted(.dateTime.day().month(.twoDigits).year().hour().minute().locale(Self.italian))
    }

    private func orNotGiven(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespaces).isEmpty ? "Non indicato" : value
    }
}
