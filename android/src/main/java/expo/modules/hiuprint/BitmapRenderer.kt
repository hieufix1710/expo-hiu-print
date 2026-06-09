package expo.modules.hiuprint

import android.graphics.*
import android.text.StaticLayout
import android.text.Layout
import android.text.TextPaint
import com.google.zxing.BarcodeFormat
import com.google.zxing.qrcode.QRCodeWriter

class BitmapRenderer(private val paperWidthPx: Int) {

    private fun getFont(bold: Boolean): Typeface {
        return if (bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
    }

    private fun getTextPaint(bold: Boolean, size: String = "normal"): TextPaint {
        val textSize = when (size) {
            "small" -> 20f
            "large" -> 32f
            else -> 24f
        }
        return TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.BLACK
            this.textSize = textSize
            typeface = getFont(bold)
        }
    }

    private fun getAlign(align: String): Paint.Align {
        return when (align) {
            "center" -> Paint.Align.CENTER
            "right" -> Paint.Align.RIGHT
            else -> Paint.Align.LEFT
        }
    }

    private fun getLayoutAlign(align: String): Layout.Alignment {
        return when (align) {
            "center" -> Layout.Alignment.ALIGN_CENTER
            "right" -> Layout.Alignment.ALIGN_OPPOSITE
            else -> Layout.Alignment.ALIGN_NORMAL
        }
    }

    private fun measureTextHeight(text: String, maxWidth: Float, paint: TextPaint): Float {
        val staticLayout = StaticLayout(
            text,
            paint,
            maxWidth.toInt(),
            Layout.Alignment.ALIGN_NORMAL,
            1.0f,
            0.0f,
            false
        )
        return staticLayout.height.toFloat()
    }

