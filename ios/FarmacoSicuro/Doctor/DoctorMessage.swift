import Foundation

/// The message a person sends their doctor, in Italian, from what they're looking at: the medicine they're waiting
/// for and what they asked, or the studies they found. It asks to talk, never for a diagnosis or a medicine.
enum DoctorMessage {
    static func treatment(medicine: String, stage: JourneyStage, questions: [String], lastQuestion: String?) -> String {
        var lines = ["Buongiorno dottore,", "sto seguendo una cura nuova, \(medicine): \(italian(stage))."]
        if let lastQuestion {
            lines.append("Ho chiesto anche: «\(lastQuestion)».")
        }
        lines.append("Vorrei parlarne alla prossima visita:")
        lines += questions.map { "• \($0)" }
        lines.append("Grazie.")
        return lines.joined(separator: "\n")
    }

    static func trials(illness: String?, result: TrialResult?) -> String {
        guard let illness else {
            return "Buongiorno dottore,\nvorrei sapere se ci sono studi clinici aperti per la mia malattia. Possiamo parlarne alla prossima visita?\nGrazie."
        }
        guard let result, result.studies > 0 else {
            return "Buongiorno dottore,\nvorrei sapere se ci sono studi clinici aperti su «\(illness)». Possiamo parlarne alla prossima visita?\nGrazie."
        }
        return """
            Buongiorno dottore,
            nei registri pubblici degli studi clinici (CTIS e ClinicalTrials.gov) ho trovato \(result.studies) studi aperti su «\(illness)», \(result.studiesInItaly) in Italia.
            Possiamo parlarne alla prossima visita? So che se uno studio fa per me lo decide lei.
            Grazie.
            """
    }

    private static func italian(_ stage: JourneyStage) -> String {
        switch stage {
        case .studies: "è ancora negli studi clinici"
        case .europe: "è in valutazione in Europa"
        case .italy: "l'Europa l'ha approvata e ora è in valutazione AIFA"
        case .available: "è disponibile in Italia"
        }
    }
}
