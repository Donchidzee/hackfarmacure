import SwiftUI

/// Before the first question: the orb, with suggestions floating around it, a greeting and one question.
struct AssistantWelcome: View {
    let isAnimating: Bool
    let ask: (String) -> Void

    /// Where the four suggestions float, as fractions of the orb's size from its centre.
    private let positions: [CGPoint] = [
        CGPoint(x: -0.6, y: -0.46),
        CGPoint(x: 0.62, y: -0.26),
        CGPoint(x: -0.66, y: 0.3),
        CGPoint(x: 0.58, y: 0.5),
    ]

    var body: some View {
        GeometryReader { proxy in
            let orb = min(200, max(120, proxy.size.height * 0.42))
            // Keeps the suggestions on screen on narrow iPhones: the widest one is about 160 points.
            let reach = min(orb, (proxy.size.width / 2 - 84) / 0.66)
            VStack(spacing: 24) {
                Spacer(minLength: 0)
                ZStack {
                    AssistantOrb(isAnimating: isAnimating)
                        .frame(width: orb, height: orb)
                    ForEach(Array(AssistantSuggestion.all.prefix(positions.count).enumerated()), id: \.element.id) { index, suggestion in
                        Button {
                            ask(suggestion.question)
                        } label: {
                            Label(suggestion.title, systemImage: suggestion.symbolName)
                                .font(.footnote.weight(.medium))
                        }
                        .buttonStyle(.glass)
                        .fixedSize()
                        .offset(x: positions[index].x * reach, y: positions[index].y * orb)
                    }
                }
                .frame(height: orb * 1.3)

                VStack(spacing: 6) {
                    Text(greeting)
                        .font(.title2.weight(.medium))
                        .foregroundStyle(LinearGradient(
                            colors: [Color(red: 0.66, green: 0.52, blue: 1.0), Color(red: 0.42, green: 0.62, blue: 1.0)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                    Text("What can I help you with?")
                        .font(.title.bold())
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    private var greeting: LocalizedStringKey {
        switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: "Good Morning!"
        case 12..<18: "Good Afternoon!"
        default: "Good Evening!"
        }
    }
}
