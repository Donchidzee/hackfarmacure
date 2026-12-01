import SwiftUI

struct ArticleArtView: View {
    let art: ArticleArt

    @ScaledMetric(relativeTo: .largeTitle) private var symbolSize = 72

    var body: some View {
        LinearGradient(colors: art.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay {
                Image(systemName: art.symbolName)
                    .font(.system(size: symbolSize, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
            }
            .accessibilityHidden(true)
    }
}
