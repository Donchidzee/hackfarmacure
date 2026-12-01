import SwiftUI

/// A dot that sits on an arc and glides along it when its position animates.
nonisolated struct ArcDot: Shape {
    var position: Double
    var diameter: Double
    let startAngle: Double
    let sweep: Double
    /// From the edge of the frame to the middle of the arc's stroke.
    let inset: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(position, diameter) }
        set {
            position = newValue.first
            diameter = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let angle = Angle.degrees(startAngle + sweep * position).radians
        let radius = min(rect.width, rect.height) / 2 - inset
        let center = CGPoint(x: rect.midX + radius * cos(angle), y: rect.midY + radius * sin(angle))
        return Path(ellipseIn: CGRect(x: center.x - diameter / 2, y: center.y - diameter / 2, width: diameter, height: diameter))
    }
}
