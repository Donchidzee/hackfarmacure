import Foundation

/// An explainer about what happens under the hood, written for anyone.
struct Article: Identifiable {
    let id: String
    let title: String
    let summary: String
    /// The short title in the bar of the open article.
    let barTitle: String
    let art: ArticleArt
    let introduction: [ArticleBlock]
    let sections: [ArticleSection]
}
