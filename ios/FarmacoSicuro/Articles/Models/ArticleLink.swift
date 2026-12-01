import Foundation

struct ArticleLink: Identifiable {
    let title: String
    let url: URL

    var id: String { title }
}
