import SwiftUI

/// Where the person writes, like a chat app's: the question on top, then more options, where answers come from,
/// and Send.
struct Composer<MoreOptions: View>: View {
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding
    let isModelAvailable: Bool
    let isEnabled: Bool
    let send: () -> Void
    @ViewBuilder let moreOptions: () -> MoreOptions

    private var canSend: Bool {
        isEnabled && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Ask anything…", text: $text, axis: .vertical)
                .lineLimit(1...5)
                .focused(isFocused)
                .submitLabel(.send)
                .onSubmit(sendIfPossible)
                .onChange(of: text) { _, newText in
                    // Return sends, as in a chat, instead of starting a new line.
                    if newText.hasSuffix("\n") {
                        text.removeLast()
                        sendIfPossible()
                    }
                }

            HStack(spacing: 14) {
                Menu {
                    moreOptions()
                } label: {
                    Image(systemName: "plus")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.primary)
                        .frame(width: 32, height: 32)
                        .contentShape(.rect)
                }
                .accessibilityLabel("More")

                Spacer(minLength: 8)

                HStack(spacing: 4) {
                    if isModelAvailable {
                        Text("On-Device AI")
                            .fontWeight(.medium)
                            .foregroundStyle(.primary)
                    }
                    Text("Official Sources")
                        .foregroundStyle(.secondary)
                }
                .font(.footnote)
                .lineLimit(1)
                .accessibilityElement(children: .combine)

                Button(action: sendIfPossible) {
                    Image(systemName: "arrow.up")
                        .font(.body.bold())
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.accentColor.opacity(canSend ? 1 : 0.35), in: .circle)
                }
                .disabled(!canSend)
                .accessibilityLabel("Send")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 26))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color(uiColor: .separator).opacity(0.5), lineWidth: 0.5)
        }
        .shadow(color: .black.opacity(0.05), radius: 12, y: 4)
    }

    private func sendIfPossible() {
        if canSend { send() }
    }
}
