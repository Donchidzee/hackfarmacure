import Foundation

struct ArticleSection: Identifiable {
    let heading: String
    let blocks: [ArticleBlock]

    var id: String { heading }
}
