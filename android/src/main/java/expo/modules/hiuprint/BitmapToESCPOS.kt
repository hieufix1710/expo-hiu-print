package expo.modules.hiuprint

import android.graphics.Bitmap

object BitmapToESCPOS {
    fun convert(bitmap: Bitmap): ByteArray {
        val width = bitmap.width
        val height = bitmap.height
        val bytes = mutableListOf<Byte>()

        val widthBytes = (width + 7) / 8
        bytes.addAll(byteArrayOf(0x1D, 0x76, 0x30, 0x00, widthBytes.toByte(), 0x00, (height and 0xFF).toByte(), (height shr 8).toByte()).toList())

        for (y in 0 until height) {
            for (x in 0 until width step 8) {
                var byte = 0
                for (bit in 0..7) {
                    if (x + bit < width) {
                        val pixel = bitmap.getPixel(x + bit, y)
                        val r = (pixel shr 16) and 0xFF
                        val g = (pixel shr 8) and 0xFF
                        val b = pixel and 0xFF
                        val brightness = (r + g + b) / 3
                        if (brightness < 128) {
                            byte = byte or (1 shl (7 - bit))
                        }
                    }
                }
                bytes.add(byte.toByte())
            }
        }

        return bytes.toByteArray()
    }
}
