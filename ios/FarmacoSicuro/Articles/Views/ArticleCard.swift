import SwiftUI
import UIKit

/// An article on the home screen, like Health's: the picture, the title and one line.
struct ArticleCard: View {
    let article: Article

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ArticleArtView(art: article.art)
                .frame(height: 180)
            VStack(alignment: .leading, spacing: 4) {
                Text(article.title)
                    .font(.title3.bold())
                Text(article.summary)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 24))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
