import SwiftUI

/// The studies at one place: code and registry, status, phase, condition, ages and start, and a ready message for the
/// doctor with the code. No link to a study, a title, a sponsor or a hospital: whether one suits the person is the
/// doctor's call.
struct TrialPlaceView: View {
    let place: TrialPlace

    private let content = Contenuti.shared

    var body: some View {
        List {
            Section {
                Text(place.studies.count == 1 ? "1 study here" : "\(place.studies.count) studies here")
                    .font(.headline)
                if place.isWholeCountry {
                    Text("The registry doesn't say which town: each study's official page does.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            ForEach(place.studies.sorted { $0.isRecruiting && !$1.isRecruiting }) { study in
                Section {
                    card(study)
                }
            }

            Section {
                Label("Whether a study is right for you is up to your doctor, with the study's centre. Bring the code to your next visit.", systemImage: "stethoscope")
            } footer: {
                Text("From \(content.mappa.fonti.map(\.nome).formatted(.list(type: .and))). Only the illness's English name went to the registries, nothing about you. \(CareAdvice.text)")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(place.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func card(_ study: TrialStudy) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(study.code)
                    .font(.headline.monospacedDigit())
                    .textSelection(.enabled)
                Spacer()
                Text(study.registry)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                Circle()
                    .fill(study.isRecruiting ? Color.accentColor : Color(uiColor: .systemGray))
                    .frame(width: 10, height: 10)
                Text(study.status)
                    .font(.subheadline.bold())
            }
            .accessibilityElement(children: .combine)
            detail("Phase", study.phase)
            detail("Illness Studied", study.condition)
            detail("Ages", study.ages)
            detail("Start", study.start)
            ShareLink(item: doctorMessage(for: study)) {
                Label("Send to Your Doctor", systemImage: "paperplane.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .accessibilityHint("Shares a message in Italian with the study's code and registry.")
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func detail(_ label: LocalizedStringKey, _ value: String) -> some View {
        if !value.isEmpty {
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// In Italian, for an Italian doctor: the registry and the code, never a link.
    private func doctorMessage(for study: TrialStudy) -> String {
        let country = Places.shared.countries[place.country]?.name ?? place.country
        let where_ = place.isWholeCountry ? country : "\(place.name) (\(country))"
        return content.mappa.messaggioMedico
            .replacingOccurrences(of: "{registro}", with: content.mappa.registri[study.registry] ?? study.registry)
            .replacingOccurrences(of: "{codice}", with: study.code)
            .replacingOccurrences(of: "{luogo}", with: where_)
    }
}
