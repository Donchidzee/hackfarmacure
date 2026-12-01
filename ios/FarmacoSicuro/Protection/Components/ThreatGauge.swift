import SwiftUI

/// The threats flagged so far, in an arc that fills as the protection gets ready, like Health's Readiness.
struct ThreatGauge: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let threats: Int
    let progress: Double
    let tint: Color
    let isActive: Bool

    @ScaledMetric(relativeTo: .largeTitle) private var size = 260
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize = 64
    @State private var shownProgress = 0.0
    @State private var shownThreats = 0

    /// The arc's length in degrees, open at the bottom.
    private let sweep = 240.0
    private let lineWidth = 30.0

    private var startAngle: Double { 90 + (360 - sweep) / 2 }

    private var animation: Animation? {
        reduceMotion ? nil : .smooth(duration: 1.2)
    }

    var body: some View {
        ZStack {
            arc(from: 0, to: 1)
                .stroke(.fill.tertiary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            arc(from: 0, to: shownProgress)
                .stroke(tint.opacity(0.25), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            if shownProgress > 0 {
                halo
                dot(diameter: lineWidth * 0.8)
                    .fill(tint)
                    .shadow(color: tint.opacity(0.4), radius: 6)
            }
            VStack(spacing: 0) {
                Text(shownThreats, format: .number)
                    .font(.system(size: numberSize, weight: .semibold, design: .rounded))
                    .foregroundStyle(tint)
                    .contentTransition(.numericText(value: Double(shownThreats)))
                Text("Threats Flagged")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .padding(.bottom, -size * 0.18)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Threats flagged")
        .accessibilityValue(threats.formatted())
        .onAppear {
            withAnimation(animation) {
                shownProgress = progress
                shownThreats = threats
            }
        }
        .onChange(of: progress) {
            withAnimation(animation) { shownProgress = progress }
        }
        .onChange(of: threats) {
            withAnimation(animation) { shownThreats = threats }
        }
    }

    /// While the protection is on, a soft glow breathes around the dot.
    @ViewBuilder
    private var halo: some View {
        if isActive, !reduceMotion {
            PhaseAnimator([false, true]) { isExpanded in
                dot(diameter: lineWidth * (isExpanded ? 1.6 : 1.1))
                    .fill(tint.opacity(isExpanded ? 0.15 : 0.3))
            } animation: { _ in
                .easeInOut(duration: 1.4)
            }
        }
    }

    private func dot(diameter: Double) -> ArcDot {
        ArcDot(position: shownProgress, diameter: diameter, startAngle: startAngle, sweep: sweep, inset: lineWidth / 2)
    }

    private func arc(from start: Double, to end: Double) -> some Shape {
        Circle()
            .inset(by: lineWidth / 2)
            .trim(from: sweep / 360 * start, to: sweep / 360 * end)
            .rotation(.degrees(startAngle))
    }
}
