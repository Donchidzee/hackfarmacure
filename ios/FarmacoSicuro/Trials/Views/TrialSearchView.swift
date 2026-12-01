import SwiftUI

/// Pick the illness to look for, with names suggested while typing, like the EMA's trial map.
struct TrialSearchView: View {
    @Environment(\.dismiss) private var dismiss

    @Bindable var trials: TrialMap
    let details: CareDetails

    @State private var text = ""
    @State private var suggestions: [IllnessSuggestion] = []
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        NavigationStack {
            List {
                if !suggestions.isEmpty {
                    Section {
                        ForEach(suggestions) { suggestion in
                            Button {
                                search(suggestion.name, english: suggestion.english)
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
                    } footer: {
                        Text("Illness names from the assistant's dictionary and Orphanet, CC BY 4.0.")
                    }
                } else if text.isEmpty, let illness = details.illness {
                    Section("Your Illness") {
                        Button(illness) {
                            search(illness, english: details.englishIllness)
                        }
                    }
                }

                Section {
                    Toggle("Only Studies Looking for Patients", isOn: $trials.onlyRecruiting)
                } footer: {
                    Text("A clinical trial is the legal way to try a new treatment, with doctors. Only the illness's English name goes to the EMA's and ClinicalTrials.gov's public registries, never anything about you.")
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Illness, such as sclerosi multipla")
            .searchFocused($isSearchFocused)
            .onSubmit(of: .search) {
                search(text, english: nil)
            }
            .onChange(of: text) {
                suggestions = IllnessSuggestions.shared.suggestions(for: text)
            }
            .onAppear {
                isSearchFocused = true
            }
            .navigationTitle("Search an Illness")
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

    private func search(_ illness: String, english: String?) {
        let illness = illness.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !illness.isEmpty else { return }
        trials.search(illness, english: english)
        dismiss()
    }
}
