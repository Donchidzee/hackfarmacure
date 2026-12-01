/// One part of AIFA's form, with its fields in the form's order.
struct ReportSection: Identifiable {
    let title: String
    let fields: [ReportField]

    var id: String { title }
}
