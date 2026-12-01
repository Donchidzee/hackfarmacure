import SwiftUI

/// The medicine's whole road, like a Health detail page: where it is now, how long the wait usually is, the eight
/// official stops, what to do meanwhile, and what the open data say about the person's illness.
struct JourneyView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let journey: Journey
    let profile: CareProfile
    let trials: TrialMap
    let showMap: () -> Void

    @State private var isProfileShown = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("\(journey.medicine) · Sample Data", systemImage: "testtube.2")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(journey.stage.title)
                                .font(.largeTitle.bold())
                            Text(journey.stage.detail)
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                        JourneyProgress(stage: journey.stage)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4))

                if let days = journey.daysSinceApproval {
                    Section {
                        LabeledContent("European Approval", value: journey.euApproval?.formatted(date: .long, time: .omitted) ?? "")
                        LabeledContent("Days Since", value: days.formatted())
                        LabeledContent("Usual Wait in Italy", value: "\(journey.usualWait.formatted()) days")
                    } header: {
                        Text("Waiting Time")
                    } footer: {
                        Text("\(journey.timeSentence ?? "") Every medicine has its own timing, so no one can predict the day for a single one. The usual wait is Italy's median in the EFPIA Patients W.A.I.T. Indicator 2025.")
                    }
                }

                Section("The Official Stops") {
                    ForEach(JourneyStop.allCases) { stop in
                        StopRow(stop: stop, status: journey.status(of: stop))
                    }
                }

                Section {
                    Text("Talk to your doctor. They know your history, and whether there are open clinical trials or other routes the law provides.")
                    ForEach(journey.questionsForYourDoctor, id: \.self) { question in
                        Label(question, systemImage: "questionmark.bubble")
                    }
                    ShareLink(item: journey.questionsForYourDoctor.map { "• \($0)" }.joined(separator: "\n")) {
                        Label("Share the Questions", systemImage: "square.and.arrow.up")
                    }
                } header: {
                    Text("Meanwhile")
                } footer: {
                    Text("The questions are in Italian, ready for your doctor.")
                }

                IllnessSections(
                    details: profile.details,
                    trials: trials,
                    showMap: {
                        dismiss()
                        showMap()
                    },
                    editProfile: { isProfileShown = true }
                )

                Section {
                    LabeledContent("Illness", value: profile.details.illness ?? String(localized: "Not Added"))
                    LabeledContent("Region", value: profile.details.region ?? String(localized: "Not Shared"))
                    LabeledContent("Travel", value: profile.details.distance.title)
                    Button("Edit", systemImage: "pencil") {
                        isProfileShown = true
                    }
                } header: {
                    Text("Your Illness")
                } footer: {
                    Text("Stays on your iPhone. Only the illness's English name goes to the public trial registries. \(CareAdvice.text)")
                }
            }
            .listStyle(.insetGrouped)
            .contentMargins(.bottom, 80, for: .scrollContent)
            .overlay(alignment: .bottomTrailing) {
                DoctorButton(message: DoctorMessage.treatment(
                    medicine: journey.medicine,
                    stage: journey.stage,
                    questions: journey.questionsForYourDoctor,
                    lastQuestion: nil
                ))
                .padding(.trailing, 20)
                .padding(.bottom, 8)
            }
            .navigationTitle("Your Treatment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu("Demo", systemImage: "ellipsis") {
                        Button("Show Next Step", systemImage: "forward.end") {
                            withAnimation(reduceMotion ? nil : .default) { journey.showNextStep() }
                        }
                        .disabled(journey.isLastStage)
                        Button("Start Over", systemImage: "arrow.counterclockwise") {
                            withAnimation(reduceMotion ? nil : .default) { journey.startOver() }
                        }
                    }
                }
            }
            .task(id: profile.details.illness) {
                if let illness = profile.details.illness, !trials.shows(illness) {
                    trials.search(illness, english: profile.details.englishIllness)
                }
            }
            .sheet(isPresented: $isProfileShown) {
                CareProfileView(profile: profile)
            }
        }
    }
}
