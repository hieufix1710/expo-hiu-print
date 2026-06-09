package expo.modules.hiuprint

import java.io.OutputStream
import java.net.InetSocketAddress
import java.net.Socket

class NetworkPrinter(private val host: String, private val port: Int) {
    fun send(data: ByteArray, cut: Boolean = false) {
        Socket().use { socket ->
            socket.connect(InetSocketAddress(host, port), 5000)
            val outputStream: OutputStream = socket.getOutputStream()
            outputStream.write(data)
            outputStream.flush()
            if (cut) {
                outputStream.write(byteArrayOf(0x1B, 0x64, 0x03))
                outputStream.flush()
                outputStream.write(byteArrayOf(0x1D, 0x56, 0x00))
                outputStream.flush()
            }
        }
    }

    fun openCashBox() {
        Socket().use { socket ->
            socket.connect(InetSocketAddress(host, port), 5000)
            val outputStream: OutputStream = socket.getOutputStream()
            outputStream.write(byteArrayOf(0x10, 0x14, 0x01, 0x00, 0x00))
            outputStream.flush()
        }
    }

    fun checkPrinterStatus(): Boolean {
        return try {
            Socket().use { socket ->
                socket.connect(InetSocketAddress(host, port), 3000)
                true
            }
        } catch (e: Exception) {
            false
        }
    }
}
