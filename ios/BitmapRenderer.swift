import UIKit

class BitmapRenderer {
    let paperWidthPx: Int

    init(paperWidthPx: Int) {
        self.paperWidthPx = paperWidthPx
    }

    private func getFont(size: String = "normal", bold: Bool = false) -> UIFont {
        let fontSize: CGFloat = (size == "small") ? 20 : (size == "large") ? 32 : 24
        return bold ? UIFont.boldSystemFont(ofSize: fontSize) : UIFont.systemFont(ofSize: fontSize)
    }

    private func getAttributes(font: UIFont, align: String) -> [NSAttributedString.Key: Any] {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = (align == "center") ? .center : (align == "right") ? .right : .left
        paragraph.lineBreakMode = .byWordWrapping
        return [
            .font: font,
            .foregroundColor: UIColor.black,
            .paragraphStyle: paragraph
        ]
    }

    private func measureTextHeight(text: String, width: CGFloat, font: UIFont) -> CGFloat {
        let constraintRect = CGSize(width: width, height: .greatestFiniteMagnitude)
        let boundingBox = text.boundingRect(with: constraintRect,
                                          options: [.usesLineFragmentOrigin, .usesFontLeading],
                                          attributes: [.font: font],
                                          context: nil)
        return ceil(boundingBox.height)
    }

    private func calculateTotalHeight(elements: [[String: Any]]) -> CGFloat {
        var totalHeight: CGFloat = 0

        for element in elements {
            guard let type = element["type"] as? String else { continue }

            if type == "text" {
                let text = element["value"] as? String ?? ""
                let bold = element["bold"] as? Bool ?? false
                let size = element["size"] as? String ?? "normal"
                let font = getFont(size: size, bold: bold)
                let h = measureTextHeight(text: text, width: CGFloat(paperWidthPx), font: font)
                totalHeight += h + 10
            } else if type == "line" {
                totalHeight += 20
            } else if type == "feed" {
                let lines = (element["lines"] as? Int) ?? 0
                totalHeight += CGFloat(lines) * 24
            } else if type == "qr" {
                totalHeight += 210
            } else if type == "table" {
                let headersRaw = element["headers"] as? [[String: Any]] ?? []
                let rowsRaw = element["rows"] as? [[[String: Any]]] ?? []
                let widthPercent = (element["widthPercent"] as? CGFloat) ?? 1.0
                let tableWidth = CGFloat(paperWidthPx) * widthPercent
                let colCount = CGFloat(max(1, headersRaw.count))
                let colWidth = tableWidth / colCount

                if !headersRaw.isEmpty {
                    var maxHeaderH: CGFloat = 0
                    for header in headersRaw {
                        let text = header["text"] as? String ?? ""
                        let bold = header["bold"] as? Bool ?? false
                        let font = getFont(size: "normal", bold: bold)
                        let h = measureTextHeight(text: text, width: colWidth, font: font)
                        if h > maxHeaderH { maxHeaderH = h }
                    }
                    totalHeight += maxHeaderH + 10
                }

                for row in rowsRaw {
                    var maxRowH: CGFloat = 0
                    for (idx, col) in row.enumerated() {
                        if idx >= Int(colCount) { break }
                        let text = col["text"] as? String ?? ""
                        let bold = col["bold"] as? Bool ?? false
                        let font = getFont(size: "normal", bold: bold)
                        let h = measureTextHeight(text: text, width: colWidth, font: font)
                        if h > maxRowH { maxRowH = h }
                    }
                    totalHeight += maxRowH + 10
                }
            }
        }
        return totalHeight + 50
    }

