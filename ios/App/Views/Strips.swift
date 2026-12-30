import SwiftUI

/// What shows where to cut between two strips. From the design workshop: cut=none, and the
/// other two for whoever wants them.
enum CutMark: String, CaseIterable, Identifiable {
    case none, dots, edges
    static let key = "cutMark"
    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .none: "No marks"
        case .dots: "Dotted line"
        case .edges: "Edge marks"
        }
    }
}

/// Several posts on A4 pages, one under another and as wide as the paper.
extension Exporter {
    static func strips(_ strips: [StripCanvas], cut: CutMark, to url: URL) throws {
        var page = CGRect(origin: .zero, size: StripCanvas.page)
        guard let context = CGContext(url as CFURL, mediaBox: &page, nil) else { throw Failed() }
        for sheet in sheets(of: strips.map(\.height)) {
            context.beginPDFPage(nil)
            // A PDF counts from the bottom.
            var top = page.height, cuts: [CGFloat] = []
            if strips[sheet.lowerBound].dark {
                // One piece behind all of them, or a thread of paper shows between two.
                let all = strips[sheet].map(\.height).reduce(0, +)
                context.setFillColor(gray: 0, alpha: 1)
                context.fill(CGRect(x: 0, y: top - all, width: page.width, height: all))
            }
            for i in sheet {
                context.saveGState()
                context.translateBy(x: 0, y: top - strips[i].height)
                ImageRenderer(content: strips[i]).render { _, draw in draw(context) }
                context.restoreGState()
                top -= strips[i].height
                // Where the paper ends too there's nothing to cut.
                if i + 1 < sheet.upperBound || top > 5 * StripCanvas.mm { cuts.append(top) }
            }
            // Over all of them: the next one would cover it.
            for y in cuts { mark(cut, at: y, isDark: strips[sheet.lowerBound].dark, in: context) }
            context.endPDFPage()
        }
        context.closePDF()
    }

    /// Which ones go in each page: in their order, and none of them in two pages.
    static func sheets(of heights: [CGFloat]) -> [Range<Int>] {
        var pages: [Range<Int>] = [], start = 0, used: CGFloat = 0
        for (i, height) in heights.enumerated() {
            // Half a point: one that takes a whole page is measured with decimals.
            if i > start, used + height > StripCanvas.page.height + 0.5 {
                pages.append(start..<i)
                (start, used) = (i, 0)
            }
            used += height
        }
        return heights.isEmpty ? [] : pages + [start..<heights.count]
    }

    private static func mark(_ cut: CutMark, at y: CGFloat, isDark: Bool, in context: CGContext) {
        let mm = StripCanvas.mm, (left, right) = (4 * mm, StripCanvas.page.width - 4 * mm)
        context.saveGState()
        context.setLineWidth(0.25 * mm)
        switch cut {
        case .none: break
        case .dots:
            context.setStrokeColor(gray: isDark ? 0.62 : 0.4, alpha: 1)
            context.setLineDash(phase: 0, lengths: [mm, mm])
            context.strokeLineSegments(between: [CGPoint(x: left, y: y), CGPoint(x: right, y: y)])
        case .edges:
            context.setStrokeColor(gray: isDark ? 1 : 0, alpha: 1)
            context.strokeLineSegments(between: [CGPoint(x: left, y: y), CGPoint(x: left + 6 * mm, y: y), CGPoint(x: right - 6 * mm, y: y), CGPoint(x: right, y: y)])
        }
        context.restoreGState()
    }
}
