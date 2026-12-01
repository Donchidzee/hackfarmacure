import Foundation

/// One piece of an article, laid out the way Health lays out its articles.
enum ArticleBlock {
    case paragraph(String)
    /// A bulleted list, usually after a paragraph ending in a colon.
    case list([String])
    /// A link in the flow of the text.
    case link(ArticleLink)
    /// A small heading over a button that opens a website.
    case resource(title: String, link: ArticleLink)
}
