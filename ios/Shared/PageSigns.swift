import Foundation

/// What gives away a page selling prescription drugs in its first bytes, before it shows. The content filter
/// uses it where the full rules and the AI can't run: a network filter has little memory and no model.
nonisolated enum PageSigns {
    /// Prescription-only active ingredients most often sold illegally online, as Italian pages write them.
    private static let prescriptionDrugs = [
        "semaglutide", "tirzepatide", "liraglutide", "sildenafil", "tadalafil", "vardenafil", "finasteride",
        "isotretinoina", "modafinil", "tramadolo", "ossicodone", "alprazolam", "diazepam", "clonazepam",
        "zolpidem", "testosterone", "nandrolone", "ivermectina", "idrossiclorochina", "amoxicillina",
    ]
    private static let noPrescription = ["senza ricetta", "no ricetta", "nessuna ricetta", "senza prescrizione", "without prescription"]
    private static let saleWords = ["carrello", "acquista", "compra", "ordina", "add to cart", "buy now", "€"]

    /// A page that sells, and names a prescription drug or offers medicine with no prescription.
    static func sellsPrescriptionDrugs(_ page: String) -> Bool {
        let text = page.lowercased()
        guard saleWords.contains(where: text.contains) else { return false }
        return prescriptionDrugs.contains(where: text.contains) || noPrescription.contains(where: text.contains)
    }
}
