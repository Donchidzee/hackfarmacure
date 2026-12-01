import SwiftUI

/// What the open data say about the person's illness: where it's studied, from the trial map's own search, how many
/// treatments are authorised, and where it's looked after in Italy. No study, medicine or hospital is ever named,
/// and whether something suits the person is always the doctor's call.
struct IllnessSections: View {
    let details: CareDetails
    let trials: TrialMap
    let showMap: () -> Void
    let editProfile: () -> Void

    private let content = Contenuti.shared

    var body: some View {
        if let illness = details.illness {
            Section {
                whereStudied(illness)
            } header: {
                Text("Where It's Studied")
            } footer: {
                Text("A clinical trial is the legal way to try a new treatment. Whether one is right for you is up to your doctor, with the study's centre.")
            }

            Section {
                ForEach(Treatments.lines(english: englishIllness(for: illness), illness: illness), id: \.self) { line in
                    Text(line)
                }
            } header: {
                Text("Authorised Treatments")
            } footer: {
                Text("Counts the medicines authorised across Europe, from \(sourceNames(content.trattamenti.fonti)). Which treatment is right for you is up to your doctor.")
            }

            Section {
                ForEach(Wards.shared?.lines(illness: illness, region: details.italianRegion, rules: content.specialita) ?? [], id: \.self) { line in
                    Text(line)
                }
            } header: {
                Text("Where Care Is in Italy")
            } footer: {
                Text("From \(content.dove.fonte.nome). Which centre is right for you is up to your doctor.")
            }
        } else {
            Section {
                Text("Add your illness, as your doctor names it, to see where it's studied and where it's looked after in Italy.")
                Button("Add Your Illness", systemImage: "plus", action: editProfile)
            } header: {
                Text("For Your Illness")
            }
        }
    }

    @ViewBuilder
    private func whereStudied(_ illness: String) -> some View {
        if trials.isSearching {
            Label {
                Text("Searching the official registries…")
            } icon: {
                ProgressView()
            }
        } else if trials.shows(illness), let result = trials.result {
            if result.failures == 2 {
                Text(trials.message ?? "")
            } else {
                let place = WhereStudied(
                    result,
                    illness: illness,
                    region: details.italianRegion,
                    limitKm: details.distance.limitKm,
                    europe: content.doveSiStudia.europa
                )
                VStack(alignment: .leading, spacing: 6) {
                    Text(place.level.title)
                        .font(.headline)
                    Text(place.detail)
                    Text(place.count)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
                .accessibilityElement(children: .combine)
                Button("See on the Map", systemImage: "map", action: showMap)
            }
        }
    }

    /// The English term the map used, when the profile has none.
    private func englishIllness(for illness: String) -> String? {
        details.englishIllness ?? (trials.shows(illness) ? trials.englishTerm : nil)
    }

    private func sourceNames(_ sources: [Fonte]) -> String {
        sources.map(\.nome).formatted(.list(type: .and))
    }
}