    fun render(elements: List<Map<String, Any>>): Bitmap {
        val totalHeight = calculateTotalHeight(elements)
        val bitmap = Bitmap.createBitmap(paperWidthPx, maxOf(1, totalHeight), Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawColor(Color.WHITE)

        var yOffset = 0f

        elements.forEach { element ->
            when (element["type"]) {
                "text" -> {
                    val text = element["value"] as String
                    val align = element["align"] as String? ?: "left"
                    val bold = element["bold"] as Boolean? ?: false
                    val size = element["size"] as String? ?: "normal"

                    val paint = getTextPaint(bold, size)
                    paint.textAlign = getAlign(align)

                    val x = when (align) {
                        "center" -> paperWidthPx / 2f
                        "right" -> paperWidthPx.toFloat()
                        else -> 0f
                    }
                    canvas.drawText(text, x, yOffset + paint.textSize, paint)
                    yOffset += paint.textSize + 10
                }
                "line" -> {
                    val paint = Paint().apply {
                        color = Color.BLACK
                        strokeWidth = 2f
                    }
                    canvas.drawLine(0f, yOffset, paperWidthPx.toFloat(), yOffset, paint)
                    yOffset += 10
                }
                "table" -> {
                    val headersRaw = element["headers"] as List<*>
                    val headers = headersRaw.map {
                        if (it is Map<*, *>) (it["text"] as? String) ?: "" else it.toString()
                    }
                    val headerAligns = headersRaw.map {
                        if (it is Map<*, *>) (it["align"] as? String) ?: "left" else "left"
                    }
                    val headerBold = headersRaw.map {
                        if (it is Map<*, *>) (it["bold"] as? Boolean) ?: false else false
                    }
                    val rowsRaw = element["rows"] as List<*>
                    val rows = rowsRaw.map { row ->
                        (row as List<*>).map {
                            if (it is Map<*, *>) (it["text"] as? String) ?: "" else it.toString()
                        }
                    }
                    val rowAligns = rowsRaw.map { row ->
                        (row as List<*>).map {
                            if (it is Map<*, *>) (it["align"] as? String) ?: "left" else "left"
                        }
                    }
                    val rowBold = rowsRaw.map { row ->
                        (row as List<*>).map {
                            if (it is Map<*, *>) (it["bold"] as? Boolean) ?: false else false
                        }
                    }
                    val widthPercent = (element["widthPercent"] as? Number)?.toFloat() ?: 1f
                    val tableWidthPx = (paperWidthPx * widthPercent).toInt()
                    val alignTable = element["align"] as? String ?: "left"
                    val xOffset = when (alignTable) {
                        "center" -> (paperWidthPx - tableWidthPx) / 2f
                        "right" -> (paperWidthPx - tableWidthPx).toFloat()
                        else -> 0f
                    }
                    val columnWidth = tableWidthPx / headers.size

                    fun drawWrappedText(text: String, x: Float, y: Float, maxWidth: Float, paint: TextPaint, align: Layout.Alignment): Float {
                        val staticLayout = StaticLayout(
                            text,
                            paint,
                            maxWidth.toInt(),
                            align,
                            1.0f,
                            0.0f,
                            false
                        )
                        canvas.save()
                        canvas.translate(x, y)
                        staticLayout.draw(canvas)
                        canvas.restore()
                        return staticLayout.height.toFloat()
                    }

                    if (headers.isNotEmpty()) {
                        var maxHeaderH = 0f
                        for (i in headers.indices) {
                            val paint = getTextPaint(headerBold[i])
                            val h = measureTextHeight(headers[i], columnWidth.toFloat(), paint)
                            if (h > maxHeaderH) maxHeaderH = h
                        }

                        for (i in headers.indices) {
                            val paint = getTextPaint(headerBold[i])
                            val x = xOffset + i * columnWidth.toFloat()
                            drawWrappedText(headers[i], x, yOffset, columnWidth.toFloat(), paint, getLayoutAlign(headerAligns[i]))
                        }
                        yOffset += maxHeaderH + 10
                    }

                    rows.forEachIndexed { rowIdx, row ->
                        var maxRowHeight = 0f
                        for (colIdx in row.indices) {
                            val bold = if (rowIdx < rowBold.size && colIdx < rowBold[rowIdx].size) rowBold[rowIdx][colIdx] else false
                            val paint = getTextPaint(bold)
                            val h = measureTextHeight(row[colIdx], columnWidth.toFloat(), paint)
                            if (h > maxRowHeight) maxRowHeight = h
                        }
                        if (maxRowHeight < 24f) maxRowHeight = 24f

                        for (colIdx in row.indices) {
                            val bold = if (rowIdx < rowBold.size && colIdx < rowBold[rowIdx].size) rowBold[rowIdx][colIdx] else false
                            val paint = getTextPaint(bold)
                            val align = if (rowIdx < rowAligns.size && colIdx < rowAligns[rowIdx].size) rowAligns[rowIdx][colIdx] else "left"
                            val x = xOffset + colIdx * columnWidth.toFloat()
                            drawWrappedText(row[colIdx], x, yOffset, columnWidth.toFloat(), paint, getLayoutAlign(align))
                        }
                        yOffset += maxRowHeight + 10
                    }
                }
                "qr" -> {
                    val data = element["data"] as String
                    val qrCode = QRCodeWriter().encode(data, BarcodeFormat.QR_CODE, 200, 200)
                    val pixels = IntArray(200 * 200)
                    for (x in 0 until 200) {
                        for (y in 0 until 200) {
                            pixels[y * 200 + x] = if (qrCode.get(x, y)) Color.BLACK else Color.WHITE
                        }
                    }
                    val qrBitmap = Bitmap.createBitmap(pixels, 200, 200, Bitmap.Config.ARGB_8888)
                    canvas.drawBitmap(qrBitmap, (paperWidthPx - 200) / 2f, yOffset, null)
                    yOffset += 210
                }
                "feed" -> {
                    val lines = (element["lines"] as? Number)?.toInt() ?: 0
                    yOffset += lines * 24f
                }
                "cut" -> {
                }
            }
        }

        return Bitmap.createBitmap(bitmap, 0, 0, paperWidthPx, yOffset.toInt())
    }

    private fun calculateTotalHeight(elements: List<Map<String, Any>>): Int {
        var height = 0f
        elements.forEach { element ->
            when (element["type"]) {
                "text" -> {
                    val size = element["size"] as? String ?: "normal"
                    val textSize = when (size) { "small" -> 20f; "large" -> 32f; else -> 24f }
                    height += textSize + 10
                }
                "line" -> height += 20
                "feed" -> {
                    val lines = (element["lines"] as? Number)?.toInt() ?: 0
                    height += lines * 24f
                }
                "qr" -> height += 210
                "table" -> {
                    val headersRaw = element["headers"] as? List<*> ?: emptyList<Any>()
                    val rowsRaw = element["rows"] as? List<*> ?: emptyList<Any>()
                    if (headersRaw.isNotEmpty()) height += 24f + 10
                    rowsRaw.forEach { height += 24f * 3 + 10 }
                }
            }
        }
        return (height + 200).toInt()
    }
}
