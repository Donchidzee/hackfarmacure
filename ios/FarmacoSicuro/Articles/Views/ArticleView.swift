import SwiftUI

/// An open article, like Health's: the picture, a large title and short sections.
struct ArticleView: View {
    @Environment(\.dismiss) private var dismiss

    let article: Article

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ArticleArtView(art: article.art)
                        .frame(height: 260)
                    VStack(alignment: .leading, spacing: 36) {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(article.title)
                                .font(.largeTitle.bold())
                            blocks(article.introduction)
                        }
                        ForEach(article.sections) { section in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(section.heading)
                                    .font(.title2.bold())
                                    .accessibilityAddTraits(.isHeader)
                                blocks(section.blocks)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle(article.barTitle)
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

    private func blocks(_ blocks: [ArticleBlock]) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(blocks.indices, id: \.self) { index in
                ArticleBlockView(block: blocks[index])
            }
        }
    }
}

#Preview {
    ArticleView(article: .spotting)
}
