import SwiftUI

/// The illness, the region and how far the person could travel, like a Health form. It never asks for symptoms, tests,
/// age or a name: a symptom gets the doctor, and an emergency gets 112.
struct CareProfileView: View {
    @Environment(\.dismiss) private var dismiss

    let profile: CareProfile

    @State private var details: CareDetails
    @State private var illness: String
    /// The suggestion the person picked, with its exact English term.
    @State private var chosen: IllnessSuggestion?
    @State private var suggestions: [IllnessSuggestion] = []
    @State private var warning: Warning?
    @State private var isSaving = false

    private enum Warning {
        case emergency
        case notAnIllness
    }

    init(profile: CareProfile) {
        self.profile = profile
        _details = State(initialValue: profile.details)
        _illness = State(initialValue: profile.details.illness ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Illness", text: $illness, prompt: Text("For example, sclerosi multipla"))
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                    ForEach(suggestions) { suggestion in
                        Button {
                            choose(suggestion)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(suggestion.name)
                                    .foregroundStyle(.primary)
                                if let synonym = suggestion.synonym {
                                    Text("Also called \(synonym)")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Your Illness")
                } footer: {
                    switch warning {
                    case .emergency:
                        Text("If it's an emergency, call 112 now.")
                    case .notAnIllness:
                        Text("FarmaCure can't tell an illness from symptoms: that's your doctor's job. If your doctor told you its name, write it here.")
                    case nil:
                        Text("Write it as your doctor names it. Only its English name goes to the public trial registries, never anything about you.")
                    }
                }

                if warning == .emergency, let call = URL(string: "tel:112") {
                    Section {
                        Link(destination: call) {
                            Label("Call 112", systemImage: "phone.fill")
                        }
                        .foregroundStyle(.red)
                    }
                }

                Section {
                    Picker("Region", selection: $details.region) {
                        Text("Prefer Not to Say").tag(String?.none)
                        ForEach(ItalianRegion.all) { region in
                            Text(region.name).tag(Optional(region.name))
                        }
                    }
                } footer: {
                    Text("To find the studies and the wards nearest to you.")
                }

                Section("How Far Could You Travel?") {
                    Picker("How Far Could You Travel?", selection: $details.distance) {
                        ForEach(distances) { distance in
                            Text(distance.title).tag(distance)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
            }
            .navigationTitle("Your Illness")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", role: .confirm) {
                        Task { await save() }
                    }
                    .disabled(isSaving)
                }
            }
            .onChange(of: illness) {
                warning = nil
                if chosen?.name != illness { chosen = nil }
                suggestions = chosen == nil ? IllnessSuggestions.shared.suggestions(for: illness) : []
            }
            .onChange(of: details.region) {
                if details.region == nil, details.distance.needsRegion {
                    details.distance = .anywhereInItaly
                }
            }
        }
    }

    /// Without a region, only «anywhere in Italy» or «abroad too».
    private var distances: [CareDetails.Distance] {
        details.region == nil ? CareDetails.Distance.allCases.filter { !$0.needsRegion } : CareDetails.Distance.allCases
    }

    private func choose(_ suggestion: IllnessSuggestion) {
        chosen = suggestion
        illness = suggestion.name
        suggestions = []
    }

    /// The safety guards first: an emergency gets 112, a symptom or a question on medicines gets the doctor. Then
    /// only the illness's name is kept, with its English term from the suggestion, the dictionary or the on-device model.
    private func save() async {
        let written = illness.trimmingCharacters(in: .whitespacesAndNewlines)
        var saved = details
        if written.isEmpty {
            saved.illness = nil
            saved.englishIllness = nil
        } else {
            if let safetyGuard = QuestionRouter.route(written, in: .shared).safetyGuard {
                warning = safetyGuard.id == "emergenza" ? .emergency : .notAnIllness
                return
            }
            isSaving = true
            defer { isSaving = false }
            if let chosen, chosen.name == written {
                saved.illness = chosen.name
                saved.englishIllness = chosen.english
            } else if let known = Contenuti.shared.fromDictionary(written) {
                saved.illness = ItalianText.illnessName(written)
                saved.englishIllness = known.english
            } else {
                let understood = await OnDeviceModel.understandIllness(Contenuti.shared.ai.prefissoMalattia + written)
                let name = understood?.name.trimmingCharacters(in: .whitespaces) ?? ""
                saved.illness = ItalianText.illnessName(name.isEmpty ? written : name)
                saved.englishIllness = understood.flatMap { $0.english.isEmpty ? nil : $0.english }
            }
        }
        profile.save(saved)
        dismiss()
    }
}
