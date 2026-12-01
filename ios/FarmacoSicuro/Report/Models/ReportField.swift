/// One field of AIFA's form: its label, exactly as the form prints it, and the answer.
struct ReportField: Identifiable {
    let label: String
    let value: String

    var id: String { label }
}
