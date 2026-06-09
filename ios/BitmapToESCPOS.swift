import UIKit

class BitmapToESCPOS {
    static func convert(_ image: UIImage) -> Data? {
        guard let cgImage = image.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        let bytesPerRow = (width + 7) / 8
        var escpos = Data()
        escpos.append(0x1D)
        escpos.append(0x76)
        escpos.append(0x30)
        escpos.append(0x00)
        escpos.append(UInt8(bytesPerRow & 0xFF))
        escpos.append(UInt8((bytesPerRow >> 8) & 0xFF))
        escpos.append(UInt8(height & 0xFF))
        escpos.append(UInt8((height >> 8) & 0xFF))
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return nil }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let pixelData = context.data else { return nil }
        let buffer = pixelData.bindMemory(to: UInt8.self, capacity: width * height)
        for y in 0..<height {
            for xByte in 0..<bytesPerRow {
                var byte: UInt8 = 0
                for bit in 0..<8 {
                    let x = xByte * 8 + bit
                    if x < width {
                        let pixel = buffer[y * width + x]
                        if pixel < 128 {
                            byte |= (0x80 >> bit)
                        }
                    }
                }
                escpos.append(byte)
            }
        }
        return escpos
    }
}
