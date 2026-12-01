import SwiftUI

/// AIFA's form as a printed A4 page, the layout the PDF is rendered from.
struct ReportDocument: View {
    /// A4, in points.
    static let pageSize = CGSize(width: 595, height: 842)
    private static let italian = Locale(identifier: "it_IT")

    let report: AIFAReport

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("SCHEDA DI SEGNALAZIONE PER CASI SOSPETTI\nDI PRODOTTI CONTRAFFATTI E/O ILLEGALI")
                    .font(.system(size: 13, weight: .bold))
                Text("Mod. 336/01: Scheda di Segnalazione Standard")
                    .font(.system(size: 9))
                    .foregroundStyle(.gray)
            }

            ForEach(report.sections) { section in
                VStack(alignment: .leading, spacing: 4) {
                    Text(section.title.uppercased())
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.gray)
                    Divider()
                    ForEach(section.fields) { field in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(field.label)
                                .font(.system(size: 9))
                                .foregroundStyle(.gray)
                                .frame(width: 190, alignment: .leading)
                            Text(field.value)
                                .font(.system(size: 10))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Text("Compilata con FarmaCure il \(Date.now.formatted(.dateTime.day().month(.wide).year().locale(Self.italian))). Da inviare a \(AIFAReport.recipient).")
                .font(.system(size: 8))
                .foregroundStyle(.gray)
        }
        .foregroundStyle(.black)
        .padding(36)
        .frame(width: Self.pageSize.width, alignment: .leading)
        .background(.white)
        .environment(\.colorScheme, .light)
    }
}
