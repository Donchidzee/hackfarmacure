import SwiftUI

extension AIFAReport {
    enum PDFError: Error {
        case notCreated
    }

    /// Renders the filled-in form on one A4 page in the temporary folder, ready to attach or preview.
    func makePDF() throws -> URL {
        let url = URL.temporaryDirectory.appending(path: Self.fileName)
        let renderer = ImageRenderer(content: ReportDocument(report: self))
        var isCreated = false
        renderer.render { size, draw in
            var page = CGRect(origin: .zero, size: ReportDocument.pageSize)
            guard let context = CGContext(url as CFURL, mediaBox: &page, nil) else { return }
            // Shrinks a long form to fit the page, pinned to its top: PDF pages start at the bottom.
            let scale = min(1, page.height / size.height)
            context.beginPDFPage(nil)
            context.translateBy(x: (page.width - size.width * scale) / 2, y: page.height - size.height * scale)
            context.scaleBy(x: scale, y: scale)
            draw(context)
            context.endPDFPage()
            context.closePDF()
            isCreated = true
        }
        guard isCreated else { throw PDFError.notCreated }
        return url
    }
}
