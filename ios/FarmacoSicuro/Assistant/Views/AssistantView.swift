import SwiftUI

/// The first tab: a chat with the assistant, above the medicine the person is waiting for. Before the first question,
/// the orb with suggestions around it; then the conversation, with the person's doctor always having the last word.
struct AssistantView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let assistant: Assistant
    let profile: CareProfile
    /// The medicine the person is waiting for, for the message to their doctor.
    let journey: Journey
    /// Whether the tab shows, so the orb only moves when someone can see it.
    let isSelected: Bool
    let showMap: (String) -> Void
    let showProtection: () -> Void

    @State private var draft = ""
    @FocusState private var isComposing: Bool

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if assistant.messages.isEmpty {
                    AssistantWelcome(isAnimating: isSelected, ask: ask)
                        // Room for the doctor's button under the greeting.
                        .padding(.bottom, 56)
                } else {
                    conversation
                }
            }
            .transition(.opacity)
            .frame(maxHeight: .infinity)
            .overlay(alignment: .bottomTrailing) {
                DoctorButton(message: doctorMessage)
                    .padding(.trailing, 16)
                    .padding(.bottom, 10)
            }

            if !assistant.messages.isEmpty {
                suggestions
            }

            Composer(
                text: $draft,
                isFocused: $isComposing,
                isModelAvailable: assistant.isModelAvailable,
                isEnabled: !assistant.isThinking,
                send: send
            ) {
                if let illness = profile.details.illness {
                    Button("Find Studies for \(illness)", systemImage: "magnifyingglass") {
                        ask(studyQuestion(for: illness))
                    }
                }
                Button("Pharmacies Near Me", systemImage: "location") {
                    assistant.useLocation(for: nil)
                }
                .disabled(assistant.isThinking)
                Divider()
                Button("New Conversation", systemImage: "square.and.pencil", action: startOver)
                    .disabled(assistant.messages.isEmpty)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
        .background(Color(uiColor: .systemGroupedBackground), ignoresSafeAreaEdges: .all)
    }

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    ForEach(assistant.messages) { message in
                        MessageView(
                            message: message,
                            useLocation: assistant.useLocation(for:),
                            showMap: showMap,
                            showProtection: showProtection
                        )
                        .id(message.id)
                    }
                    if assistant.isThinking {
                        ThinkingRow()
                            .id(Self.thinkingID)
                    }
                    Text(CareAdvice.text)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                // Room to scroll the last answer above the doctor's button.
                .padding(.bottom, 72)
            }
            .scrollDismissesKeyboard(.interactively)
            .defaultScrollAnchor(.bottom)
            // The conversation softens under the bar, like the protection's summary.
            .safeAreaBar(edge: .top) {
                HStack {
                    Spacer()
                    Button("New Conversation", systemImage: "square.and.pencil", action: startOver)
                        .labelStyle(.iconOnly)
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                        .controlSize(.large)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 4)
            }
            .onChange(of: assistant.messages.count) {
                withAnimation(reduceMotion ? nil : .default) {
                    proxy.scrollTo(assistant.messages.last?.id, anchor: .bottom)
                }
            }
            .onChange(of: assistant.isThinking) { _, isThinking in
                guard isThinking else { return }
                withAnimation(reduceMotion ? nil : .default) {
                    proxy.scrollTo(Self.thinkingID, anchor: .bottom)
                }
            }
        }
    }

    private static let thinkingID = "thinking"

    private var suggestions: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(AssistantSuggestion.all) { suggestion in
                    Button {
                        ask(suggestion.question)
                    } label: {
                        Label(suggestion.title, systemImage: suggestion.symbolName)
                            .font(.footnote.weight(.medium))
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .scrollIndicators(.hidden)
        .disabled(assistant.isThinking)
    }

    private func ask(_ question: String) {
        withAnimation(reduceMotion ? nil : .default) {
            assistant.ask(question)
        }
    }

    private func send() {
        let question = draft
        draft = ""
        ask(question)
    }

    private func startOver() {
        withAnimation(reduceMotion ? nil : .default) {
            assistant.startOver()
        }
    }

    /// The medicine, what the person last asked, and the questions to bring to the visit.
    private var doctorMessage: String {
        DoctorMessage.treatment(
            medicine: journey.medicine,
            stage: journey.stage,
            questions: journey.questionsForYourDoctor,
            lastQuestion: assistant.messages.last(where: \.isFromPerson)?.text
        )
    }

    /// The registry search, with the region when the person shared it, for the nearest centre.
    private func studyQuestion(for illness: String) -> String {
        "C'è una cura per \(illness)?" + (profile.details.region.map { " Vivo in \($0)." } ?? "")
    }
}
