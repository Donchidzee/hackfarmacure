import SwiftUI

struct ArticleBlockView: View {
    let block: ArticleBlock

    var body: some View {
        switch block {
        case .paragraph(let text):
            Text(text)
        case .list(let items):
            VStack(alignment: .leading, spacing: 12) {
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("•")
                            .accessibilityHidden(true)
                        Text(item)
                    }
                }
            }
        case .link(let link):
            Link(link.title, destination: link.url)
        case .resource(let title, let link):
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.headline)
                Link(destination: link.url) {
                    Label(link.title, systemImage: "safari")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
            }
        }
    }
}
