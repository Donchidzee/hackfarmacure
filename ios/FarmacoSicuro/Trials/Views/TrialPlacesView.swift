import SwiftUI

/// Every place on the map, Italy first and then by number of studies, under how close the studies are.
struct TrialPlacesView: View {
    @Environment(\.dismiss) private var dismiss

    let trials: TrialMap
    let details: CareDetails

    private let content = Contenuti.shared

    var body: some View {
        NavigationStack {
            List {
                if let result = trials.result, let illness = trials.illness {
                    let summary = WhereStudied(
                        result,
                        illness: illness,
                        region: details.italianRegion,
                        limitKm: details.distance.limitKm,
                        europe: content.doveSiStudia.europa
                    )
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(summary.level.title)
                                .font(.title2.bold())
                            Text(summary.detail)
                            Text(summary.count)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    .listRowBackground(Color.clear)

                    Section("Places") {
                        ForEach(sorted(result.places)) { place in
                            NavigationLink {
                                TrialPlaceView(place: place)
                            } label: {
                                row(place)
                            }
                        }
                    }
                }

                Section {
                    Toggle("Only Studies Looking for Patients", isOn: Bindable(trials).onlyRecruiting)
                } footer: {
                    Text("From \(content.mappa.fonti.map(\.nome).formatted(.list(type: .and))). Only the illness's English name went to the registries, nothing about you. \(CareAdvice.text)")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(trials.illness ?? String(localized: "Clinical Trials"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        dismiss()
                    }
                }
            }
        }
    }

    private func row(_ place: TrialPlace) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(place.isRecruiting ? Color.accentColor : Color(uiColor: .systemGray))
                .frame(width: 12, height: 12)
            VStack(alignment: .leading, spacing: 2) {
                Text(place.isWholeCountry ? place.country : place.name)
                    .font(.headline)
                Text(place.isWholeCountry ? String(localized: "Whole country") : place.country)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(place.studies.count == 1 ? "1 study" : "\(place.studies.count) studies")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func sorted(_ places: [TrialPlace]) -> [TrialPlace] {
        places.sorted { first, second in
            if first.isInItaly != second.isInItaly { return first.isInItaly }
            if first.studies.count != second.studies.count { return first.studies.count > second.studies.count }
            return first.title < second.title
        }
    }
}