    func render(elements: [[String: Any]]) -> UIImage? {
        let totalHeight = calculateTotalHeight(elements: elements)
        let renderSize = CGSize(width: CGFloat(paperWidthPx), height: totalHeight)
        let renderer = UIGraphicsImageRenderer(size: renderSize)

        return renderer.image { ctx in
            let context = ctx.cgContext
            context.setFillColor(UIColor.white.cgColor)
            context.fill(CGRect(origin: .zero, size: renderSize))

            var yOffset: CGFloat = 0

            for element in elements {
                guard let type = element["type"] as? String else { continue }

                if type == "text" {
                    let text = element["value"] as? String ?? ""
                    let align = element["align"] as? String ?? "left"
                    let bold = element["bold"] as? Bool ?? false
                    let size = element["size"] as? String ?? "normal"

                    let font = getFont(size: size, bold: bold)
                    let attrs = getAttributes(font: font, align: align)
                    let height = measureTextHeight(text: text, width: CGFloat(paperWidthPx), font: font)

                    let rect = CGRect(x: 0, y: yOffset, width: CGFloat(paperWidthPx), height: height)
                    (text as NSString).draw(in: rect, withAttributes: attrs)

                    yOffset += height + 10

                } else if type == "line" {
                    context.setStrokeColor(UIColor.black.cgColor)
                    context.setLineWidth(2)
                    context.move(to: CGPoint(x: 0, y: yOffset + 5))
                    context.addLine(to: CGPoint(x: CGFloat(paperWidthPx), y: yOffset + 5))
                    context.strokePath()
                    yOffset += 20

                } else if type == "feed" {
                    let lines = (element["lines"] as? Int) ?? 0
                    yOffset += CGFloat(lines) * 24

                } else if type == "qr" {
                    if let data = element["data"] as? String {
                        let filter = CIFilter(name: "CIQRCodeGenerator")
                        filter?.setValue(data.data(using: .utf8), forKey: "inputMessage")
                        filter?.setValue("M", forKey: "inputCorrectionLevel")

                        if let outputImage = filter?.outputImage {
                            let qrSize: CGFloat = 200
                            let scaleX = qrSize / outputImage.extent.size.width
                            let scaleY = qrSize / outputImage.extent.size.height
                            let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

                            let qrX = (CGFloat(paperWidthPx) - qrSize) / 2
                            UIImage(ciImage: scaled).draw(in: CGRect(x: qrX, y: yOffset, width: qrSize, height: qrSize))
                            yOffset += qrSize + 10
                        }
                    }

                } else if type == "table" {
                    let headersRaw = element["headers"] as? [[String: Any]] ?? []
                    let rowsRaw = element["rows"] as? [[[String: Any]]] ?? []
                    let widthPercent = (element["widthPercent"] as? CGFloat) ?? 1.0
                    let tableWidth = CGFloat(paperWidthPx) * widthPercent
                    let alignTable = element["align"] as? String ?? "left"
                    let xStart: CGFloat = (alignTable == "center") ? (CGFloat(paperWidthPx) - tableWidth) / 2 : (alignTable == "right") ? (CGFloat(paperWidthPx) - tableWidth) : 0

                    let colCount = CGFloat(max(1, headersRaw.count))
                    let colWidth = tableWidth / colCount

                    if !headersRaw.isEmpty {
                        var maxH: CGFloat = 0
                        for header in headersRaw {
                            let text = header["text"] as? String ?? ""
                            let bold = header["bold"] as? Bool ?? false
                            let font = getFont(size: "normal", bold: bold)
                            let h = measureTextHeight(text: text, width: colWidth, font: font)
                            if h > maxH { maxH = h }
                        }

                        for (i, header) in headersRaw.enumerated() {
                            let text = header["text"] as? String ?? ""
                            let align = header["align"] as? String ?? "left"
                            let bold = header["bold"] as? Bool ?? false
                            let font = getFont(size: "normal", bold: bold)
                            let attrs = getAttributes(font: font, align: align)

                            let cellX = xStart + CGFloat(i) * colWidth
                            let rect = CGRect(x: cellX, y: yOffset, width: colWidth, height: maxH)
                            (text as NSString).draw(in: rect, withAttributes: attrs)
                        }
                        yOffset += maxH + 10
                    }

                    for row in rowsRaw {
                        var maxRowH: CGFloat = 0
                        for (i, col) in row.enumerated() {
                            if i >= Int(colCount) { break }
                            let text = col["text"] as? String ?? ""
                            let bold = col["bold"] as? Bool ?? false
                            let font = getFont(size: "normal", bold: bold)
                            let h = measureTextHeight(text: text, width: colWidth, font: font)
                            if h > maxRowH { maxRowH = h }
                        }
                        if maxRowH < 24 { maxRowH = 24 }

                        for (i, col) in row.enumerated() {
                            if i >= Int(colCount) { break }
                            let text = col["text"] as? String ?? ""
                            let align = col["align"] as? String ?? "left"
                            let bold = col["bold"] as? Bool ?? false
                            let font = getFont(size: "normal", bold: bold)
                            let attrs = getAttributes(font: font, align: align)

                            let cellX = xStart + CGFloat(i) * colWidth
                            let rect = CGRect(x: cellX, y: yOffset, width: colWidth, height: maxRowH)
                            (text as NSString).draw(in: rect, withAttributes: attrs)
                        }
                        yOffset += maxRowH + 10
                    }
                }
            }
        }
    }
}
