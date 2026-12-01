import SwiftUI

/// The assistant's face: a soft orb of colour that slowly swirls, and swirls faster while it thinks.
struct AssistantOrb: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var isAnimating = true
    var isThinking = false

    private let colors: [Color] = [
        Color(red: 0.72, green: 0.48, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 1.00), Color(red: 0.42, green: 0.60, blue: 1.00),
        Color(red: 0.62, green: 0.52, blue: 1.00), Color(red: 0.40, green: 0.72, blue: 1.00), Color(red: 0.45, green: 0.88, blue: 0.95),
        Color(red: 0.93, green: 0.95, blue: 1.00), Color(red: 0.55, green: 0.90, blue: 0.95), Color(red: 0.62, green: 0.95, blue: 0.90),
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || !isAnimating)) { context in
            let time = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate * (isThinking ? 2.5 : 1)
            GeometryReader { proxy in
                let size = min(proxy.size.width, proxy.size.height)
                ZStack {
                    MeshGradient(width: 3, height: 3, points: points(at: time), colors: colors)
                        .rotationEffect(.degrees(time * 10))
                    // A soft light on the lower left, which stays still while the colours turn.
                    Circle()
                        .fill(.white.opacity(0.55))
                        .frame(width: size * 0.35, height: size * 0.35)
                        .blur(radius: size * 0.08)
                        .offset(x: -size * 0.18, y: size * 0.2)
                }
                .frame(width: size, height: size)
                .clipShape(.circle)
                .blur(radius: size * 0.06)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// The middle points drift, so the colours swirl without the orb changing shape.
    private func points(at time: Double) -> [SIMD2<Float>] {
        let x = Float(sin(time * 0.9)) * 0.18
        let y = Float(cos(time * 0.7)) * 0.18
        let edge = Float(sin(time * 0.5)) * 0.08
        return [
            [0, 0], [0.5 + edge, 0], [1, 0],
            [0, 0.5 - edge], [0.5 + x, 0.5 + y], [1, 0.5 + edge],
            [0, 1], [0.5 - edge, 1], [1, 1],
        ]
    }
}
